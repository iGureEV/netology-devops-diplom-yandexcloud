output "cluster_id" {
  description = "ID кластера Kubernetes"
  value       = yandex_kubernetes_cluster.this.id
}

output "cluster_name" {
  description = "Имя кластера Kubernetes"
  value       = yandex_kubernetes_cluster.this.name
}

output "cluster_endpoint" {
  description = "Внешний endpoint Kubernetes API"
  value       = yandex_kubernetes_cluster.this.master[0].external_v4_endpoint
}

output "node_group_ids" {
  description = "ID групп worker-нод по зонам доступности"
  value       = { for zone, ng in yandex_kubernetes_node_group.workers : zone => ng.id }
}

output "registry_id" {
  description = "ID Container Registry"
  value       = yandex_container_registry.this.id
}

output "registry_url" {
  description = "Адрес registry для docker push/pull"
  value       = "cr.yandex/${yandex_container_registry.this.id}"
}

output "subnets" {
  description = "Подсети по зонам доступности"
  value = {
    for zone, subnet in yandex_vpc_subnet.this : zone => {
      id   = subnet.id
      cidr = subnet.v4_cidr_blocks[0]
    }
  }
}

output "security_group_id" {
  description = "ID security group кластера"
  value       = yandex_vpc_security_group.k8s.id
}
