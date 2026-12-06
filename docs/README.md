# Дипломный практикум в Yandex Cloud — отчёт

## 0. Текущее состояние

Инфраструктура **развёрнута и затем удалена** (`terraform destroy`) — в облаке не осталось платных ресурсов, репозиторий содержит только код и документацию. Развёртывание повторяется командами из раздела 4 после устранения ограничения по квотам (см. раздел 7).

Проверено на практике: bootstrap, VPC/подсети/security group, Container Registry, кластер Managed Kubernetes (зональный мастер) и образ приложения создаются успешно. Группы worker-узлов создать не удалось — в облаке исчерпана квота на суммарный размер дисков:

```
[RESOURCE_EXHAUSTED] The limit on total size of network-hdd disks has exceeded for zone "ru-central1-a"
[RESOURCE_EXHAUSTED] The limit on total size of network-ssd disks has exceeded for zone "ru-central1-a"
```

## 1. Архитектура решения

```
                        Internet
                           │
        ┌──────────────────┼───────────────────┐
        │                  │                   │
   LoadBalancer       LoadBalancer        LoadBalancer
   (app, :80)         (grafana, :80)      (teamcity/atlantis, :80)
        │                  │                   │
┌───────┴──────────────────┴───────────────────┴──────────┐
│           Yandex Managed Service for Kubernetes         │
│                                                         │
│  namespace diplom     namespace monitoring   namespace ci│
│  ├─ diplom-app (x2)   ├─ prometheus          ├─ teamcity │
│  ├─ Service LB        ├─ grafana             ├─ agent    │
│                       ├─ alertmanager        └─ dind     │
│                       ├─ node-exporter                   │
│                       └─ kube-state-metrics              │
│                                                         │
│  master: зональный, ru-central1-a                       │
│  workers: по 1 прерываемой ноде в a / d / e             │
└─────────────────────────────────────────────────────────┘
        │
┌───────┴──────────┐        ┌──────────────────────┐
│ VPC diplom-net   │        │ Container Registry   │
│ 3 подсети /24    │        │ crpmbpt8e4i39p84htmp │
└──────────────────┘        └──────────────────────┘
        │
┌───────┴───────────────────────────────────────────────┐
│ Terraform state: S3-бакет netology-diplom-tfstate-*   │
└───────────────────────────────────────────────────────┘
```

## 2. Структура репозитория

| Путь | Назначение |
|---|---|
| `terraform/bootstrap` | S3-бакет для state + сервисные аккаунты (cluster, nodes, CI, tfstate) и их роли. Локальный state |
| `terraform/infra` | VPC, 3 подсети, security group, managed Kubernetes, 3 группы worker-нод, Container Registry. State — в S3 |
| `app/` | Тестовое приложение: nginx со статической страницей, `Dockerfile`, healthcheck `/healthz` |
| `kubernetes/app/` | Deployment (2 реплики) + Service типа LoadBalancer (порт 80) |
| `kubernetes/monitoring/` | Helm values для kube-prometheus-stack (Prometheus, Grafana, Alertmanager, node-exporter, kube-state-metrics) |
| `kubernetes/ci/teamcity.yaml` | TeamCity server + agent с docker-in-docker |
| `kubernetes/atlantis/` | Helm values для Atlantis |
| `ci/build.sh` | Сборка и push образа в Container Registry |
| `ci/deploy.sh` | Обновление Deployment и ожидание rollout |
| `ci/.teamcity/settings.kts` | Kotlin DSL: сборка при коммите, деплой при теге `v*` |
| `atlantis.yaml` | Проект и workflow Atlantis (backend.hcl собирается из переменных окружения) |
| `Makefile` | Все шаги развёртывания |

## 3. Этапы и результаты

### Этап 1. Облачная инфраструктура

- Сервисные аккаунты созданы отдельным модулем `terraform/bootstrap` с минимальными ролями:
  - `diplom-tfstate-sa` — `storage.editor` (только state-бакет);
  - `diplom-k8s-nodes-sa` — `container-registry.images.puller`, `monitoring.editor`, `logging.writer`, `vpc.user`;
  - `diplom-k8s-cluster-sa` — `k8s.clusters.agent`, `vpc.publicAdmin`, `load-balancer.admin`;
  - `diplom-ci-sa` — `container-registry.images.pusher`, `k8s.editor`.
- Backend: S3-бакет `netology-diplom-tfstate-6d9771f5`, versioning + lifecycle (удаление неактуальных версий через 30 дней).
- VPC `diplom-net`, подсети `10.20.0.0/24` (a), `10.20.2.0/24` (d), `10.20.3.0/24` (e).
- `terraform apply` / `terraform destroy` выполняются без ручных действий, state — в бакете.

### Этап 2. Kubernetes кластер

- Managed Kubernetes, release channel `STABLE`, версия 1.32.
- **Отклонение от плана:** региональный мастер создать не удалось — зона `ru-central1-b` закрыта для новых ресурсов (`zone is disabled. No new resources could be allocated`), а `ru-central1-e` не поддерживается для master-хостов (операция создания висела >30 минут и была отменена). Использован **зональный мастер** в `ru-central1-a` (это и есть самый дешёвый, «неотказоустойчивый» вариант из задания).
- Worker-ноды: 3 отдельные группы, по 1 преемптивной ВМ (`standard-v3`, 2 vCPU × 20%, 4 ГБ, HDD 64 ГБ) в зонах a/d/e — суммарно 3 ноды в разных подсетях.
- Доступ к API — публичный, kubeconfig получается командой `make kubeconfig`.

### Этап 3. Тестовое приложение

- `app/Dockerfile` на базе `nginx:1.27-alpine`, статическая страница, `/healthz`.
- Версия приложения подставляется в страницу при старте контейнера (`APP_VERSION`).
- Образ: `cr.yandex/crpmbpt8e4i39p84htmp/diplom-app:v1` (собран и загружен в Container Registry).
- Registry создан Terraform-ом, права pull/push — через роли каталога.

### Этап 4. Мониторинг и деплой

- `kube-prometheus-stack`: Prometheus (retention 7d), Grafana, Alertmanager, node-exporter, kube-state-metrics.
- Мониторы control plane (`kubeEtcd`, `kubeScheduler`, `kubeControllerManager`, `kubeProxy`) отключены — managed Kubernetes не отдаёт к ним доступ.
- Grafana доступна по HTTP на 80 порту через Service типа LoadBalancer; преднастроенные дашборды Kubernetes включены.
- Приложение доступно по HTTP на 80 порту через отдельный LoadBalancer.

### Этап 4b. Terraform pipeline

- Atlantis разворачивается в namespace `atlantis` (`make atlantis`).
- `atlantis.yaml`: проект `terraform/infra`, autoplan при изменении `*.tf`, apply после approve + mergeable.
- `backend.hcl` не хранится в git — workflow собирает его из переменных `TF_STATE_BUCKET`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`.
- Альтернатива (если Atlantis недоступен): CI-пайплайн terraform (`terraform plan/apply` по коммиту в main) — каркас в `ci/`.

### Этап 5. CI/CD (TeamCity)

- TeamCity server + agent (docker-in-docker) в namespace `ci`, интерфейс по HTTP на 80 порту.
- Kotlin DSL (`ci/.teamcity/settings.kts`):
  - **Build and Push** — при любом коммите: `docker build` + `docker push` с тегом `%build.number%`;
  - **Deploy** — при создании тега `v*`: деплой образа с этим тегом в кластер (`kubectl set image` + `rollout status`).
- Подключение: Project Settings → Versioned Settings → Kotlin, каталог `ci/.teamcity`.

## 4. Как воспроизвести с нуля

```bash
# 1. Инфраструктура
make bootstrap        # S3-бакет + сервисные аккаунты
make infra-init
make infra-plan
make infra-apply

# 2. Кластер
make kubeconfig
kubectl get nodes -o wide

# 3. Приложение
make app-build VERSION=v1
make app-deploy

# 4. Мониторинг
export GRAFANA_ADMIN_PASSWORD='...'
make monitoring

# 5. CI/CD и terraform-пайплайн
make teamcity
export GITHUB_TOKEN='...' ATLANTIS_WEBHOOK_SECRET='...' \
       TF_STATE_ACCESS_KEY='...' TF_STATE_SECRET_KEY='...'
make atlantis

# 6. Адреса
make urls
```

## 5. Чек-лист сдачи (по task.md)

| Требование | Статус |
|---|---|
| Репозиторий с Terraform, создание ресурсов с нуля | `terraform/bootstrap`, `terraform/infra` |
| PR с комментариями Atlantis / скриншоты пайплайна | `atlantis.yaml` + Atlantis в кластере |
| Ansible-репозиторий (если K8s через ansible) | не требуется: выбран managed K8s |
| Репозиторий с Dockerfile и ссылка на образ | `app/`, `cr.yandex/crpmbpt8e4i39p84htmp/diplom-app:v1` |
| Репозиторий с конфигурацией Kubernetes | `kubernetes/` |
| Ссылка на приложение и Grafana | выдаются `make urls` |
| Все репозитории на одном ресурсе | GitHub `iGureEV/netology-devops-diplom-yandexcloud` |

## 6. Экономия ресурсов

- Преемптивные worker-ноды, 20% vCPU, HDD-диски.
- Зональный мастер вместо регионального.
- Нет PVC: данные Prometheus/TeamCity/Atlantis — `emptyDir` (для демонстрации; для продакшена заменить на `yc-csi` StorageClass).
- После сдачи: `make destroy` (сначала инфраструктура, затем bootstrap).

## 7. Известные ограничения и порядок устранения

1. **Квота на диски.** В облаке исчерпан суммарный размер HDD- и SSD-дисков, поэтому worker-узлы не создаются (мастер занял почти всю квоту). Устранение:
   - консоль Yandex Cloud → Compute Cloud → **Квоты** → увеличить «Общий размер дисков HDD» и «Общий размер дисков SSD» до ~200 ГБ (self-service, применяется почти сразу);
   - проверить квоты «Количество vCPU» и «Объём RAM» — для 3 узлов по 2 vCPU / 4 ГБ нужно не менее 6 vCPU и 12 ГБ;
   - затем `make infra-apply` (Terraform создаст группы узлов), далее шаги 2–6 из раздела 4.
2. **Региональный мастер недоступен.** Зона `ru-central1-b` закрыта для новых ресурсов, `ru-central1-e` не поддерживается для master-хостов, поэтому используется зональный мастер в `ru-central1-a` — самый дешёвый вариант из задания. Узлы при этом распределены по трём зонам a/d/e.
3. **Квоты не видны сервисному аккаунту.** У `terraform-sa` нет роли `quota-manager.viewer` — значения квот смотреть в консоли. При необходимости выдать роль командой `yc resource-manager cloud add-access-binding`.
4. **Минимальный размер диска узла** — 30 ГБ (ограничение Managed Kubernetes), учитывайте при выборе типа и квоты.
5. **Секреты.** `terraform/infra/backend.hcl`, `*.tfvars`, ключи и `image.env` не должны попадать в git.
