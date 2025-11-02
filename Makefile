SHELL = /bin/bash

# Use docker compose (not docker-compose) as per requirements
DC = docker compose
DC_LOCAL = docker compose -f docker-compose.yml -f docker-compose.local.yml
DC_CLOUD = docker compose -f docker-compose.yml -f docker-compose.cloud.yml

# Confirmation utility for destructive operations
CONFIRM = ./bin/confirm.sh

##
# Sysmic - Docker Compose Commands
#
# Command Organization:
#   local.*         - Local development (with Docker postgres)
#   cloud.*         - Cloud development (with external services)
#
# Service Commands:
#   *.up            - Start services
#   *.down          - Stop services
#   *.build         - Build containers
#   *.logs          - View logs
#   *.restart       - Restart services
#
# Individual Services:
#   *.web           - Web application
#   *.worker        - Worker service
#   *.bot           - Bot service
#   *.postgres      - PostgreSQL database
#   *.redis         - Redis cache
#
# Database Operations (local.db.* / cloud.db.*):
#   *.db.push       - Push schema (creates/updates tables)
#   *.db.migrate    - Run migrations
#   *.db.shell      - Open psql shell
#   *.db.tables     - List all tables
#   *.db.seed       - Seed database with initial data
#   *.db.init       - Auto-initialize (push + seed, idempotent)
#   *.db.clean      - Clean all data from tables
#   *.db.reset      - Full reset (clean + push + seed)
#
# Shell Access:
#   *.shell.web     - Shell into web container
#   *.shell.worker  - Shell into worker container
#   *.shell.bot     - Shell into bot container
##

.PHONY: help ci.install ci.pre-commit ci.pre-commit.fix ci.format ci.lint ci.lint.fix ci.build ci.test ci.all local.up local.up.d local.down local.build local.bu local.rebuild local.ps local.logs local.restart local.shell.web local.shell.worker local.shell.bot local.web local.worker local.bot local.postgres local.redis local.clean local.prune local.test.integration local.test.unit local.test.integration.lib local.test local.db.push local.db.migrate local.db.shell local.db.tables local.db.seed local.db.init local.db.clean local.db.reset cloud.up cloud.up.d cloud.down cloud.build cloud.bu cloud.rebuild cloud.ps cloud.logs cloud.restart cloud.shell.web cloud.shell.worker cloud.shell.bot cloud.web cloud.worker cloud.bot cloud.postgres cloud.redis cloud.clean cloud.prune cloud.test cloud.db.push cloud.db.migrate cloud.db.shell cloud.db.tables cloud.db.seed cloud.db.clean cloud.db.reset

help: ## Show this help menu
	@echo 'Usage: make [TARGET]'
	@echo ''
	@echo 'Targets:'
	@grep -E '^[a-zA-Z_.-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

##
# CI Commands - Run GitLab CI jobs locally
##

ci.install: ## Install dependencies (mimics CI install stage)
	@echo "Installing dependencies with pnpm..."
	corepack enable
	corepack prepare pnpm@10 --activate
	pnpm config set store-dir .pnpm-store
	pnpm install --frozen-lockfile

ci.pre-commit: ## Run pre-commit hooks on all files (mimics CI pre-commit stage)
	@echo "Running pre-commit hooks..."
	@echo "  - File quality checks (trailing whitespace, YAML/JSON validation)"
	@echo "  - Biome linting & formatting (auto-fixes)"
	@echo "  - TypeScript type checking"
	@echo ""
	pre-commit run --all-files

ci.pre-commit.fix: ## Run pre-commit hooks and auto-fix issues
	@echo "Running pre-commit hooks with auto-fix..."
	pre-commit run --all-files || true

ci.format: ## Run format check (mimics CI format stage)
	@echo "Running format check..."
	pnpm format:check

ci.lint: ## Run linting (mimics CI lint stage)
	@echo "Running biome lint..."
	pnpm biome:lint

ci.lint.fix: ## Fix linting issues automatically
	@echo "Fixing biome lint issues..."
	pnpm biome check --write --unsafe

ci.build: ## Build all packages (mimics CI build stage)
	@echo "Building all packages..."
	pnpm turbo build

ci.test: ## Run all tests (mimics CI test stage)
	@echo "Running all tests..."
	pnpm turbo test

ci.all: ci.install ci.pre-commit ci.format ci.lint ci.build ## Run all CI stages locally (install, pre-commit, format, lint, build)

local.up: ## Start all local services
	$(DC_LOCAL) up

local.up.d: ## Start all local services in detached mode
	$(DC_LOCAL) up -d

local.down: ## Stop all local services
	$(DC_LOCAL) down

local.build: ## Build or rebuild all local services
	$(DC_LOCAL) build

local.bu: ## Build and start all local services
	$(DC_LOCAL) build && $(DC_LOCAL) up

local.rebuild: ## Force rebuild all local services without cache
	$(DC_LOCAL) build --no-cache

local.ps: ## List all running local services
	$(DC_LOCAL) ps

local.logs: ## View logs from all local services
	$(DC_LOCAL) logs -f

local.restart: ## Restart all local services
	$(DC_LOCAL) restart

local.shell.web: ## Open a shell in the local web container
	$(DC_LOCAL) exec web sh

local.shell.worker: ## Open a shell in the local worker container
	$(DC_LOCAL) exec worker sh

local.shell.bot: ## Open a shell in the local bot container
	$(DC_LOCAL) exec bot sh

local.web: ## Start only the local web service
	$(DC_LOCAL) up web

local.worker: ## Start only the local worker service
	$(DC_LOCAL) up worker

local.bot: ## Start only the local bot service
	$(DC_LOCAL) up bot

local.postgres: ## Start only the local postgres service
	$(DC_LOCAL) up postgres

local.redis: ## Start only the local redis service
	$(DC_LOCAL) up redis

local.clean: ## Remove all local containers and volumes
	@$(CONFIRM) "Remove all LOCAL containers and volumes" && $(DC_LOCAL) down -v

local.prune: ## Remove all unused local containers, networks, images, and volumes
	@$(CONFIRM) --level high "Remove all unused Docker resources (containers, networks, images, volumes)" && docker system prune -a --volumes

local.test.integration: ## Run all integration tests (worker API + AI workflows)
	@echo "Starting required services..."
	$(DC_LOCAL) up -d worker postgres
	@echo "Waiting for services to be ready..."
	@sleep 5
	@echo "Running integration tests inside worker container..."
	$(DC_LOCAL) exec -w /app/apps/worker worker npx vitest run --reporter=verbose

local.test.unit: ## Run unit tests (AI library)
	@echo "Running unit tests..."
	cd packages/lib && pnpm test:unit

local.test.integration.lib: ## Run lib integration tests
	@echo "Running lib integration tests..."
	cd packages/lib && pnpm test:integration

local.test: local.test.unit local.test.integration.lib local.test.integration ## Run all tests (unit + integration)

local.db.push: ## Push schema to local postgres (creates/updates tables)
	$(DC_LOCAL) exec web pnpm db:push

local.db.migrate: ## Run migrations on local postgres
	$(DC_LOCAL) exec web pnpm db:migrate

local.db.shell: ## Open psql shell to local postgres
	$(DC_LOCAL) exec postgres psql -U sysmic -d sysmicdb

local.db.tables: ## List tables in local postgres
	$(DC_LOCAL) exec postgres psql -U sysmic -d sysmicdb -c "\dt"

local.db.seed: ## Seed local database with initial data
	$(DC_LOCAL) exec web pnpm db:seed

local.db.init: ## Initialize database (push schema + seed) - safe to run multiple times
	@./bin/init-database.sh

local.db.clean: ## Clean all data from local database tables
	@$(CONFIRM) "Remove all data from LOCAL database tables" && $(DC_LOCAL) exec web pnpm db:clean

local.db.reset: ## Reset local database (clean + push + seed)
	@$(CONFIRM) "RESET LOCAL database (clean + push + seed)" && \
		(echo "Resetting local database..." && \
		echo "Step 1/3: Cleaning database..." && \
		$(DC_LOCAL) exec web pnpm db:clean && \
		echo "Step 2/3: Pushing schema..." && \
		$(DC_LOCAL) exec web pnpm db:push && \
		echo "Step 3/3: Seeding data..." && \
		$(DC_LOCAL) exec web pnpm db:seed && \
		echo "✅ Database reset complete!")

cloud.up: ## Start all cloud services
	$(DC_CLOUD) up

cloud.up.d: ## Start all cloud services in detached mode
	$(DC_CLOUD) up -d

cloud.down: ## Stop all cloud services
	$(DC_CLOUD) down

cloud.build: ## Build or rebuild all cloud services
	$(DC_CLOUD) build

cloud.bu: ## Build and start all cloud services
	$(DC_CLOUD) build && $(DC_CLOUD) up

cloud.rebuild: ## Force rebuild all cloud services without cache
	$(DC_CLOUD) build --no-cache

cloud.ps: ## List all running cloud services
	$(DC_CLOUD) ps

cloud.logs: ## View logs from all cloud services
	$(DC_CLOUD) logs -f

cloud.restart: ## Restart all cloud services
	$(DC_CLOUD) restart

cloud.shell.web: ## Open a shell in the cloud web container
	$(DC_CLOUD) exec web sh

cloud.shell.worker: ## Open a shell in the cloud worker container
	$(DC_CLOUD) exec worker sh

cloud.shell.bot: ## Open a shell in the cloud bot container
	$(DC_CLOUD) exec bot sh

cloud.web: ## Start only the cloud web service
	$(DC_CLOUD) up web

cloud.worker: ## Start only the cloud worker service
	$(DC_CLOUD) up worker

cloud.bot: ## Start only the cloud bot service
	$(DC_CLOUD) up bot

cloud.postgres: ## Start only the cloud postgres service
	$(DC_CLOUD) up postgres

cloud.redis: ## Start only the cloud redis service
	$(DC_CLOUD) up redis

cloud.clean: ## Remove all cloud containers and volumes
	@$(CONFIRM) --level high "Remove all CLOUD containers and volumes" && $(DC_CLOUD) down -v

cloud.prune: ## Remove all unused cloud containers, networks, images, and volumes
	@$(CONFIRM) --level high "Remove all unused Docker resources (containers, networks, images, volumes)" && docker system prune -a --volumes

cloud.test: ## Run all cloud integration tests
	@echo "Starting required services..."
	$(DC_CLOUD) up -d worker postgres
	@echo "Waiting for services to be ready..."
	@sleep 5
	@echo "Running integration tests inside worker container..."
	$(DC_CLOUD) exec -w /app/tests/integration worker pnpm test

cloud.db.push: ## Push schema to cloud postgres (creates/updates tables)
	$(DC_CLOUD) exec web pnpm db:push

cloud.db.migrate: ## Run migrations on cloud postgres
	$(DC_CLOUD) exec web pnpm db:migrate

cloud.db.shell: ## Open psql shell to cloud postgres
	$(DC_CLOUD) exec postgres psql -U sysmic -d sysmicdb

cloud.db.tables: ## List tables in cloud postgres
	$(DC_CLOUD) exec postgres psql -U sysmic -d sysmicdb -c "\dt"

cloud.db.seed: ## Seed cloud database with initial data
	$(DC_CLOUD) exec web pnpm db:seed

cloud.db.clean: ## Clean all data from cloud database tables
	@$(CONFIRM) --level high "Remove all data from CLOUD database tables" && $(DC_CLOUD) exec web pnpm db:clean

cloud.db.reset: ## Reset cloud database (clean + push + seed)
	@$(CONFIRM) --level high "RESET CLOUD database (clean + push + seed)" && \
		(echo "Resetting cloud database..." && \
		echo "Step 1/3: Cleaning database..." && \
		$(DC_CLOUD) exec web pnpm db:clean && \
		echo "Step 2/3: Pushing schema..." && \
		$(DC_CLOUD) exec web pnpm db:push && \
		echo "Step 3/3: Seeding data..." && \
		$(DC_CLOUD) exec web pnpm db:seed && \
		echo "✅ Database reset complete!")
