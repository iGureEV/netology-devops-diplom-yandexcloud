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
  description = "ID каталога (folder), в котором создаётся инфраструктура"
  type        = string
  default     = "b1g7q2a6j9is3l14uqbo"
}

variable "zone" {
  description = "Зона доступности по умолчанию для провайдера"
  type        = string
  default     = "ru-central1-a"
}

variable "state_bucket_prefix" {
  description = "Префикс имени S3-бакета для terraform state (к префиксу добавляется случайный суффикс)"
  type        = string
  default     = "netology-diplom-tfstate"
}

variable "state_bucket_max_size" {
  description = "Максимальный размер бакета состояния, байт"
  type        = number
  default     = 1073741824 # 1 GiB
}

variable "tfstate_sa_name" {
  description = "Имя сервисного аккаунта для доступа к state-бакету"
  type        = string
  default     = "diplom-tfstate-sa"
}

variable "k8s_node_sa_name" {
  description = "Имя сервисного аккаунта для узлов Kubernetes"
  type        = string
  default     = "diplom-k8s-nodes-sa"
}

variable "k8s_cluster_sa_name" {
  description = "Имя сервисного аккаунта для кластера Kubernetes"
  type        = string
  default     = "diplom-k8s-cluster-sa"
}

variable "ci_sa_name" {
  description = "Имя сервисного аккаунта для CI/CD (push образов в registry)"
  type        = string
  default     = "diplom-ci-sa"
}
