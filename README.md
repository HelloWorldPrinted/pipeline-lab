# Pipeline Lab

[![ci](https://github.com/HelloWorldPrinted/pipeline-lab/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/HelloWorldPrinted/pipeline-lab/actions/workflows/ci.yml)

Приложение на Flask отвечает на два запроса. По адресу `/` оно возвращает название сервиса, канал и версию, по адресу `/health` отвечает `{"status":"ok"}`.

## Проверка на компьютере

Подойдут Python 3.12, Docker с Compose, GitHub CLI, JFrog CLI и jq. Для локальных тестов достаточно Python.

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r app/requirements-dev.txt
ruff check app
pytest app/tests -v
```

## Первый запуск JCR

1. Запустите `./setup.sh`. Скрипт создаст ключ и пароль PostgreSQL, затем поднимет оба контейнера. Данные сохраняются в томах Docker. Порты опубликованы только на этом компьютере.
2. В [интерфейсе JCR](http://localhost:8082/ui/) смените начальный пароль администратора, ознакомьтесь с лицензией и задайте Base URL `http://localhost:8081`.
3. Создайте удаленный Docker-репозиторий `docker-ghcr` с адресом `https://ghcr.io` и включенной авторизацией по токену. Для [публичного пакета](https://github.com/HelloWorldPrinted/pipeline-lab/pkgs/container/pipeline-lab) поля логина и пароля можно оставить пустыми. Добавьте этот источник в виртуальный репозиторий `docker`.
4. Создайте локальные Docker-репозитории `docker-staging-local` и `docker-release-local`.
5. Выполните `docker login localhost:8081` и `jf c add pipeline --url=http://localhost:8082`. Укажите данные JCR в интерактивном режиме. Выберите конфигурацию командой `jf c use pipeline` и проверьте ее через `jf rt ping`.

## От коммита до контейнера

Пуш в `main` запускает Ruff и pytest. Затем BuildKit собирает образ, Trivy проверяет его, и только после успешной проверки тот же образ отправляется в GHCR. Отдельная задача `smoke` скачивает образ по тегу `sha-` с полным хешем, проверяет HTTP-статус и сравнивает версию с ожидаемой.

Ветка `main` обновляет `latest`. Тег вида `v1.0.0` добавляет тег образа `1.0.0`. Для запуска следующего релиза из своего репозитория с правами на пуш используйте новую версию.

```bash
./release.sh 1.0.2
```

Скрипт создает git-тег на текущем коммите, ждет успешного завершения Actions, проверяет образ в staging, копирует его в release и запускает через Compose. Контейнер получает образ из JCR. В сборке используется linux/amd64, на Apple Silicon Docker Desktop запускает ее через эмуляцию.

## Проверка готового релиза и откат

На новом стенде сначала скопируйте опубликованные версии в локальный реестр. Для уже перенесенной версии достаточно команды `deploy.sh`.

```bash
./promote.sh 1.0.0
./promote.sh 1.0.1
./deploy.sh 1.0.1
curl -fsS localhost:8080/health
curl -fsS localhost:8080/
docker compose -f docker-compose.deploy.yml ps
time ./deploy.sh 1.0.0
./deploy.sh 1.0.1
```

Для остановки приложения выполните `docker compose -f docker-compose.deploy.yml down`. Стенд JCR останавливается командой `docker compose stop`.
