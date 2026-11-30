SHELL := /bin/bash
.DEFAULT_GOAL := help
-include .env

APP_PORT ?= 8000

.PHONY: help init build build.prod start stop restart logs shell composer.install check k6.smoke k6.load k6.stress

help: ## Display available commands
	@printf "\033[0;36mAvailable commands:\033[0m\n"
	@grep -hE '^[a-zA-Z0-9_.-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[0;32m  %-15s\033[0m %s\n", $$1, $$2}'

init: ## Create .env from .env.template with current UID/GID
	@[[ -f .env ]] || sed -e "s/^UID=.*/UID=$$(id -u)/" -e "s/^GID=.*/GID=$$(id -g)/" .env.template > .env
	@printf "\033[0;36m.env is ready\033[0m\n"

build: ## Build dev image
	@printf "\033[0;36mBuilding dev image ...\033[0m\n"
	@docker compose build

build.prod: ## Build prod image (linux/arm64)
	@printf "\033[0;36mBuilding prod image ...\033[0m\n"
	@docker build --platform linux/arm64 -f docker/rapira/Dockerfile --target prod -t php-rapira-example:prod .

start: ## Start environment
	@printf "\033[0;36mStarting environment ...\033[0m\n"
	@[[ -f .env ]] || (echo ".env not found, run: make init" && exit 1)
	@docker compose up -d

stop: ## Stop environment
	@printf "\033[0;36mStopping environment ...\033[0m\n"
	@docker compose down

restart: ## Restart app to reload resident PHP code
	@docker compose restart app

logs: ## Follow app logs
	@docker compose logs -f app

shell: ## Open shell in app container
	@docker compose exec -u www-data app sh

composer.install: ## Run composer install
	@docker compose exec -u www-data app composer install

check: ## Send test request to app
	@curl -sS http://127.0.0.1:$(APP_PORT)/hello

k6.smoke: ## Run k6 smoke test
	@printf "\033[0;36mk6 smoke test: \033[0m\n"
	@docker compose --profile k6 run --rm k6 run /scripts/smoke.js

k6.load: ## Run k6 load test (1000 RPS for 30s)
	@printf "\033[0;36mk6 load test: \033[0m\n"
	@docker compose --profile k6 run --rm k6 run /scripts/load.js

k6.stress: ## Run k6 stress test (ramp 1000 -> 20000 RPS, stops at the limit)
	@printf "\033[0;36mk6 stress test: \033[0m\n"
	@docker compose --profile k6 run --rm k6 run /scripts/stress.js
