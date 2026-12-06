data "yandex_compute_image" "os" {
  family = var.image_family
}

resource "random_password" "k3s_token" {
  length  = 32
  special = false
}

# --- Сервисный аккаунт нод: только pull образов из registry ---
resource "yandex_iam_service_account" "nodes" {
  name        = "${var.cluster_name}-k3s-nodes-sa"
  description = "Service account для нод self-hosted Kubernetes"
  folder_id   = var.folder_id
}

resource "yandex_resourcemanager_folder_iam_member" "nodes_puller" {
  folder_id = var.folder_id
  role      = "container-registry.images.puller"
  member    = "serviceAccount:${yandex_iam_service_account.nodes.id}"
}

# --- Registry для образов приложения ---
resource "yandex_container_registry" "this" {
  name      = var.registry_name
  folder_id = var.folder_id
}

# --- Control-plane (k3s server) ---
resource "yandex_compute_instance" "server" {
  name        = "${var.cluster_name}-k3s-server"
  description = "k3s server (control-plane) в зоне ${var.zones[0]}"
  folder_id   = var.folder_id
  zone        = var.zones[0]
  platform_id = "standard-v3"

  resources {
    cores         = var.cores
    memory        = var.memory
    core_fraction = var.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.os.id
      size     = var.disk_size
      type     = var.disk_type
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.this[var.zones[0]].id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.k3s.id]
  }

  metadata = {
    ssh-keys  = "${var.ssh_user}:${file(pathexpand(var.ssh_public_key_file))}"
    user-data = templatefile("${path.module}/templates/k3s-server.yaml.tftpl", {
      k3s_channel = var.k3s_channel
      k3s_token   = random_password.k3s_token.result
    })
  }
}

# --- Worker-ноды (k3s agents) ---
resource "yandex_compute_instance" "agent" {
  for_each = toset(slice(var.zones, 1, length(var.zones)))

  name        = "${var.cluster_name}-k3s-worker-${each.key}"
  description = "k3s agent в зоне ${each.key}"
  folder_id   = var.folder_id
  zone        = each.key
  platform_id = "standard-v3"

  resources {
    cores         = var.cores
    memory        = var.memory
    core_fraction = var.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.os.id
      size     = var.disk_size
      type     = var.disk_type
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.this[each.key].id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.k3s.id]
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${file(pathexpand(var.ssh_public_key_file))}"
    user-data = templatefile("${path.module}/templates/k3s-agent.yaml.tftpl", {
      k3s_channel        = var.k3s_channel
      k3s_token          = random_password.k3s_token.result
      server_internal_ip = yandex_compute_instance.server.network_interface[0].ip_address
    })
  }
}
