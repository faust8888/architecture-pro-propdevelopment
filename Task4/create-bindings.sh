#!/usr/bin/env bash
# Скрипт привязки пользователей к ролям в Kubernetes (Minikube).
# Связывает ServiceAccounts alice, bob, carol с ролями cluster-viewer, namespace-configurator, secrets-viewer.
# Запускать после create-users.sh и create-roles.sh.

set -euo pipefail

USER_NAMESPACE="${RBAC_USERS_NAMESPACE:-rbac-users}"
DOMAIN_NAMESPACES=(sales tenant-services finance data)
APPLY_OPTS="${DRY_RUN:+--dry-run=client --validate=false}"

echo "[create-bindings] Namespace пользователей: $USER_NAMESPACE"

# alice — cluster-viewer (только просмотр)
echo "[create-bindings] Привязка alice -> cluster-viewer..."
kubectl create clusterrolebinding cluster-viewer-alice \
  --clusterrole=cluster-viewer \
  --serviceaccount="${USER_NAMESPACE}:alice" \
  --dry-run=client -o yaml | kubectl apply ${APPLY_OPTS} -f -

# bob — namespace-configurator в namespaces sales и tenant-services
echo "[create-bindings] Привязка bob -> namespace-configurator (sales, tenant-services)..."
for ns in sales tenant-services; do
  kubectl create rolebinding "namespace-configurator-bob-${ns}" \
    --role=namespace-configurator \
    --serviceaccount="${USER_NAMESPACE}:bob" \
    --namespace="$ns" \
    --dry-run=client -o yaml | kubectl apply ${APPLY_OPTS} -f -
done

# carol — secrets-viewer (привилегированный просмотр секретов)
echo "[create-bindings] Привязка carol -> secrets-viewer..."
kubectl create clusterrolebinding secrets-viewer-carol \
  --clusterrole=secrets-viewer \
  --serviceaccount="${USER_NAMESPACE}:carol" \
  --dry-run=client -o yaml | kubectl apply ${APPLY_OPTS} -f -

echo "[create-bindings] Готово. Проверка: kubectl auth can-i --list --as=system:serviceaccount:${USER_NAMESPACE}:alice -n sales"
