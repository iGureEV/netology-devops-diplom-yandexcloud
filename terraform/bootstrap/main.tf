locals {
  state_bucket_name = "${var.state_bucket_prefix}-${random_id.suffix.hex}"
}

resource "random_id" "suffix" {
  byte_length = 4
}

# ---------------------------------------------------------------------------
# Сервисный аккаунт для доступа к state-бакету (минимум прав: storage)
# ---------------------------------------------------------------------------
resource "yandex_iam_service_account" "tfstate" {
  name        = var.tfstate_sa_name
  description = "Terraform S3 backend: доступ только к бакету состояния"
  folder_id   = var.folder_id
}

resource "yandex_resourcemanager_folder_iam_member" "tfstate_storage" {
  folder_id = var.folder_id
  role      = "storage.editor"
  member    = "serviceAccount:${yandex_iam_service_account.tfstate.id}"
}

resource "yandex_iam_service_account_static_access_key" "tfstate" {
  service_account_id = yandex_iam_service_account.tfstate.id
  description        = "Static key for Terraform S3 backend"
}

# ---------------------------------------------------------------------------
# Сервисный аккаунт узлов Kubernetes
# ---------------------------------------------------------------------------
resource "yandex_iam_service_account" "k8s_nodes" {
  name        = var.k8s_node_sa_name
  description = "Service account for managed Kubernetes worker nodes"
  folder_id   = var.folder_id
}

locals {
  k8s_nodes_roles = [
    "container-registry.images.puller",
    "monitoring.editor",
    "logging.writer",
    "vpc.user",
  ]
}

resource "yandex_resourcemanager_folder_iam_member" "k8s_nodes" {
  for_each = toset(local.k8s_nodes_roles)

  folder_id = var.folder_id
  role      = each.value
  member    = "serviceAccount:${yandex_iam_service_account.k8s_nodes.id}"
}

# ---------------------------------------------------------------------------
# Сервисный аккаунт кластера Kubernetes
# ---------------------------------------------------------------------------
resource "yandex_iam_service_account" "k8s_cluster" {
  name        = var.k8s_cluster_sa_name
  description = "Service account for managed Kubernetes cluster"
  folder_id   = var.folder_id
}

locals {
  k8s_cluster_roles = [
    "k8s.clusters.agent",
    "vpc.publicAdmin",
    "load-balancer.admin",
    "container-registry.images.puller",
  ]
}

resource "yandex_resourcemanager_folder_iam_member" "k8s_cluster" {
  for_each = toset(local.k8s_cluster_roles)

  folder_id = var.folder_id
  role      = each.value
  member    = "serviceAccount:${yandex_iam_service_account.k8s_cluster.id}"
}

# ---------------------------------------------------------------------------
# Сервисный аккаунт CI/CD (push docker-образов в Container Registry)
# ---------------------------------------------------------------------------
resource "yandex_iam_service_account" "ci" {
  name        = var.ci_sa_name
  description = "Service account for CI/CD pipeline (registry push, k8s deploy)"
  folder_id   = var.folder_id
}

resource "yandex_resourcemanager_folder_iam_member" "ci_registry_pusher" {
  folder_id = var.folder_id
  role      = "container-registry.images.pusher"
  member    = "serviceAccount:${yandex_iam_service_account.ci.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "ci_k8s_editor" {
  folder_id = var.folder_id
  role      = "k8s.editor"
  member    = "serviceAccount:${yandex_iam_service_account.ci.id}"
}

resource "yandex_iam_service_account_key" "ci" {
  service_account_id = yandex_iam_service_account.ci.id
  description        = "Authorized key for CI/CD (registry + kubectl)"
  key_algorithm      = "RSA_2048"
}

# ---------------------------------------------------------------------------
# Бакет для terraform state
# ---------------------------------------------------------------------------
resource "yandex_storage_bucket" "tfstate" {
  bucket    = local.state_bucket_name
  folder_id = var.folder_id
  max_size  = var.state_bucket_max_size

  versioning {
    enabled = true
  }

  anonymous_access_flags {
    read = false
    list = false
  }

  lifecycle_rule {
    id      = "expire-noncurrent"
    enabled = true

    noncurrent_version_expiration {
      days = 30
    }

    abort_incomplete_multipart_upload_days = 7
  }
}
