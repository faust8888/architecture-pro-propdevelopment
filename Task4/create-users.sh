#!/usr/bin/env bash
# Скрипт создания пользователей для ролевого доступа к Kubernetes (Minikube).
# Создаёт namespace для учётных записей и ServiceAccounts (alice, bob, carol).
# Соответствует таблице ролей: alice — просмотр, bob — настройка доменов, carol — привилегированный просмотр секретов.

set -euo pipefail

NAMESPACE="${RBAC_USERS_NAMESPACE:-rbac-users}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Проверка без кластера: DRY_RUN=client ./create-users.sh (--validate=false чтобы не обращаться к API)
APPLY_OPTS="${DRY_RUN:+--dry-run=client --validate=false}"

echo "[create-users] Namespace для пользователей: $NAMESPACE"

# Создаём namespace
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply ${APPLY_OPTS} -f -

# Создаём ServiceAccounts (пользователи)
for user in alice bob carol; do
  kubectl apply ${APPLY_OPTS} -f - <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: $user
  namespace: $NAMESPACE
EOF
  echo "[create-users] Создан пользователь (ServiceAccount): $user"
done

echo "[create-users] Готово. Пользователи: alice, bob, carol (namespace: $NAMESPACE)"
echo "[create-users] Для использования контекста пользователя создайте kubeconfig с токеном этого ServiceAccount (см. документацию Kubernetes)."
