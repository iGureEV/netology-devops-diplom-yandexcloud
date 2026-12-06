output "state_bucket_name" {
  description = "Имя S3-бакета для terraform state"
  value       = yandex_storage_bucket.tfstate.bucket
}

output "state_access_key" {
  description = "Access key для S3 backend"
  value       = yandex_iam_service_account_static_access_key.tfstate.access_key
  sensitive   = true
}

output "state_secret_key" {
  description = "Secret key для S3 backend"
  value       = yandex_iam_service_account_static_access_key.tfstate.secret_key
  sensitive   = true
}

output "k8s_node_sa_id" {
  description = "ID сервисного аккаунта узлов Kubernetes"
  value       = yandex_iam_service_account.k8s_nodes.id
}

output "k8s_cluster_sa_id" {
  description = "ID сервисного аккаунта кластера Kubernetes"
  value       = yandex_iam_service_account.k8s_cluster.id
}

output "ci_sa_id" {
  description = "ID сервисного аккаунта CI/CD"
  value       = yandex_iam_service_account.ci.id
}

output "ci_sa_key_json" {
  description = "Authorized key CI/CD SA в формате JSON (для секрета Kubernetes/TeamCity)"
  value       = yandex_iam_service_account_key.ci.private_key
  sensitive   = true
}
