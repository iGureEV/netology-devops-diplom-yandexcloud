resource "yandex_kubernetes_cluster" "this" {
  name        = var.cluster_name
  description = "Managed Kubernetes: зональный мастер (минимальная стоимость), worker-ноды в 3 зонах"
  folder_id   = var.folder_id
  network_id  = yandex_vpc_network.this.id

  master {
    version = var.k8s_version

    zonal {
      zone      = var.zones[0]
      subnet_id = yandex_vpc_subnet.this[var.zones[0]].id
    }

    public_ip          = true
    security_group_ids = [yandex_vpc_security_group.k8s.id]

    maintenance_policy {
      auto_upgrade = true

      maintenance_window {
        day        = "monday"
        start_time = "03:00"
        duration   = "3h"
      }
    }
  }

  service_account_id      = var.k8s_cluster_sa_id
  node_service_account_id = var.k8s_node_sa_id
  release_channel         = var.release_channel
  network_policy_provider = "CALICO"

  lifecycle {
    # subnet_id зонального мастера задаётся при создании и не читается при import
    ignore_changes = [master[0].zonal[0].subnet_id]
  }
}

# Отдельная группа нод в каждой зоне: прерываемые ВМ, минимум ресурсов.
resource "yandex_kubernetes_node_group" "workers" {
  for_each = yandex_vpc_subnet.this

  cluster_id  = yandex_kubernetes_cluster.this.id
  name        = "${var.cluster_name}-workers-${each.key}"
  description = "Прерываемые worker-ноды в зоне ${each.key}"
  version     = var.k8s_version

  node_labels = {
    role = "worker"
    zone = each.key
  }

  instance_template {
    platform_id = "standard-v3"

    resources {
      cores         = var.node_cores
      memory        = var.node_memory
      core_fraction = var.node_core_fraction
    }

    boot_disk {
      type = var.node_disk_type
      size = var.node_disk_size
    }

    scheduling_policy {
      preemptible = true
    }

    network_interface {
      nat                = true
      security_group_ids = [yandex_vpc_security_group.k8s.id]
      subnet_ids         = [each.value.id]
    }

    container_runtime {
      type = "containerd"
    }
  }

  scale_policy {
    fixed_scale {
      size = var.node_count
    }
  }

  allocation_policy {
    location {
      zone = each.key
    }
  }

  maintenance_policy {
    auto_upgrade = true
    auto_repair  = true

    maintenance_window {
      day        = "monday"
      start_time = "03:00"
      duration   = "3h"
    }
  }
}
