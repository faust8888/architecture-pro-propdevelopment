# Задание 5. Управление трафиком внутри кластера Kubernetes

Разграничение трафика между сервисами: разрешён обмен только между парами **front-end ↔ back-end-api** и **admin-front-end ↔ admin-back-end-api**. Остальной трафик между подами запрещён.

## Файлы

| Файл | Назначение |
|------|------------|
| **non-admin-api-allow.yaml** | Сетевые политики (NetworkPolicy): default-deny и разрешения для двух пар сервисов + DNS. |
| **deploy-services.sh** | Развёртывание четырёх сервисов (Nginx) с метками `role=front-end`, `role=back-end-api`, `role=admin-front-end`, `role=admin-back-end-api` в namespace `task5`. |

## Порядок выполнения

1. Запустить кластер с поддержкой NetworkPolicy. **По умолчанию Minikube не применяет сетевые политики** (используется CNI Kindnet). Нужен Calico:
   ```bash
   minikube start --cni=calico
   ```
   Либо пересоздать кластер: `minikube delete`, затем `minikube start --cni=calico`.
2. Развернуть сервисы и применить политики:

```bash
cd Task5
./deploy-services.sh
kubectl apply -f non-admin-api-allow.yaml -n task5
```

3. Проверить изоляцию трафика.

## Проверка изоляции трафика

Имена сервисов в namespace `task5`: `front-end-app`, `back-end-api-app`, `admin-front-end-app`, `admin-back-end-api-app` (порт 80).

### 1. Тестовый под без меток (ничего не должен достать)

Под без метки `role` попадает под default-deny и не может ходить ни в один из четырёх сервисов:

```bash
kubectl run test-curl --rm -i -t --image=alpine -n task5 -- sh
```

Внутри пода выполните по очереди (все четыре запроса должны завершиться **ошибкой** — таймаут или «Connection refused»):

```bash
wget -qO- --timeout=2 http://front-end-app          || true
wget -qO- --timeout=2 http://back-end-api-app       || true
wget -qO- --timeout=2 http://admin-front-end-app    || true
wget -qO- --timeout=2 http://admin-back-end-api-app || true
exit
```

Ожидание: все четыре команды не получают ответ (трафик запрещён). После `exit` под удалится (`--rm`).

---

### 2. Тестовый под с меткой `role=front-end` (доступ только к back-end-api)

Под с меткой «front-end» может общаться только с «back-end-api». **Из этого пода** запрос к `admin-back-end-api-app` должен **завершаться ошибкой** (таймаут), а не успехом.

```bash
kubectl run test-front --rm -i -t --image=alpine -n task5 --labels=role=front-end -- sh
```

Внутри пода:

```bash
# Разрешено: своя пара
wget -qO- --timeout=2 http://back-end-api-app
# Должен вернуться HTML (страница Nginx) — трафик есть.

# Запрещено: чужая пара (здесь ожидается ошибка/таймаут, не успех)
wget -qO- --timeout=2 http://admin-back-end-api-app || true
# Если здесь вы получаете HTML — изоляция не работает, см. раздел «Если изоляция не срабатывает».

exit
```

---

### 3. Тестовый под с меткой `role=admin-front-end` (доступ только к admin-back-end-api)

**Из этого пода** запрос к `admin-back-end-api-app` **должен быть успешным** (это разрешённая пара). Успешный ответ здесь — норма.

```bash
kubectl run test-admin --rm -i -t --image=alpine -n task5 --labels=role=admin-front-end -- sh
```

Внутри пода:

```bash
# Разрешено (успешный ответ — нормально)
wget -qO- --timeout=2 http://admin-back-end-api-app

# Запрещено (другая пара — ожидается ошибка)
wget -qO- --timeout=2 http://back-end-api-app || true
exit
```

---

### 4. Одной командой (без интерактива)

Проверка, что тестовый под без меток не достаёт до сервиса (код выхода не 0):

```bash
kubectl run test-$RANDOM --rm -i --image=alpine -n task5 -- wget -qO- --timeout=2 http://back-end-api-app
# Ожидание: ошибка (трафик запрещён), pod завершится с ненулевым кодом.
```

---

### Итог

| Откуда (метка пода) | Куда (сервис)           | Ожидание (wget)  |
|---------------------|-------------------------|------------------|
| нет метки           | любой из четырёх        | ошибка/таймаут   |
| role=front-end      | back-end-api-app        | **успех** (HTML) |
| role=front-end      | admin-back-end-api-app  | **ошибка**       |
| role=admin-front-end| admin-back-end-api-app  | **успех** (HTML) |
| role=admin-front-end| back-end-api-app        | **ошибка**       |

**Успешный ответ от `admin-back-end-api-app` нормален только** при запросе из пода с меткой `role=admin-front-end` (п. 3). Если вы в поде **без метки** (п. 1) или с **role=front-end** (п. 2) и при этом получаете успех — изоляция не работает.

---

### Если изоляция не срабатывает

В обычном Minikube сетевые политики **не применяются**: по умолчанию используется CNI Kindnet, который не поддерживает NetworkPolicy. Нужно запускать кластер с Calico:

```bash
minikube delete
minikube start --cni=calico
```

После этого заново выполнить `./deploy-services.sh` и `kubectl apply -f non-admin-api-allow.yaml -n task5`, затем повторить проверки. Убедиться, что Calico работает: `kubectl get pods -n kube-system -l k8s-app=calico-node`.

## Метки (роли) сервисов

| Сервис (под/деплоймент) | Метка (role) |
|-------------------------|--------------|
| front-end-app | role=front-end |
| back-end-api-app | role=back-end-api |
| admin-front-end-app | role=admin-front-end |
| admin-back-end-api-app | role=admin-back-end-api |
