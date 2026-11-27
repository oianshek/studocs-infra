# StudDocs: публичный стенд бесплатно

## Почему туннель, а не бесплатный хостинг
Бесплатные веб-сервисы Render блокируют исходящие порты 25, 465 и 587, то есть письма через SMTP там не уйдут. Бесплатный вариант без карты: стенд крутится на вашем компьютере, а наружу его отдаёт ngrok.

Условия ngrok free: один постоянный dev-домен, около 1 ГБ исходящего трафика и 20 тысяч запросов в месяц, при первом заходе посетитель видит страницу-предупреждение ngrok (кнопка «Visit Site»). Стенд доступен, только пока компьютер включён, не спит и работает `ngrok`.

## 1. Один раз
```bash
brew install ngrok
```
Зарегистрируйтесь на ngrok.com, возьмите authtoken в личном кабинете и выполните:
```bash
ngrok config add-authtoken <ваш токен>
```
Там же, в разделе Domains, посмотрите свой dev-домен.

## 2. Настроить `studocs-backend/.env.prod`
Если файла ещё нет, выполните `make env`: он создаст env-файлы из шаблонов и сгенерирует секреты.
- `FRONTEND_URL=https://<ваш dev-домен>` (без слеша в конце);
- `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM`: Gmail и пароль приложения, см. `studocs-backend/MAIL_SETUP.md`;
- пароли деканата и студентов уже сгенерированы: `SEED_DEAN_PASSWORD`, `SEED_STUDENT_PASSWORD`.

## 3. Запустить (из `studocs-infra`)
Проверить локально можно без ngrok: после шагов ниже откройте `http://localhost:8080` в Chrome (для этого временно укажите `FRONTEND_URL=http://localhost:8080`). Посетителям по ссылке ngrok при первом заходе показывает предупреждение: нужно нажать «Visit Site».

Нужны миграции в `studocs-backend/alembic/versions/` для всех изменений моделей (создаются на dev-стенде: `make migrations m="..."`).

```bash
make prod-up
make prod-migrate
make prod-seed
make prod-seed-demo
make prod-test-mail to=<ваш адрес>
make tunnel
```
`prod-seed` и `prod-seed-demo` нужны только при первом запуске. `make tunnel` держит терминал открытым.

Чтобы Mac не уснул, пока идёт показ, в отдельном окне:
```bash
caffeinate -dims
```

## Reverse proxy
Наружу опубликован только контейнер `proxy` (nginx), конфиг: `nginx/default.conf`.

| Путь | Куда |
|---|---|
| `/api/*` | backend |
| всё остальное | статический фронт (`web`) |

Swagger наружу не проксируется. На вход стоит ограничение частоты, размер загрузки до 25 МБ. После правки конфига: `make prod-restart-proxy`.

## Управление
| Команда | Что делает |
|---|---|
| `make prod-logs` | логи |
| `make prod-up` | пересобрать и применить изменения кода или `.env.prod` |
| `make prod-down` | остановить, данные остаются |
| `make prod-down-v` | удалить базу и файлы стенда |

## Прежде чем раздавать ссылку
- Это прототип. Не загружайте настоящие документы и персональные данные.
- Тот, у кого есть пароль деканата, может рассылать письма с вашего Gmail. Отдавайте его только своим, лучше используйте отдельный ящик.
- После показа остановите туннель (Ctrl+C) и стенд (`make prod-down`).

## Круглосуточно
Тот же `docker-compose.prod.yml` запускается на любой виртуальной машине с Docker (например, Oracle Cloud Always Free: нужна карта для регистрации, простаивающие машины могут забрать). Там понадобятся свой домен и HTTPS перед сервисом `web`.

## Показ по запросу (всё уже настроено)
Контейнеры стартуют сами вместе с Docker (`restart: unless-stopped`). Чтобы выдать ссылку:
1. Запустить Docker Desktop.
2. Из `studocs-infra`: `make prod-up`, затем `make tunnel`.
3. Отправить `https://<ваш dev-домен>`. Ссылка всегда одна и та же.
4. Не давать компьютеру уснуть, пока смотрят.

## Windows
Нужны Docker Desktop (режим WSL2) и ngrok (`winget install ngrok.ngrok`). Три репозитория должны лежать рядом в одной папке, `.env.prod` перенести в `studocs-backend` вручную. `make` в Windows нет, те же действия в PowerShell из `studocs-infra`:

```powershell
docker compose -f docker-compose.prod.yml up --build -d
docker compose -f docker-compose.prod.yml run --build --rm backend alembic upgrade head
docker compose -f docker-compose.prod.yml run --rm backend python -m app.jobs.seed
docker compose -f docker-compose.prod.yml run --rm backend python -m app.jobs.seed_demo
docker compose -f docker-compose.prod.yml run --rm worker python -m app.jobs.test_mail you@example.org
ngrok http 8080
```

Вторая, третья и четвёртая команды нужны только при первом запуске. База и файлы между компьютерами не переносятся: на новой машине стенд заполняется заново.
