#!/usr/bin/env bash
# Сборка и отправка docker-образа в Yandex Container Registry.
# Переменные: REGISTRY (cr.yandex/<id>), IMAGE_NAME, APP_VERSION (по умолчанию BUILD_NUMBER).
set -euo pipefail

: "${REGISTRY:?REGISTRY is required, e.g. cr.yandex/crp...}"
IMAGE_NAME="${IMAGE_NAME:-diplom-app}"
APP_VERSION="${APP_VERSION:-${BUILD_NUMBER:-dev}}"

IMAGE="${REGISTRY}/${IMAGE_NAME}:${APP_VERSION}"

echo "==> Building ${IMAGE}"
# Yandex Container Registry не принимает OCI attestation-манифесты,
# поэтому отключаем provenance/sbom.
docker build \
  --provenance=false \
  --sbom=false \
  --label "org.opencontainers.image.version=${APP_VERSION}" \
  -t "${IMAGE}" \
  ./app

echo "==> Pushing ${IMAGE}"
docker push "${IMAGE}"

echo "IMAGE=${IMAGE}" > image.env
echo "APP_VERSION=${APP_VERSION}" >> image.env
echo "==> Done: ${IMAGE}"
