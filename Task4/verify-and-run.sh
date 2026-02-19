#!/usr/bin/env bash
# Запуск всех скриптов задания 4 и проверка прав.
# Требуется: Docker запущен, minikube start выполнен.
# Использование: ./verify-and-run.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
USER_NS="${RBAC_USERS_NAMESPACE:-rbac-users}"

echo "=== Проверка доступности кластера ==="
if ! kubectl get nodes &>/dev/null; then
  echo "Ошибка: кластер недоступен. Запустите Docker и выполните: minikube start"
  exit 1
fi
echo "Кластер доступен."
echo ""

echo "=== 1. Создание пользователей ==="
./create-users.sh
echo ""

echo "=== 2. Создание ролей ==="
./create-roles.sh
echo ""

echo "=== 3. Привязка пользователей к ролям ==="
./create-bindings.sh
echo ""

echo "=== Проверка прав ==="
echo "--- alice (cluster-viewer): может ли просматривать pods в sales? ---"
kubectl auth can-i get pods --as=system:serviceaccount:${USER_NS}:alice -n sales || true
echo "--- alice: может ли просматривать secrets? (должно быть no) ---"
kubectl auth can-i get secrets --as=system:serviceaccount:${USER_NS}:alice -n sales || true
echo "--- bob (namespace-configurator): может ли создавать deployments в sales? ---"
kubectl auth can-i create deployments --as=system:serviceaccount:${USER_NS}:bob -n sales || true
echo "--- carol (secrets-viewer): может ли просматривать secrets? ---"
kubectl auth can-i get secrets --as=system:serviceaccount:${USER_NS}:carol -n sales || true
echo ""
echo "Готово."
