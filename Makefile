SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c

TF_BOOTSTRAP  := terraform/bootstrap
TF_INFRA      := terraform/infra
TF_SELFHOSTED := terraform/selfhosted
SSH_USER      ?= ubuntu

CLUSTER_NAME ?= diplom
REGISTRY     ?= cr.yandex/crpmbpt8e4i39p84htmp
IMAGE_NAME   ?= diplom-app
VERSION      ?= v1
NAMESPACE    ?= diplom

.PHONY: help backend bootstrap infra-init infra-plan infra-apply kubeconfig \
        ns app-build app-deploy monitoring teamcity atlantis urls destroy

help:
	@echo "Доступные цели:"
	@echo "  make backend       — сгенерировать terraform/infra/backend.hcl из outputs bootstrap"
	@echo "  make bootstrap     — создать S3-бакет и сервисные аккаунты (локальный state)"
	@echo "  make infra-init    — terraform init инфраструктуры с S3 backend"
	@echo "  make infra-plan    — terraform plan инфраструктуры"
	@echo "  make infra-apply   — terraform apply инфраструктуры (VPC, K8s, registry)"
	@echo "  make kubeconfig    — получить kubeconfig кластера"
	@echo "  make ns            — создать namespace diplom"
	@echo "  make app-build     — собрать и запушить образ приложения (VERSION=$(VERSION))"
	@echo "  make app-deploy    — задеплоить образ в кластер"
	@echo "  make monitoring    — установить kube-prometheus-stack"
	@echo "  make teamcity      — развернуть TeamCity server + agent"
	@echo "  make atlantis      — установить Atlantis"
	@echo "  make urls          — показать внешние адреса сервисов"
	@echo "  make destroy       — удалить всю инфраструктуру"

backend:
	@cd $(TF_BOOTSTRAP) && \
	B=$$(terraform output -raw state_bucket_name) && \
	AK=$$(terraform output -raw state_access_key) && \
	SK=$$(terraform output -raw state_secret_key) && \
	cat > ../infra/backend.hcl <<EOF
	bucket = "$$B"
	key    = "infra/terraform.tfstate"
	region = "ru-central1"

	endpoints = {
	  s3 = "https://storage.yandexcloud.net"
	}

	access_key                  = "$$AK"
	secret_key                  = "$$SK"
	skip_region_validation      = true
	skip_credentials_validation = true
	skip_requesting_account_id  = true
	skip_s3_checksum            = true
	EOF
	@echo "backend.hcl создан"

bootstrap:
	cd $(TF_BOOTSTRAP) && terraform init -input=false && terraform apply -auto-approve

infra-init: backend
	cd $(TF_INFRA) && terraform init -input=false -backend-config=backend.hcl

infra-plan: infra-init
	cd $(TF_INFRA) && terraform plan -out=tfplan

infra-apply:
	cd $(TF_INFRA) && terraform apply -auto-approve tfplan

kubeconfig:
	yc managed-kubernetes cluster get-credentials --name $(CLUSTER_NAME) --external --force

ns:
	kubectl apply -f kubernetes/namespace.yaml

app-build:
	REGISTRY=$(REGISTRY) IMAGE_NAME=$(IMAGE_NAME) APP_VERSION=$(VERSION) ./ci/build.sh

app-deploy: ns
	kubectl apply -f kubernetes/app/deployment.yaml -f kubernetes/app/service.yaml

monitoring:
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
	helm repo update >/dev/null
	helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
	  -n monitoring --create-namespace \
	  -f kubernetes/monitoring/values-kube-prometheus.yaml \
	  --set grafana.adminPassword=$${GRAFANA_ADMIN_PASSWORD:?set GRAFANA_ADMIN_PASSWORD}

teamcity:
	kubectl apply -f kubernetes/ci/teamcity.yaml

atlantis:
	helm repo add runatlantis https://runatlantis.github.io/helm-charts >/dev/null
	helm repo update >/dev/null
	helm upgrade --install atlantis runatlantis/atlantis -n atlantis --create-namespace \
	  -f kubernetes/atlantis/values.yaml \
	  --set github.token=$${GITHUB_TOKEN:?set GITHUB_TOKEN} \
	  --set github.secret=$${ATLANTIS_WEBHOOK_SECRET:?set ATLANTIS_WEBHOOK_SECRET} \
	  --set env.AWS_ACCESS_KEY_ID=$${TF_STATE_ACCESS_KEY:?set TF_STATE_ACCESS_KEY} \
	  --set env.AWS_SECRET_ACCESS_KEY=$${TF_STATE_SECRET_KEY:?set TF_STATE_SECRET_KEY}

urls:
	@echo "Приложение:"; kubectl -n $(NAMESPACE) get svc diplom-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}{"\n"}' || true
	@echo "Grafana:"; kubectl -n monitoring get svc monitoring-grafana -o jsonpath='{.status.loadBalancer.ingress[0].ip}{"\n"}' || true
	@echo "TeamCity:"; kubectl -n ci get svc teamcity -o jsonpath='{.status.loadBalancer.ingress[0].ip}{"\n"}' || true
	@echo "Atlantis:"; kubectl -n atlantis get svc atlantis -o jsonpath='{.status.loadBalancer.ingress[0].ip}{"\n"}' || true

destroy:
	cd $(TF_INFRA) && terraform destroy -auto-approve
	cd $(TF_BOOTSTRAP) && terraform destroy -auto-approve

# --- Self-hosted вариант (k3s на трёх компактных ВМ, без managed-кластера) ---

sh-init:
	cd $(TF_SELFHOSTED) && terraform init -input=false

sh-plan:
	cd $(TF_SELFHOSTED) && terraform plan -out=shplan

sh-apply:
	cd $(TF_SELFHOSTED) && terraform apply -auto-approve shplan

# Забирает kubeconfig с control-plane и подменяет адрес API на публичный IP
sh-kubeconfig:
	@IP=$$(cd $(TF_SELFHOSTED) && terraform output -raw server_public_ip) && \
	ssh -o StrictHostKeyChecking=no $(SSH_USER)@$$IP 'sudo cat /etc/rancher/k3s/k3s.yaml' > $(HOME)/.kube/diplom-k3s.yaml && \
	sed -i "s#https://127.0.0.1:6443#https://$$IP:6443#" $(HOME)/.kube/diplom-k3s.yaml && \
	chmod 600 $(HOME)/.kube/diplom-k3s.yaml && \
	echo "kubeconfig: export KUBECONFIG=$$HOME/.kube/diplom-k3s.yaml"

sh-destroy:
	cd $(TF_SELFHOSTED) && terraform destroy -auto-approve
