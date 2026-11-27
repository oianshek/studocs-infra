DC = docker compose
.DEFAULT_GOAL := up

# create .env files from the templates (never overwrites existing ones)
.PHONY: env
env:
	sh scripts/init-env.sh

up:
	$(DC) down || true
	$(DC) up --build

up-d:
	$(DC) up --build -d

up-back:
	$(DC) up --build backend

down:
	$(DC) down

down-v:
	$(DC) down -v

logs:
	$(DC) logs -f backend

# Alembic (run manually, never from the agent)
migrate:
	$(DC) run --build --rm backend alembic upgrade head

migrations:
	$(DC) run --build --rm backend alembic revision --autogenerate -m "$(m)"

downgrade:
	$(DC) run --build --rm backend alembic downgrade -1

# Seed dean account + reference data (run manually, after migrate)
seed:
	$(DC) run --rm backend python -m app.jobs.seed

# Demo data: silly students, collections, applications (run manually, after seed)
seed-demo:
	$(DC) run --rm backend python -m app.jobs.seed_demo

# ---- Public stand (see DEPLOY.md). Database and files are separate from development. ----
PROD = docker compose -f docker-compose.prod.yml

prod-up:
	$(PROD) up --build -d

prod-down:
	$(PROD) down

prod-logs:
	$(PROD) logs -f proxy backend worker web

# apply changes of nginx/default.conf
prod-restart-proxy:
	$(PROD) up -d --force-recreate proxy

# run manually
prod-migrate:
	$(PROD) run --build --rm backend alembic upgrade head

prod-seed:
	$(PROD) run --rm backend python -m app.jobs.seed

prod-seed-demo:
	$(PROD) run --rm backend python -m app.jobs.seed_demo

# usage: make prod-test-mail to=you@example.org
prod-test-mail:
	$(PROD) run --rm worker python -m app.jobs.test_mail $(to)

# destroys the public stand's database and files
prod-down-v:
	$(PROD) down -v

tunnel:
	ngrok http 8080
