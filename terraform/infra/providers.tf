provider "yandex" {
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  zone                     = var.zones[0]
  service_account_key_file = pathexpand(var.sa_key_file)
}
