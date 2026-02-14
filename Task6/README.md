# Задание 6. Аудит активности пользователей и обнаружение инцидентов

Настройка аудита в Minikube, симуляция инцидента и анализ audit.log для выявления подозрительных событий.

## Файлы

| Файл | Назначение |
|------|------------|
| **audit/audit-policy.yaml** | Расширенная политика аудита (опционально). |
| **audit/audit-policy-minimal.yaml** | Минимальная политика (по умолчанию в скрипте — стабильный старт apiserver). |
| **start-minikube-audit.sh** | Запуск Minikube с монтированием политики и включённым audit-log. |
| **simulate-incident.sh** | Симуляция инцидента: доступ к secrets, привилегированный под, exec в чужой под, удаление policy, RoleBinding с cluster-admin. |
| **filter-audit-log.py** | Скрипт фильтрации audit.log: извлекает подозрительные события в audit-extract.json. |
| **analysis.md** | Краткий отчёт по выявленным событиям (шаблон заполнен по сценарию симуляции). |
| **audit-extract.json** | Выжимка подозрительных событий из audit.log (заполняется после запуска фильтра). |

## Порядок выполнения

### Шаг 1. Запуск Minikube с аудитом

```bash
cd Task6
./start-minikube-audit.sh
```

- По умолчанию используется **минимальная** политика `audit/audit-policy-minimal.yaml` (level: Metadata), чтобы apiserver стабильно поднимался. Для расширенной политики: `AUDIT_POLICY_SRC=./audit/audit-policy.yaml ./start-minikube-audit.sh` (старт может занять дольше или потребовать больше ресурсов).
- Кластер для задания 6 запускается **без Calico** (CNI по умолчанию). С Calico и аудитом apiserver часто не успевает пройти health check. Задание 5 (NetworkPolicy) выполняйте в отдельном кластере с `minikube start --cni=calico`.
- Лог аудита выводится в **stdout** apiserver (`audit-log-path=-`). Подробнее: [Minikube Audit Policy](https://minikube.sigs.k8s.io/docs/tutorials/audit-policy/).

### Шаг 2. Симуляция инцидента

```bash
./simulate-incident.sh
```

Скрипт создаёт namespace `secure-ops`, ServiceAccount `monitoring`, поды и RoleBinding; все действия попадают в audit.log. Шаг **kubectl exec** в под CoreDNS выполняется только если под найден (`k8s-app=kube-dns`); если кластер только запустился, дождитесь готовности CoreDNS или выполните exec вручную, чтобы событие попало в лог.

### Шаг 3. Получение audit.log и анализ

Аудит пишется в **stdout** kube-apiserver (в Minikube путь `/var/log` в контейнере apiserver недоступен для записи). Получить лог:

```bash
kubectl logs -n kube-system -l component=kube-apiserver --tail=500000 2>/dev/null | grep 'audit.k8s.io' > audit.log
```

Сформировать выжимку подозрительных событий:

```bash
python3 filter-audit-log.py audit.log -o audit-extract.json
```

Отчёт по событиям уже подготовлен в **analysis.md**. При необходимости дополните его конкретными значениями из вашего audit.log (user, timestamp, objectRef).

**Проверка exec в логе (NDJSON):** событий с `objectRef.subresource=="exec"` может не быть, если шаг exec в симуляции не выполнялся (CoreDNS не был готов). Поиск по `requestURI`:
```bash
# по строкам (audit.log — одна строка = один JSON)
jq -n -c 'inputs | select((.requestURI? | type == "string") and (.requestURI | contains("/exec")))' audit.log
```

## Артефакты на проверку

1. **analysis.md** — отчёт по выявленным событиям.
2. **audit-extract.json** — выжимка из audit.log с подозрительными событиями (результат работы filter-audit-log.py).
3. **filter-audit-log.py** — скрипт фильтрации audit.log (Bash-альтернатива при желании можно добавить отдельно).
