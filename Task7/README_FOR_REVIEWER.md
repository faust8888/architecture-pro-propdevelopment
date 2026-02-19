# Задание 7. Аудит и соответствие политике безопасности контейнеров

Краткая инструкция для проверки результата.

## Структура

- **01-create-namespace.yaml** — namespace `audit-zone` с метками Pod Security `restricted`.
- **insecure-manifests/** — три манифеста с нарушениями (privileged, hostPath, root). Должны **отклоняться** в audit-zone.
- **secure-manifests/** — исправленные манифесты (runAsNonRoot, readOnlyRootFilesystem, без hostPath/privileged). Должны **проходить** валидацию.
- **gatekeeper/** — OPA Gatekeeper: ConstraintTemplates (privileged, hostpath, runasnonroot) и Constraints для namespace audit-zone.
- **verify/** — скрипты проверки: `verify-admission.sh` (небезопасные отклоняются), `validate-security.sh` (безопасные создаются).
- **audit-policy.yaml** — политика аудита для событий подов в audit-zone.

## Порядок проверки

1. Установить Gatekeeper в кластер (например, по [документации](https://open-policy-agent.github.io/gatekeeper/website/docs/install/)).
2. Создать namespace: `kubectl apply -f 01-create-namespace.yaml`
3. Применить ConstraintTemplates, затем Constraints:
   ```bash
   kubectl apply -f gatekeeper/constraint-templates/
   kubectl apply -f gatekeeper/constraints/
   ```
4. Запустить проверку отклонения небезопасных манифестов:
   ```bash
   ./verify/verify-admission.sh
   ```
   Ожидается: все три пода из insecure-manifests отклонены (denied/forbidden).
5. Запустить проверку безопасных манифестов:
   ```bash
   ./verify/validate-security.sh
   ```
   Ожидается: поды из secure-manifests создаются и переходят в Running.

## Правила Gatekeeper

| Правило | ConstraintTemplate | Ограничение |
|---------|--------------------|-------------|
| No privileged | K8sNoPrivileged | Запрет `securityContext.privileged: true` |
| No hostPath | K8sNoHostPath | Запрет volume типа hostPath |
| Run as non-root + readOnlyRootFilesystem | K8sRunAsNonRoot | runAsNonRoot: true, запрет runAsUser: 0, readOnlyRootFilesystem: true |

PodSecurity Admission (метка `pod-security.kubernetes.io/enforce: restricted` на namespace) дополнительно обеспечивает уровень restricted в audit-zone.
