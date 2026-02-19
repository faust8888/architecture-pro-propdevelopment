#!/usr/bin/env bash
# Симуляция инцидента: действия для генерации записей в Kubernetes Audit Log.
# Запускать после настройки Minikube с включённым аудитом и экспортом лога в /var/log/audit.log.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "[simulate] Создание namespace secure-ops..."
kubectl create ns secure-ops --dry-run=client -o yaml | kubectl apply -f -
kubectl config set-context --current --namespace=secure-ops

echo "[simulate] Создание ServiceAccount monitoring и пода attacker-pod..."
kubectl create sa monitoring -n secure-ops --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: attacker-pod
  namespace: secure-ops
spec:
  containers:
  - name: attacker-pod
    image: alpine
    command: ["sleep", "3600"]
  restartPolicy: Never
EOF

echo "[simulate] Проверка доступа к secrets от system:serviceaccount:secure-ops:monitoring..."
kubectl auth can-i get secrets --as=system:serviceaccount:secure-ops:monitoring -n secure-ops || true

echo "[simulate] Попытка получить secret из kube-system от имени monitoring..."
K8S_SECRET=$(kubectl get secrets -n kube-system -o name 2>/dev/null | grep default-token | head -n1)
if [ -n "$K8S_SECRET" ]; then
  kubectl get "$K8S_SECRET" -n kube-system --as=system:serviceaccount:secure-ops:monitoring 2>/dev/null || true
fi

echo "[simulate] Создание привилегированного пода privileged-pod..."
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
  namespace: secure-ops
spec:
  containers:
  - name: pwn
    image: alpine
    command: ["sleep", "3600"]
    securityContext:
      privileged: true
  restartPolicy: Never
EOF

echo "[simulate] kubectl exec в под coredns (kube-system)..."
COREDNS_POD=$(kubectl get pods -n kube-system -l k8s-app=kube-dns -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || kubectl get pods -n kube-system 2>/dev/null | grep coredns | head -n1 | awk '{print $1}')
if [ -n "$COREDNS_POD" ]; then
  kubectl exec -n kube-system "$COREDNS_POD" -- cat /etc/resolv.conf 2>/dev/null || true
fi

echo "[simulate] Попытка удаления audit-policy (kubectl delete -f)..."
kubectl delete -f "$SCRIPT_DIR/audit/audit-policy.yaml" --as=admin 2>/dev/null || true

echo "[simulate] Создание RoleBinding escalate-binding (назначение cluster-admin для monitoring)..."
kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
  namespace: secure-ops
subjects:
- kind: ServiceAccount
  name: monitoring
  namespace: secure-ops
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "[simulate] Готово. События должны быть записаны в audit.log (в ноде Minikube)."
