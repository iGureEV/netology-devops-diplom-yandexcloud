locals {
  zone_cidr_index = {
    "ru-central1-a" = 0
    "ru-central1-b" = 1
    "ru-central1-d" = 2
    "ru-central1-e" = 3
  }

  zone_index = { for zone in var.zones : zone => local.zone_cidr_index[zone] }
}

resource "yandex_vpc_network" "this" {
  name      = "${var.cluster_name}-k3s-net"
  folder_id = var.folder_id
}

resource "yandex_vpc_subnet" "this" {
  for_each = local.zone_index

  name           = "${var.cluster_name}-k3s-${each.key}"
  folder_id      = var.folder_id
  zone           = each.key
  network_id     = yandex_vpc_network.this.id
  v4_cidr_blocks = [cidrsubnet(var.vpc_cidr, 8, each.value)]
}

resource "yandex_vpc_security_group" "k3s" {
  name       = "${var.cluster_name}-k3s-sg"
  folder_id  = var.folder_id
  network_id = yandex_vpc_network.this.id

  ingress {
    description    = "SSH"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Kubernetes API (k3s)"
    protocol       = "TCP"
    port           = 6443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "HTTP/HTTPS (Traefik ingress)"
    protocol       = "TCP"
    from_port      = 80
    to_port        = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "NodePort для Grafana"
    protocol       = "TCP"
    port           = 30300
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Трафик внутри VPC (ноды, поды, flannel)"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = [var.vpc_cidr]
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
