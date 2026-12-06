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
  description = "ID каталога"
  type        = string
  default     = "b1g7q2a6j9is3l14uqbo"
}

variable "cluster_name" {
  description = "Префикс имён ресурсов"
  type        = string
  default     = "diplom"
}

variable "zones" {
  description = "Зоны доступности: первая — control-plane, остальные — worker-ноды"
  type        = list(string)
  default     = ["ru-central1-a", "ru-central1-d", "ru-central1-e"]
}

variable "vpc_cidr" {
  description = "CIDR VPC, подсети нарезаются по /24"
  type        = string
  default     = "10.30.0.0/16"
}

variable "cores" {
  description = "vCPU на ноду"
  type        = number
  default     = 2
}

variable "memory" {
  description = "RAM (ГБ) на ноду"
  type        = number
  default     = 4
}

variable "core_fraction" {
  description = "Гарантированная доля vCPU, %"
  type        = number
  default     = 20
}

variable "disk_type" {
  description = "Тип загрузочного диска (network-hdd/network-ssd)"
  type        = string
  default     = "network-hdd"
}

variable "disk_size" {
  description = "Размер загрузочного диска, ГБ (минимум 8 по валидации облака)"
  type        = number
  default     = 8
}

variable "image_family" {
  description = "Семейство образа ОС"
  type        = string
  default     = "ubuntu-2204-lts"
}

variable "ssh_user" {
  description = "Пользователь SSH"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key_file" {
  description = "Путь к публичному SSH-ключу для доступа к нодам"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "k3s_channel" {
  description = "Канал установки k3s (stable/latest)"
  type        = string
  default     = "stable"
}

variable "registry_name" {
  description = "Имя Container Registry"
  type        = string
  default     = "diplom-registry"
}
