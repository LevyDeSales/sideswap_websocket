# Makefile para SideSwap WebSocket Proxy

.PHONY: help build run logs stop clean test lint format

help: ## Mostrar esta ajuda
	@echo "Comandos disponíveis:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

build: ## Construir a imagem Docker
	docker build -t sideswap-proxy .

run: ## Executar o container
	docker-compose up -d

logs: ## Ver logs do container
	docker-compose logs -f

stop: ## Parar o container
	docker-compose down

clean: ## Limpar containers e imagens
	docker-compose down --rmi all --volumes --remove-orphans
	docker system prune -f

test: ## Executar testes
	dart test

lint: ## Verificar linting
	dart analyze

format: ## Formatar código
	dart format .

dev-setup: ## Configurar ambiente de desenvolvimento
	dart pub get
	dart pub run build_runner build --delete-conflicting-outputs

prod-build: ## Build para produção
	dart pub get
	dart pub run build_runner build --delete-conflicting-outputs
	dart compile exe bin/server.dart -o sideswap_proxy

deploy: ## Deploy completo (build + run)
	make build
	make run

restart: ## Reiniciar o container
	docker-compose restart

status: ## Ver status dos containers
	docker-compose ps
