locals {
  # Фиксированный номер подсети для каждой зоны (для cidrsubnet),
  # чтобы CIDR не менялись при изменении состава/порядка zones.
  zone_cidr_index = {
    "ru-central1-a" = 0
    "ru-central1-b" = 1
    "ru-central1-d" = 2
    "ru-central1-e" = 3
  }

  zone_index = { for zone in var.zones : zone => local.zone_cidr_index[zone] }
}

resource "yandex_vpc_network" "this" {
  name        = "${var.cluster_name}-net"
  description = "VPC для дипломного проекта (managed Kubernetes)"
  folder_id   = var.folder_id
}

resource "yandex_vpc_subnet" "this" {
  for_each = local.zone_index

  name           = "${var.cluster_name}-subnet-${each.key}"
  description    = "Подсеть для узлов Kubernetes в зоне ${each.key}"
  folder_id      = var.folder_id
  zone           = each.key
  network_id     = yandex_vpc_network.this.id
  v4_cidr_blocks = [cidrsubnet(var.vpc_cidr, 8, each.value)]
}

resource "yandex_vpc_security_group" "k8s" {
  name        = "${var.cluster_name}-k8s-sg"
  description = "Правила для managed Kubernetes: трафик внутри кластера, API, healthchecks"
  folder_id   = var.folder_id
  network_id  = yandex_vpc_network.this.id

  ingress {
    description    = "Трафик внутри VPC (узлы, подсети)"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    description    = "Трафик из подсетей кластера (CIDR кластера)"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = [var.cluster_cidr]
  }

  ingress {
    description    = "Трафик из CIDR сервисов кластера"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = [var.service_cidr]
  }

  ingress {
    description    = "Kubernetes API"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "SSH для отладки узлов"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "HTTP/HTTPS для Ingress-контроллера"
    protocol       = "TCP"
    from_port      = 80
    to_port        = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Проверки состояния и трафик балансировщика до API-сервера"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["198.18.0.0/15"]
  }

  ingress {
    description    = "Проверки состояния от балансировщика Yandex Cloud (kube-proxy)"
    protocol       = "TCP"
    from_port      = 10256
    to_port        = 10256
    v4_cidr_blocks = ["198.18.0.0/15"]
  }

  ingress {
    description    = "ICMP"
    protocol       = "ICMP"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description    = "Исходящий трафик"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
