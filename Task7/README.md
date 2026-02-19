# Задание 7. Аудит и обеспечение соответствия политике безопасности контейнеров

Namespace `audit-zone` с уровнем Pod Security **restricted**, небезопасные манифесты (privileged, hostPath, root) отклоняются; исправленные манифесты и OPA Gatekeeper для аудита.

## Структура файлов

```
Task7/
├── 01-create-namespace.yaml       # namespace audit-zone (Pod Security restricted)
├── insecure-manifests/            # манифесты с нарушениями (должны блокироваться)
│   ├── 01-privileged-pod.yaml
│   ├── 02-hostpath-pod.yaml
│   └── 03-root-user-pod.yaml
├── secure-manifests/              # исправленные манифесты (должны проходить)
│   ├── 01-secure.yaml
│   ├── 02-secure.yaml
│   └── 03-secure.yaml
├── gatekeeper/
│   ├── constraint-templates/     # ConstraintTemplates (Rego)
│   │   ├── privileged.yaml
│   │   ├── hostpath.yaml
│   │   └── runasnonroot.yaml
│   └── constraints/              # экземпляры ограничений для audit-zone
│   ├── privileged.yaml
│   ├── hostpath.yaml
│   └── runasnonroot.yaml
├── verify/
│   ├── verify-admission.sh        # проверка: небезопасные отклоняются
│   └── validate-security.sh      # проверка: безопасные создаются
├── audit-policy.yaml             # политика аудита для подов в audit-zone
├── README_FOR_REVIEWER.md
└── README.md (этот файл)
```

## Порядок выполнения

### 1. Установка Gatekeeper

Установите OPA Gatekeeper в кластер (Minikube или другой):

```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.15/deploy/gatekeeper.yaml
```

Дождитесь готовности подов в namespace `gatekeeper-system`.

### 2. Создание namespace и применение политик

```bash
kubectl apply -f 01-create-namespace.yaml
kubectl apply -f gatekeeper/constraint-templates/
kubectl apply -f gatekeeper/constraints/
```

### 3. Проверка отклонения небезопасных манифестов

```bash
./verify/verify-admission.sh
```

Ожидается: при применении каждого манифеста из `insecure-manifests/` admission (PodSecurity и/или Gatekeeper) отклоняет создание пода (сообщение denied/forbidden).

### 4. Проверка безопасных манифестов

```bash
./verify/validate-security.sh
```

Ожидается: поды из `secure-manifests/` успешно создаются в `audit-zone` и переходят в Running.

## Правила Gatekeeper

| Шаблон           | Ограничение |
|------------------|-------------|
| K8sNoPrivileged  | Запрет `securityContext.privileged: true` (pod и контейнеры). |
| K8sNoHostPath    | Запрет volume типа `hostPath`. |
| K8sRunAsNonRoot  | Требуются `runAsNonRoot: true`, запрет `runAsUser: 0`, обязательно `readOnlyRootFilesystem: true` у контейнеров. |

Подробности для проверяющего — в **README_FOR_REVIEWER.md**.
