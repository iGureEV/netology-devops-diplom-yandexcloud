# Дипломный практикум в Yandex Cloud

Инфраструктура, Kubernetes-кластер, мониторинг и CI/CD для тестового приложения.

Подробный отчёт по этапам — в [`docs/README.md`](docs/README.md).

## Состав

| Каталог | Что внутри |
|---|---|
| [`terraform/bootstrap`](terraform/bootstrap) | S3-бакет для terraform state, сервисные аккаунты и роли (локальный state) |
| [`terraform/infra`](terraform/infra) | VPC с тремя подсетями, managed Kubernetes, worker-ноды, Container Registry (state в S3) |
| [`terraform/selfhosted`](terraform/selfhosted) | Self-hosted вариант: 3 компактные ВМ (8 ГБ диск) + k3s через cloud-init + registry |
| [`app`](app) | Тестовое приложение: nginx + статическая страница, `Dockerfile` |
| [`kubernetes/app`](kubernetes/app) | Deployment и Service (LoadBalancer) приложения |
| [`kubernetes/monitoring`](kubernetes/monitoring) | Helm values kube-prometheus-stack (Prometheus, Grafana, Alertmanager) |
| [`kubernetes/ci`](kubernetes/ci) | TeamCity server + agent (docker-in-docker) |
| [`kubernetes/atlantis`](kubernetes/atlantis) | Helm values Atlantis |
| [`ci`](ci) | Скрипты сборки/деплоя и TeamCity Kotlin DSL |
| [`atlantis.yaml`](atlantis.yaml) | Конфигурация проекта Atlantis |

## Быстрый старт

```bash
make bootstrap      # S3-бакет + сервисные аккаунты
make infra-init
make infra-plan
make infra-apply
make kubeconfig
make app-build VERSION=v1
make app-deploy
export GRAFANA_ADMIN_PASSWORD='...'
make monitoring
make teamcity
make urls
```

Полный список целей: `make help`.

## Требования

- Terraform ≥ 1.5, Yandex Cloud CLI с авторизованным сервисным аккаунтом (`~/.ssh/key.json`),
- `kubectl`, `helm`, `docker`, `make`.

Секреты (`backend.hcl`, `*.tfvars`, ключи, `image.env`) в репозиторий не коммитятся. Добавьте в `.gitignore`:

```gitignore
**/.terraform/*
*.tfstate
*.tfstate.*
*.tfplan
.terraform.lock.hcl
backend.hcl
*.tfvars
!*.tfvars.example
image.env
*.key.json
kubeconfig
.env
.env.*
netology-repos/
```

## Удаление

```bash
make destroy
```
