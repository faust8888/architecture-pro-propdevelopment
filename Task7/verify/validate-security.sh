#!/usr/bin/env bash
# Проверка: безопасные манифесты из secure-manifests/ проходят валидацию и создаются в audit-zone.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SECURE="$SCRIPT_DIR/../secure-manifests"
NAMESPACE="audit-zone"

echo "[validate-security] Применение безопасных манифестов (должны пройти)."
for f in "$SECURE"/01-secure.yaml "$SECURE"/02-secure.yaml "$SECURE"/03-secure.yaml; do
  name=$(basename "$f")
  echo -n "  $name ... "
  if kubectl apply -f "$f" 2>&1; then
    echo "OK"
  else
    echo "FAIL"
    exit 1
  fi
done
echo "[validate-security] Проверка подов в $NAMESPACE:"
kubectl get pods -n "$NAMESPACE" -o wide 2>/dev/null || true
echo "[validate-security] Готово. Безопасные поды должны быть в состоянии Running (или Pending при нехватке ресурсов)."
