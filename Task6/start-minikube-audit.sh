#!/usr/bin/env bash
# Запуск Minikube с включённым аудитом.
# Политика копируется в ~/.minikube/files/etc/ssl/certs/ (file sync в ноду, монтируется в apiserver).
# Лог аудита идёт в stdout apiserver (audit-log-path=-), т.к. /var/log в контейнере недоступен для записи.
# См. https://minikube.sigs.k8s.io/docs/tutorials/audit-policy/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Минимальная политика (level: Metadata) стабильно поднимает apiserver; расширенная может вызывать таймаут.
AUDIT_POLICY_SRC="${AUDIT_POLICY_SRC:-$SCRIPT_DIR/audit/audit-policy-minimal.yaml}"
MINIKUBE_CERTS="$HOME/.minikube/files/etc/ssl/certs"

if [ ! -f "$AUDIT_POLICY_SRC" ]; then
  echo "Ошибка: не найден $AUDIT_POLICY_SRC"
  exit 1
fi

echo "[audit] Остановка и удаление текущего кластера Minikube (если есть)..."
minikube delete --purge 2>/dev/null || true

mkdir -p "$MINIKUBE_CERTS"
cp -f "$AUDIT_POLICY_SRC" "$MINIKUBE_CERTS/audit-policy.yaml"
echo "[audit] Политика скопирована из $(basename "$AUDIT_POLICY_SRC") в $MINIKUBE_CERTS/audit-policy.yaml (file sync в ноду)"

# Запуск без Calico: с Calico apiserver часто не успевает подняться при включённом аудите.
# Для задания 5 (NetworkPolicy) используйте отдельно: minikube start --cni=calico
echo "[audit] Запуск Minikube с аудитом (лог в stdout apiserver, CNI по умолчанию)..."
minikube start \
  --extra-config=apiserver.audit-policy-file=/etc/ssl/certs/audit-policy.yaml \
  --extra-config=apiserver.audit-log-path=-

echo "[audit] Готово. Дальше:"
echo "  1) ./simulate-incident.sh"
echo "  2) Получить лог: kubectl logs -n kube-system -l component=kube-apiserver --tail=500000 2>/dev/null | grep 'audit.k8s.io' > audit.log"
echo "  3) python3 filter-audit-log.py audit.log -o audit-extract.json"
