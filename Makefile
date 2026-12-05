ifeq ($(OS),Windows_NT)
SHELL := powershell.exe
.SHELLFLAGS := -NoProfile -NonInteractive -Command
SETUP_ENV := if (-not (Test-Path backend/.env)) { Copy-Item backend/.env.example backend/.env }
THEN := ;
SUDO :=
else
SETUP_ENV := test -f backend/.env || cp backend/.env.example backend/.env
THEN := &&
SUDO := sudo
endif

# Configuração inicial
docker_setup:
	$(SETUP_ENV)
	docker volume create equaliza_dbdata

# Subir containers em modo desenvolvimento
docker_dev: docker_setup
	docker compose -f docker-compose.dev.yml build
	docker compose -f docker-compose.dev.yml up -d --wait
	docker compose -f docker-compose.dev.yml exec backend python manage.py migrate --fake-initial

# Regenerar o schema OpenAPI (openapi/schema.yml) e os tipos do frontend (src/types/api.d.ts)
gen_api:
	cd backend $(THEN) python manage.py spectacular --settings=config.settings.ci --file ../openapi/schema.yml
	cd frontend $(THEN) npm run gen:api

# Povoar o banco de desenvolvimento com dados de demonstração (recria a cada execução)
docker_seed:
	docker compose -f docker-compose.dev.yml exec backend python manage.py seed_demo

# Subir containers em modo produção
docker_prod: docker_setup
	docker compose -f docker-compose.prod.yml build
	docker compose -f docker-compose.prod.yml up -d
	docker compose -f docker-compose.prod.yml exec backend python manage.py migrate
	$(SUDO) docker restart equaliza-nginx-1

# Forçar rebuild limpo (apenas quando necessário)
docker_rebuild_dev:
	docker compose -f docker-compose.dev.yml build --no-cache
	docker compose -f docker-compose.dev.yml up -d

docker_rebuild_prod:
	docker compose -f docker-compose.prod.yml build --no-cache
	docker compose -f docker-compose.prod.yml up -d
	$(SUDO) docker restart equaliza-nginx-1

# Limpeza de containers, volumes e imagens antigas
docker_clean:
	docker system prune -af --volumes
