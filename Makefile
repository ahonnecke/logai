SHELL = /bin/bash

# Binary name
BINARY_NAME = logai
DOCKER_IMAGE = logai

.PHONY: help build run test clean docker-build docker-run docker-clean

help: ## Show this help menu
	@echo 'Usage: make [TARGET]'
	@echo ''
	@echo 'Targets:'
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

build: ## Build the Go binary
	@echo "Building $(BINARY_NAME)..."
	go build -o $(BINARY_NAME) ./cmd/logai

run: ## Run the application (requires OPENAI_API_KEY)
	@echo "Running $(BINARY_NAME)..."
	@go run ./cmd/logai

test: ## Run all tests
	@echo "Running tests..."
	go test ./...

clean: ## Clean build artifacts
	@echo "Cleaning..."
	rm -f $(BINARY_NAME)

docker-build: ## Build Docker image
	@echo "Building Docker image $(DOCKER_IMAGE)..."
	docker build -t $(DOCKER_IMAGE) .

docker-run: ## Run Docker container (requires OPENAI_API_KEY)
	@echo "Running Docker container $(DOCKER_IMAGE)..."
	@docker run --rm -i -e OPENAI_API_KEY $(DOCKER_IMAGE)

docker-clean: ## Remove Docker image
	@echo "Removing Docker image $(DOCKER_IMAGE)..."
	docker rmi $(DOCKER_IMAGE) || true
