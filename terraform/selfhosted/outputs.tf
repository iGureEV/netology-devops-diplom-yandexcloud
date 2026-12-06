output "server_public_ip" {
  description = "Публичный IP control-plane (k3s server)"
  value       = yandex_compute_instance.server.network_interface[0].nat_ip_address
}

output "server_internal_ip" {
  description = "Внутренний IP control-plane"
  value       = yandex_compute_instance.server.network_interface[0].ip_address
}

output "workers" {
  description = "Worker-ноды: зона -> публичный IP"
  value       = { for zone, vm in yandex_compute_instance.agent : zone => vm.network_interface[0].nat_ip_address }
}

output "registry_id" {
  description = "ID Container Registry"
  value       = yandex_container_registry.this.id
}

output "registry_url" {
  description = "Адрес registry для docker push/pull"
  value       = "cr.yandex/${yandex_container_registry.this.id}"
}

output "ssh_user" {
  description = "Пользователь SSH для подключения к нодам"
  value       = var.ssh_user
}
