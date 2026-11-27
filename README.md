# StudDocs

**Документы для деканата — в одном месте.** Деканат запрашивает у студентов документы, студенты загружают сканы, деканат проверяет их, а из принятых справок формируется реестр льготных статусов. Это прототип.

Это главный репозиторий: отсюда запускается весь проект. Инструкция написана так, чтобы пройти её с нуля без знания проекта.

## Из чего состоит проект

| Репозиторий | Что внутри | Ссылка |
|---|---|---|
| `studocs-infra` (этот) | запуск: Docker Compose, Makefile, nginx | https://github.com/oianshek/studocs-infra |
| `studocs-backend` | API (FastAPI), база (PostgreSQL), рассылка писем | https://github.com/oianshek/studocs-backend |
| `studocs-frontend` | сайт (React) | https://github.com/oianshek/studocs-frontend |

## 1. Что установить

| Программа | Зачем | Где взять |
|---|---|---|
| Docker Desktop | запускает всё приложение | https://www.docker.com/products/docker-desktop/ |
| Git | скачать код | macOS: `xcode-select --install`; Windows: https://git-scm.com/download/win |
| make | короткие команды | macOS: ставится вместе с `xcode-select --install`; в Windows необязателен, см. раздел 8 |

Python, Node.js и PostgreSQL ставить **не нужно**: они работают внутри Docker.

После установки **запустите Docker Desktop** и дождитесь, пока он напишет, что работает.

## 2. Скачать код

Откройте терминал. Все три репозитория должны лежать **рядом, в одной папке, с этими именами**:

```bash
mkdir studdocs && cd studdocs
git clone https://github.com/oianshek/studocs-infra.git
git clone https://github.com/oianshek/studocs-backend.git
git clone https://github.com/oianshek/studocs-frontend.git
cd studocs-infra
```

Все команды дальше выполняются из папки `studocs-infra`.

## 3. Первый запуск

```bash
make env          # 1. создаёт файлы настроек и сам придумывает пароли
make up-d         # 2. скачивает и запускает всё (первый раз несколько минут)
make migrate      # 3. создаёт таблицы в базе
make seed         # 4. создаёт учётку деканата и справочники
make seed-demo    # 5. демо-студенты и сборы (можно пропустить)
```

Пока не выполнен шаг 3, в логах будет ошибка `relation ... does not exist` — это нормально.

## 4. Открыть и войти

Сайт: **http://localhost:3000**

Пароли придуманы на шаге 1, посмотреть их:

```bash
grep SEED_ ../studocs-backend/.env.dev
```

| Кто | Логин | Пароль |
|---|---|---|
| Деканат | `dean@studocs.local` | `SEED_DEAN_PASSWORD` |
| Демо-студент | `pupkin@stud.example.kz` | `SEED_STUDENT_PASSWORD` |

Что есть у других демо-студентов: `kolbaskin@` черновик, `borshev@` отправленная и принятая заявки, `cheburekov@` доработка, `testov@` отменённая заявка (все `@stud.example.kz`).

Документация API (для разработчиков): http://localhost:8000/docs

## 5. Повседневные команды

| Команда | Что делает |
|---|---|
| `make up-d` | запустить в фоне; повторить после правки файла настроек |
| `make up` | запустить с выводом логов в терминал (остановка Ctrl+C) |
| `make logs` | логи backend |
| `docker compose logs -f worker` | логи рассылки писем |
| `docker compose restart frontend` | перезапустить сайт |
| `make down` | остановить, данные сохраняются |
| `make down-v` | остановить и **удалить базу и все файлы** |
| `make migrations m="что изменили"` | создать миграцию после изменения моделей |
| `make migrate` / `make downgrade` | применить / откатить миграцию |

Изменения в коде backend и frontend подхватываются сами. После изменения писем или воркера: `docker compose restart worker`. После добавления npm-пакета: `docker compose up --build -d -V frontend`. После изменения `requirements.txt`: `make up-d`.

## 6. Почта

Без настройки письма не отправляются (приглашения, новые сборы, отказы, принятие). Настройка — только файл `../studocs-backend/.env.dev`, код менять не нужно: [инструкция](https://github.com/oianshek/studocs-backend/blob/main/MAIL_SETUP.md) (локально `../studocs-backend/MAIL_SETUP.md`).

```bash
make up-d
docker compose run --rm worker python -m app.jobs.test_mail you@example.org
```

## 7. Показать другим по ссылке

Отдельный «боевой» режим с nginx и ссылкой через ngrok: [DEPLOY.md](DEPLOY.md).

## 8. Windows без make

1. `make env` заменяется запуском в **Git Bash**: `sh scripts/init-env.sh`
2. Остальное в PowerShell:

```powershell
docker compose up --build -d
docker compose run --build --rm backend alembic upgrade head
docker compose run --rm backend python -m app.jobs.seed
docker compose run --rm backend python -m app.jobs.seed_demo
```

Для остальных команд откройте `Makefile`: там видно, что стоит за каждой.

## 9. Если что-то не работает

| Что видно | Что делать |
|---|---|
| `Cannot connect to the Docker daemon` | запустить Docker Desktop |
| `port is already allocated` | порт 3000, 8000 или 5432 занят другой программой (часто локальный PostgreSQL): остановить её |
| `env file ... not found` | не выполнен `make env` или репозитории лежат не рядом |
| `relation ... does not exist` | `make migrate` |
| `Demo data already seeded` | демо-данные уже есть; заново: `make down-v` и шаги 2–5 |
| Не пускает с паролем | пароль берётся из того файла, с которым выполнялся `make seed` |
| `set: illegal option` в логах backend (Windows) | переводы строк CRLF: скачайте репозиторий заново |
| Сайт не обновляется после правок | обновить страницу, затем `docker compose restart frontend` |
| Письма не приходят | смотрите «Спам» и раздел ошибок в `MAIL_SETUP.md` |

## Ограничения прототипа

Нет восстановления пароля, удаления документов, правки части справочников и автотестов. Дедлайн не блокирует отправку, а помечает заявку «Просрочена». WhatsApp только пишет в лог.
