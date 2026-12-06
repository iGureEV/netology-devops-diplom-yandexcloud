#!/usr/bin/env bash
# Деплой образа в Kubernetes кластер.
# Переменные: IMAGE (полный адрес образа), APP_VERSION.
set -euo pipefail

: "${IMAGE:?IMAGE is required}"
APP_VERSION="${APP_VERSION:-latest}"
NAMESPACE="${NAMESPACE:-diplom}"
DEPLOYMENT="${DEPLOYMENT:-diplom-app}"

echo "==> Deploying ${IMAGE} (version ${APP_VERSION}) to ${NAMESPACE}/${DEPLOYMENT}"
kubectl -n "${NAMESPACE}" set image "deployment/${DEPLOYMENT}" app="${IMAGE}"
kubectl -n "${NAMESPACE}" set env "deployment/${DEPLOYMENT}" APP_VERSION="${APP_VERSION}"
kubectl -n "${NAMESPACE}" rollout status "deployment/${DEPLOYMENT}" --timeout=180s

echo "==> Pods:"
kubectl -n "${NAMESPACE}" get pods -l app.kubernetes.io/name="${DEPLOYMENT}" -o wide
