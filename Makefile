# LiveKit Voice Agent Makefile
# Provides convenient commands for development and deployment

.PHONY: help install dev test lint format clean build deploy docker

# Default target
help: ## Show this help message
	@echo "LiveKit Voice Agent - Available Commands:"
	@echo "=========================================="
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# Installation
install: ## Install all dependencies
	@echo "Installing Python dependencies..."
	python3 -m venv .venv
	.venv/bin/pip install --upgrade pip
	.venv/bin/pip install -r requirements.txt
	@echo "Installing Node.js dependencies..."
	cd agent-starter-react && npm install
	@echo "Installation complete!"

install-dev: ## Install development dependencies
	@echo "Installing development dependencies..."
	.venv/bin/pip install pytest pytest-asyncio black flake8 mypy
	cd agent-starter-react && npm install --save-dev
	@echo "Development dependencies installed!"

# Development
dev: ## Start development servers
	@echo "Starting development servers..."
	@echo "Backend: http://localhost:8080"
	@echo "Frontend: http://localhost:3000"
	@echo "Press Ctrl+C to stop all servers"
	@trap 'kill %1; kill %2' INT; \
	python server.py & \
	cd agent-starter-react && npm run dev & \
	wait

dev-backend: ## Start only the backend server
	@echo "Starting backend server..."
	python server.py

dev-frontend: ## Start only the frontend server
	@echo "Starting frontend server..."
	cd agent-starter-react && npm run dev

# Testing
test: ## Run all tests
	@echo "Running Python tests..."
	.venv/bin/pytest tests/ -v
	@echo "Running frontend tests..."
	cd agent-starter-react && npm test

test-backend: ## Run backend tests only
	@echo "Running backend tests..."
	.venv/bin/pytest tests/ -v

test-frontend: ## Run frontend tests only
	@echo "Running frontend tests..."
	cd agent-starter-react && npm test

test-coverage: ## Run tests with coverage
	@echo "Running tests with coverage..."
	.venv/bin/pytest tests/ --cov=. --cov-report=html --cov-report=term
	cd agent-starter-react && npm run test:coverage

# Code Quality
lint: ## Run linting for all code
	@echo "Linting Python code..."
	.venv/bin/flake8 . --count --select=E9,F63,F7,F82 --show-source --statistics
	.venv/bin/mypy .
	@echo "Linting frontend code..."
	cd agent-starter-react && npm run lint

lint-backend: ## Run backend linting only
	@echo "Linting backend code..."
	.venv/bin/flake8 . --count --select=E9,F63,F7,F82 --show-source --statistics
	.venv/bin/mypy .

lint-frontend: ## Run frontend linting only
	@echo "Linting frontend code..."
	cd agent-starter-react && npm run lint

format: ## Format all code
	@echo "Formatting Python code..."
	.venv/bin/black .
	@echo "Formatting frontend code..."
	cd agent-starter-react && npm run format

format-backend: ## Format backend code only
	@echo "Formatting backend code..."
	.venv/bin/black .

format-frontend: ## Format frontend code only
	@echo "Formatting frontend code..."
	cd agent-starter-react && npm run format

# Building
build: ## Build the application for production
	@echo "Building frontend..."
	cd agent-starter-react && npm run build
	@echo "Build complete!"

build-docker: ## Build Docker image
	@echo "Building Docker image..."
	docker build -t livekit-voice-agent:latest .
	@echo "Docker image built!"

# Docker
docker: ## Run with Docker Compose
	@echo "Starting with Docker Compose..."
	docker-compose up -d
	@echo "Services started! Check http://localhost:8080"

docker-build: ## Build and run with Docker Compose
	@echo "Building and starting with Docker Compose..."
	docker-compose up --build -d
	@echo "Services built and started!"

docker-stop: ## Stop Docker Compose services
	@echo "Stopping Docker Compose services..."
	docker-compose down
	@echo "Services stopped!"

docker-logs: ## View Docker Compose logs
	docker-compose logs -f

# Deployment
deploy: ## Deploy to production (requires configuration)
	@echo "Deploying to production..."
	./scripts/deploy.sh --platform docker --environment production

deploy-vercel: ## Deploy frontend to Vercel
	@echo "Deploying frontend to Vercel..."
	./scripts/deploy.sh --platform vercel --environment production

deploy-railway: ## Deploy to Railway
	@echo "Deploying to Railway..."
	./scripts/deploy.sh --platform railway --environment production

deploy-heroku: ## Deploy to Heroku
	@echo "Deploying to Heroku..."
	./scripts/deploy.sh --platform heroku --environment production

# Environment
setup: ## Run setup script
	@echo "Running setup script..."
	./scripts/setup.sh

env-check: ## Check environment configuration
	@echo "Checking environment configuration..."
	@if [ ! -f .env ]; then \
		echo "❌ .env file not found. Run 'make setup' first."; \
		exit 1; \
	fi
	@echo "✅ .env file exists"
	@if grep -q "your-api-key" .env; then \
		echo "⚠️  Please update .env file with your actual API keys"; \
	else \
		echo "✅ .env file appears to be configured"; \
	fi

# Database
db-migrate: ## Run database migrations
	@echo "Running database migrations..."
	# Add migration commands here when database is added

db-seed: ## Seed database with test data
	@echo "Seeding database..."
	# Add seed commands here when database is added

# Monitoring
logs: ## View application logs
	@echo "Viewing application logs..."
	tail -f logs/app.log

health: ## Check application health
	@echo "Checking application health..."
	curl -f http://localhost:8080/health || echo "❌ Backend not responding"
	curl -f http://localhost:3000 || echo "❌ Frontend not responding"

# Cleanup
clean: ## Clean up generated files
	@echo "Cleaning up..."
	find . -type f -name "*.pyc" -delete
	find . -type d -name "__pycache__" -delete
	find . -type d -name "*.egg-info" -exec rm -rf {} +
	rm -rf .pytest_cache/
	rm -rf .coverage
	rm -rf htmlcov/
	rm -rf dist/
	rm -rf build/
	cd agent-starter-react && rm -rf .next/ out/ node_modules/.cache/
	@echo "Cleanup complete!"

clean-docker: ## Clean up Docker resources
	@echo "Cleaning up Docker resources..."
	docker-compose down -v
	docker system prune -f
	@echo "Docker cleanup complete!"

# Security
security-scan: ## Run security scans
	@echo "Running security scans..."
	.venv/bin/safety check
	cd agent-starter-react && npm audit
	@echo "Security scan complete!"

# SSL
ssl-setup: ## Set up SSL certificates for development
	@echo "Setting up SSL certificates..."
	./scripts/setup-ssl.sh --domain localhost --type self-signed --env development
	@echo "SSL setup complete!"

ssl-setup-prod: ## Set up SSL certificates for production
	@echo "Setting up SSL certificates for production..."
	@read -p "Enter your domain name: " domain; \
	./scripts/setup-ssl.sh --domain $$domain --type letsencrypt --env production
	@echo "SSL setup complete!"

ssl-generate: ## Generate SSL certificates manually
	@echo "Generating SSL certificates..."
	@read -p "Enter domain name: " domain; \
	./scripts/generate-ssl.sh --domain $$domain --type self-signed
	@echo "SSL certificates generated!"

ssl-test: ## Test SSL configuration
	@echo "Testing SSL configuration..."
	@if [ -f ssl/server.crt ]; then \
		openssl x509 -in ssl/server.crt -text -noout | grep -E "(Subject:|Issuer:|Not Before|Not After)"; \
	else \
		echo "No SSL certificate found. Run 'make ssl-setup' first."; \
	fi

# Documentation
docs: ## Generate documentation
	@echo "Generating documentation..."
	# Add documentation generation commands here
	@echo "Documentation generated!"

# Performance
benchmark: ## Run performance benchmarks
	@echo "Running performance benchmarks..."
	# Add benchmark commands here
	@echo "Benchmarks complete!"

# Release
release: ## Create a new release
	@echo "Creating new release..."
	@read -p "Enter version number: " version; \
	git tag -a v$$version -m "Release version $$version"; \
	git push origin v$$version
	@echo "Release v$$version created!"

# Development workflow
check: lint test ## Run linting and tests
	@echo "All checks passed!"

pre-commit: format lint test ## Run pre-commit checks
	@echo "Pre-commit checks passed!"

ci: install check build ## Run CI pipeline
	@echo "CI pipeline completed successfully!"

# Quick start
quick-start: setup env-check dev ## Quick start for new developers
	@echo "Quick start completed!"

# Help for specific targets
help-install: ## Show installation help
	@echo "Installation Commands:"
	@echo "  make install      - Install all dependencies"
	@echo "  make install-dev  - Install development dependencies"
	@echo "  make setup        - Run complete setup script"

help-dev: ## Show development help
	@echo "Development Commands:"
	@echo "  make dev          - Start both frontend and backend"
	@echo "  make dev-backend  - Start only backend"
	@echo "  make dev-frontend - Start only frontend"

help-test: ## Show testing help
	@echo "Testing Commands:"
	@echo "  make test         - Run all tests"
	@echo "  make test-backend - Run backend tests only"
	@echo "  make test-frontend- Run frontend tests only"
	@echo "  make test-coverage- Run tests with coverage"
