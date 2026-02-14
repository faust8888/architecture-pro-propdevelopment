#!/usr/bin/env bash
# Скрипт создания ролей для ролевого доступа к Kubernetes (Minikube).
# Создаёт ClusterRoles (cluster-viewer, secrets-viewer) и Role namespace-configurator в namespaces доменов.
# Соответствует таблице ролей из Роли_и_полномочия_Kubernetes.md.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLY_OPTS="${DRY_RUN:+--dry-run=client --validate=false}"

# Namespaces по организационной структуре (домены PropDevelopment)
DOMAIN_NAMESPACES=(sales tenant-services finance data)

echo "[create-roles] Создание namespaces доменов..."
for ns in "${DOMAIN_NAMESPACES[@]}"; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply ${APPLY_OPTS} -f -
done

echo "[create-roles] Создание ClusterRole: cluster-viewer (только просмотр, без secrets)..."
kubectl apply ${APPLY_OPTS} -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-viewer
rules:
  - apiGroups: [""]
    resources: ["pods", "pods/log", "services", "configmaps", "namespaces", "nodes", "events"]
    verbs: ["get", "list", "watch"]
  - apiGroups: ["apps"]
    resources: ["deployments", "replicasets"]
    verbs: ["get", "list", "watch"]
  - apiGroups: ["networking.k8s.io"]
    resources: ["ingresses"]
    verbs: ["get", "list", "watch"]
EOF

echo "[create-roles] Создание ClusterRole: secrets-viewer (привилегированный просмотр секретов)..."
kubectl apply ${APPLY_OPTS} -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: secrets-viewer
rules:
  - apiGroups: [""]
    resources: ["secrets"]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: ["pods", "services", "configmaps", "namespaces", "nodes"]
    verbs: ["get", "list", "watch"]
  - apiGroups: ["apps"]
    resources: ["deployments", "replicasets"]
    verbs: ["get", "list", "watch"]
EOF

echo "[create-roles] Создание Role: namespace-configurator в каждом namespace домена..."
for ns in "${DOMAIN_NAMESPACES[@]}"; do
  kubectl apply ${APPLY_OPTS} -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: namespace-configurator
  namespace: $ns
rules:
  - apiGroups: [""]
    resources: ["pods", "pods/log", "services", "configmaps", "secrets", "events"]
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  - apiGroups: ["apps"]
    resources: ["deployments", "replicasets"]
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  - apiGroups: ["networking.k8s.io"]
    resources: ["ingresses"]
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
EOF
  echo "[create-roles]   Role namespace-configurator создана в namespace: $ns"
done

echo "[create-roles] Готово."
