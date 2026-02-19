#!/usr/bin/env bash
# Развёртывание четырёх сервисов (Nginx) с метками ролей в одном namespace.
# После запуска применить сетевые политики: kubectl apply -f non-admin-api-allow.yaml -n task5

set -euo pipefail

NAMESPACE="${TASK5_NAMESPACE:-task5}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[deploy] Создание namespace: $NAMESPACE"
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

echo "[deploy] Создание четырёх сервисов (Nginx) с метками role=..."

kubectl run front-end-app          --image=nginx --labels=role=front-end          --expose --port=80 -n "$NAMESPACE"
kubectl run back-end-api-app       --image=nginx --labels=role=back-end-api       --expose --port=80 -n "$NAMESPACE"
kubectl run admin-front-end-app    --image=nginx --labels=role=admin-front-end    --expose --port=80 -n "$NAMESPACE"
kubectl run admin-back-end-api-app --image=nginx --labels=role=admin-back-end-api --expose --port=80 -n "$NAMESPACE"

echo "[deploy] Готово. Поды и сервисы созданы."
echo "[deploy] Примените сетевые политики: kubectl apply -f $SCRIPT_DIR/non-admin-api-allow.yaml -n $NAMESPACE"
kubectl get pods,svc -n "$NAMESPACE" -l 'role in (front-end, back-end-api, admin-front-end, admin-back-end-api)'
