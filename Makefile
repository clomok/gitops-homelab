# Makefile for Kyle's GitOps Homelab

# --- VARIABLES ---
# Explicitly load .env for all infra commands
COMPOSE_NET = --env-file .env -f networks/compose.yaml
COMPOSE_INFRA = --env-file .env -f infra/traefik/compose.yaml -f infra/authentik/compose.yaml -f infra/cloudflared/compose.yaml -f infra/pihole/compose.yaml
COMPOSE_MANAGE = --env-file .env -f infra/management/compose.yaml

# --- HELPERS ---
.PHONY: all init up-infra up-manage up-apps down-all logs-traefik commit reset help

help:
	@echo "Usage:"
	@echo "  make up-infra     -> Start Networks & Core Infra"
	@echo "  make up-manage    -> Start Management Tools"
	@echo "  make up-apps      -> Start ALL application stacks"
	@echo "  make down-all     -> Stop EVERYTHING"
	@echo "  make commit       -> Git add + commit"
	@echo "  make init         -> Create directory structures"
	@echo "  make logs-traefik -> Follow Traefik logs"

# --- INITIALIZATION ---
init:
	@./init.sh

# --- MAINTENANCE ---
reset:
	@./reset.sh

# --- DOCKER CONTROLS ---
up-infra: init
	@echo "🚀 Starting Networks..."
	docker compose $(COMPOSE_NET) up -d
	@echo "🛡️ Starting Core Infra..."
	docker compose $(COMPOSE_INFRA) up -d

up-manage: init
	@echo "🛠️ Starting Management Stack..."
	docker compose $(COMPOSE_MANAGE) up -d

up-apps: init
	@echo "📦 Starting Applications..."
	@for d in apps/*/; do \
		if [ -f "$$d/compose.yaml" ]; then \
			echo "   -> Starting $$d"; \
			(cd "$$d" && docker compose --env-file ../../.env up -d); \
		fi \
	done

down-all:
	@echo "🛑 Stopping Applications..."
	@for d in apps/*/; do \
		if [ -f "$$d/compose.yaml" ]; then \
			echo "   -> Stopping $$d"; \
			(cd "$$d" && docker compose --env-file ../../.env down || true); \
		fi \
	done
	@echo "🛑 Stopping Infra & Networks..."
	-docker compose $(COMPOSE_MANAGE) down
	-docker compose $(COMPOSE_INFRA) down
	-docker compose $(COMPOSE_NET) down

logs-traefik:
	docker compose $(COMPOSE_INFRA) logs -f traefik

# --- GIT AUTOMATION ---
commit:
	@echo "🔍 Ensuring all 'data' folders are tracked..."
	@find . -type d -name "data" -not -path '*/.git*' -exec touch "{}/.gitkeep" \;
	@echo "🔍 Scanning for other empty directories..."
	@find . -type d -not -path '*/.git*' -exec sh -c 'ls -A "{}" | grep -q . || touch "{}/.gitkeep"' \;
	@echo "✅ Directory structure verified."
	@git add .
	@if [ -n "$(m)" ]; then \
		git commit -m "$(m)"; \
	else \
		printf "📝 Enter commit message: "; \
		read msg; \
		if [ -z "$$msg" ]; then \
			echo "❌ Error: Message cannot be empty."; \
			exit 1; \
		fi; \
		git commit -m "$$msg"; \
	fi
	@echo "🚀 Committed successfully! - Don't forget to run git push 😉"