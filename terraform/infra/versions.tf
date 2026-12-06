terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.130"
    }
  }

  # Параметры backend передаются через -backend-config=backend.hcl
  # (файл создаётся командой `make backend` из outputs bootstrap-конфигурации).
  backend "s3" {}
}
