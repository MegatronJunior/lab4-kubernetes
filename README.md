# Лабораторная работа №4 - Kubernetes

Проект из [лабораторной №2](https://github.com/MegatronJunior/lab2-docker/tree/feature/lab2-docker) перенесён с Docker Compose на Kubernetes. Используются те же Flask-приложение, Nginx и PostgreSQL. Исходный код приложения не изменён.

## Архитектура

```text
Клиент -> Nginx Service -> Nginx Pod
                              |
                              v
                         Flask Service -> Flask Pod
                                              |
                                        доступ к db:5432
                                              |
                                      PostgreSQL Pod -> PVC
```

Flask и Nginx запускаются через Deployment, PostgreSQL - через StatefulSet. Service обеспечивает доступ к подам по DNS-именам. Конфигурация Nginx хранится в ConfigMap, параметры PostgreSQL - в Secret. Для данных PostgreSQL используется PVC на 1 GiB.

Все ресурсы находятся в namespace `lab4`. NetworkPolicy разрешает обращения к Flask со стороны Nginx, а к PostgreSQL - со стороны Flask. Исходящие соединения от PostgreSQL запрещены. Для работы сетевых политик используется Calico. Приложение, как и в лабораторной №2, не выполняет запросы к базе данных; её доступность и сохранность данных проверяются отдельно.

## Требования

- Docker с Linux-контейнерами;
- Minikube и kubectl;
- Bash, OpenSSL, curl.

Под Windows команды выполняются в Ubuntu WSL с работающим Docker. Версия kubectl должна быть совместима с версией кластера.

## Запуск

Из корня проекта запустить отдельный кластер:

```bash
minikube start -p lab4 --driver=docker --cni=calico
```

Собрать образ и развернуть приложение:

```bash
bash scripts/deploy.sh
```

Скрипт собирает образ `lab2-app:1.0`, загружает его в Minikube, создаёт Secret со случайным паролем и последовательно запускает PostgreSQL, Flask и Nginx. При повторном запуске пароль и том PostgreSQL сохраняются. Публикация образа в Docker Hub не требуется.

## Проверка

Проверить состояние ресурсов и выполнить HTTP-запросы из отдельного пода внутри кластера:

```bash
bash scripts/test.sh
```

Запросы к `/` и `/health` должны вернуть `HTTP 200` и следующие ответы:

```json
{"message":"Hello from Docker!"}
```

```json
{"status":"ok"}
```

Скрипт также проверяет TCP-соединение от Flask к PostgreSQL.

Для доступа к приложению с локальной машины выполнить:

```bash
kubectl --context lab4 -n lab4 port-forward svc/nginx 8080:80
```

Оставить эту команду запущенной и в другом терминале выполнить:

```bash
curl -i http://127.0.0.1:8080/
curl -i http://127.0.0.1:8080/health
```

## Проверка постоянного хранилища

```bash
bash scripts/test-persistence.sh
```

Скрипт записывает строку в таблицу PostgreSQL, удаляет под `db-0`, дожидается создания нового пода и проверяет, что запись осталась в базе. UID пода изменится, а PVC сохранится.

## Масштабирование

Увеличить количество экземпляров Flask до трёх:

```bash
kubectl --context lab4 -n lab4 scale deployment/app --replicas=3
kubectl --context lab4 -n lab4 rollout status deployment/app
kubectl --context lab4 -n lab4 get pods -l app=flask
```

Вернуть исходное количество экземпляров:

```bash
kubectl --context lab4 -n lab4 scale deployment/app --replicas=1
kubectl --context lab4 -n lab4 rollout status deployment/app
```

## Скриншоты

### Состояние кластера

![Состояние кластера](screenshots/cluster.jpg)

### Проверка HTTP-запросов

![HTTP-запросы](screenshots/http.jpg)

### Проверка сохранности данных PostgreSQL

![Постоянное хранилище](screenshots/persistence.jpg)

### Масштабирование приложения

![Масштабирование](screenshots/scaling.jpg)

### Работа приложения в браузере

![Приложение](screenshots/application.jpg)

## Остановка

Остановить кластер с сохранением данных:

```bash
minikube stop -p lab4
```

Для повторного запуска выполнить `minikube start -p lab4 --driver=docker --cni=calico`.

Полностью удалить учебный кластер вместе с данными:

```bash
minikube delete -p lab4
```
