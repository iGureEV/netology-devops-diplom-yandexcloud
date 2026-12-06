variable "sa_key_file" {
  description = "Путь к JSON-ключу сервисного аккаунта, от имени которого работает Terraform"
  type        = string
  default     = "~/.ssh/key.json"
}

variable "cloud_id" {
  description = "ID облака Yandex Cloud"
  type        = string
  default     = "b1gjeh14m9a3tn3hl393"
}

variable "folder_id" {
  description = "ID каталога, в котором создаётся инфраструктура"
  type        = string
  default     = "b1g7q2a6j9is3l14uqbo"
}

variable "zones" {
  description = "Зоны доступности для подсетей и регионального мастера Kubernetes"
  type        = list(string)
  default     = ["ru-central1-a", "ru-central1-b", "ru-central1-d"]
}

variable "vpc_cidr" {
  description = "CIDR VPC, из него нарезаются подсети по /24"
  type        = string
  default     = "10.20.0.0/16"
}

variable "cluster_cidr" {
  description = "CIDR кластера Kubernetes (поды)"
  type        = string
  default     = "10.112.0.0/16"
}

variable "service_cidr" {
  description = "CIDR сервисов кластера Kubernetes"
  type        = string
  default     = "10.96.0.0/16"
}

variable "cluster_name" {
  description = "Префикс имён ресурсов"
  type        = string
  default     = "diplom"
}

variable "k8s_version" {
  description = "Версия Kubernetes (STABLE в ru-central1: 1.32–1.35)"
  type        = string
  default     = "1.32"
}

variable "release_channel" {
  description = "Канал обновлений Kubernetes"
  type        = string
  default     = "STABLE"
}

variable "node_count" {
  description = "Количество worker-нод"
  type        = number
  default     = 3
}

variable "node_cores" {
  description = "vCPU на worker-ноду"
  type        = number
  default     = 2
}

variable "node_memory" {
  description = "RAM (ГБ) на worker-ноду"
  type        = number
  default     = 4
}

variable "node_core_fraction" {
  description = "Гарантированная доля vCPU, %"
  type        = number
  default     = 20
}

variable "node_disk_type" {
  description = "Тип загрузочного диска worker-ноды (network-ssd или network-hdd)"
  type        = string
  default     = "network-ssd"
}

variable "node_disk_size" {
  description = "Размер загрузочного диска worker-ноды, ГБ"
  type        = number
  default     = 20
}

variable "k8s_node_sa_id" {
  description = "ID сервисного аккаунта узлов (output bootstrap)"
  type        = string
}

variable "k8s_cluster_sa_id" {
  description = "ID сервисного аккаунта кластера (output bootstrap)"
  type        = string
}

variable "ci_sa_id" {
  description = "ID сервисного аккаунта CI/CD (output bootstrap)"
  type        = string
}
