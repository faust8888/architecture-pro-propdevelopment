# Задание 4. Защита доступа к кластеру Kubernetes

Ролевой доступ к Minikube для групп пользователей PropDevelopment: просмотр, настройка по доменам, привилегированный просмотр секретов.

## Требования

- Установлены `kubectl` и [Minikube](https://minikube.sigs.k8s.io/).
- **Docker Desktop** (или другой драйвер Minikube) запущен.
- Кластер запущен: `minikube start` (пустой кластер, без тестового приложения).

## Как проверить скрипты

1. Запустите Docker (Docker Desktop или иной драйвер).
2. Запустите Minikube: `minikube start`.
3. Из каталога Task4 выполните один раз все скрипты и проверку:

```bash
cd Task4
./verify-and-run.sh
```

Либо по шагам:

```bash
# 1. Создать пользователей (ServiceAccounts: alice, bob, carol)
./create-users.sh

# 2. Создать роли и namespaces доменов
./create-roles.sh

# 3. Привязать пользователей к ролям
./create-bindings.sh
```

## Файлы

| Файл | Назначение |
|------|------------|
| **Роли_и_полномочия_Kubernetes.md** | Таблица ролей, полномочий и групп пользователей. |
| **create-users.sh** | Создание namespace `rbac-users` и пользователей (alice, bob, carol). |
| **create-roles.sh** | Создание ClusterRoles (cluster-viewer, secrets-viewer) и Role namespace-configurator в namespaces доменов (sales, tenant-services, finance, data). |
| **create-bindings.sh** | Привязка: alice → cluster-viewer; bob → namespace-configurator (sales, tenant-services); carol → secrets-viewer. |

## Проверка после выполнения

- Список ролей: `kubectl get clusterroles,roles -A | grep -E 'cluster-viewer|secrets-viewer|namespace-configurator'`
- Права пользователя alice (просмотр):  
  `kubectl auth can-i --list --as=system:serviceaccount:rbac-users:alice -n sales`
- Права пользователя carol (просмотр секретов):  
  `kubectl auth can-i get secrets --as=system:serviceaccount:rbac-users:carol -n sales`

Скрипт **verify-and-run.sh** выполняет все три шага и эти проверки автоматически (если кластер доступен).
