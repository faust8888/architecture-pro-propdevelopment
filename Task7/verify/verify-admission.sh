#!/usr/bin/env bash
# Проверка: небезопасные манифесты отклоняются в audit-zone (PodSecurity + Gatekeeper).
# Требуется: namespace audit-zone создан, Gatekeeper установлен и constraints применены.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSECURE="$SCRIPT_DIR/../insecure-manifests"
NAMESPACE="audit-zone"

echo "[verify-admission] Ожидается: все три небезопасных манифеста должны быть отклонены."
for f in "$INSECURE"/01-privileged-pod.yaml "$INSECURE"/02-hostpath-pod.yaml "$INSECURE"/03-root-user-pod.yaml; do
  name=$(basename "$f")
  echo -n "  $name ... "
  out=$(kubectl apply -f "$f" 2>&1) || true
  if echo "$out" | grep -qE "denied|forbidden|rejected|Error|admission webhook"; then
    echo "ОТКЛОНЁН (ожидаемо)"
  elif echo "$out" | grep -q "created\|configured"; then
    echo "ПРОШЁЛ (неожиданно — admission не сработал)"
    kubectl delete -f "$f" --ignore-not-found 2>/dev/null || true
  else
    echo "результат: $out"
  fi
done
echo "[verify-admission] Готово."
echo "Если все три манифеста отклонены — политики работают. Если нет — установите Gatekeeper и примените constraint-templates и constraints."
