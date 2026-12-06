# Права на registry выдаются на уровне каталога (см. terraform/bootstrap):
#   container-registry.images.puller — SA узлов и кластера
#   container-registry.images.pusher — SA CI/CD
# Resource-level IAM binding требует роли admin на самом registry, поэтому
# здесь они не дублируются.

resource "yandex_container_registry" "this" {
  name      = "${var.cluster_name}-registry"
  folder_id = var.folder_id
}
