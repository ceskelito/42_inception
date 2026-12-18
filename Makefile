# `srcs/.env` is the single source of truth for runtime variables.
ENV_FILE		= ./srcs/.env
COMPOSE_FILE		= ./srcs/docker-compose.yml

MKDIR			= mkdir -p
COMPOSE			= docker compose -f $(COMPOSE_FILE)

# Resolve INCEPTION_DATA_HOME from `srcs/.env` when not explicitly provided.
INCEPTION_DATA_HOME ?= $(shell [ -f "$(ENV_FILE)" ] && set -a && . "$(ENV_FILE)" >/dev/null 2>&1 && printf '%s' "$$INCEPTION_DATA_HOME")
INCEPTION_DATA_HOME := $(if $(strip $(INCEPTION_DATA_HOME)),$(strip $(INCEPTION_DATA_HOME)),$(HOME)/data)
export INCEPTION_DATA_HOME

DATA_DIR		= $(INCEPTION_DATA_HOME)
DATA_SUBDIRS		= wp-websites wp-database

all: up ## Same as up (default target)

up: env_file data_dirs check_tls ## Build and start containers after checks
	$(COMPOSE) up -d --build --remove-orphans

down: ## Stop and remove containers
	$(COMPOSE) down --remove-orphans

start: ## Start existing containers
	$(COMPOSE) start

stop: ## Stop running containers
	$(COMPOSE) stop

logs: ## Follow container logs
	$(COMPOSE) logs -f

ps: ## Show container status
	$(COMPOSE) ps

restart: ## Restart all containers
	$(COMPOSE) restart

clean: down ## Same as down

fclean: ## Remove containers, volumes and images (keeps host data)
	$(COMPOSE) down -v --rmi all --remove-orphans

purge: fclean ## Also delete persistent data (irreversible) (requires sudo)
	sudo find $(foreach d,$(DATA_SUBDIRS),"$(DATA_DIR)/$(d)")

re: ## fclean + all (full rebuild)
	$(MAKE) fclean
	$(MAKE) all

env_file:
	@test -f $(ENV_FILE) || { \
		echo "error: $(ENV_FILE) not found"; \
		echo "hint: cp ./srcs/env.example ./srcs/.env"; \
		echo "hint: then change the variables as your needs"; \
		exit 1; \
	}

data_dirs:
	$(MKDIR) $(foreach d,$(DATA_SUBDIRS),"$(DATA_DIR)/$(d)")

check_tls:
	@test -f ./secrets/tls_crt -a -f ./secrets/tls_key || { \
		echo "error: missing TLS files in ./secrets"; \
		echo "hint: run 'make certs' to generate self-signed certificates"; \
		echo "hint: or provide your own files at ./secrets/tls_crt and ./secrets/tls_key"; \
		exit 1; \
	}

certs: env_file ## Generate TLS certificates (idempotent)
	@bash srcs/make_certs.sh

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

.PHONY: all up down start stop logs ps restart clean fclean purge re \
	env_file data_dirs check_tls certs help
