# Makefile for Kyle's GitOps Homelab

# --- VARIABLES ---
COMPOSE_NET = -f networks/compose.yaml
COMPOSE_INFRA = -f infra/traefik/compose.yaml -f infra/authentik/compose.yaml -f infra/cloudflared/compose.yaml -f infra/pihole/compose.yaml
COMPOSE_MANAGE = -f infra/management/compose.yaml

# --- HELPERS ---
.PHONY: all up-infra up-manage up-apps down-all logs-traefik commit

help:
	@echo "Usage:"
	@echo "  make up-infra     -> Start Networks & Core Infra"
	@echo "  make up-manage    -> Start Code-Server, Dockge, Dozzle"
	@echo "  make up-apps      -> Start ALL application stacks"
	@echo "  make commit       -> Git add + commit (Auto-adds .gitkeep)"
	@echo "  make logs-traefik -> Follow Traefik logs"

# --- DOCKER CONTROLS ---
up-infra:
	@echo "🚀 Starting Networks..."
	docker compose $(COMPOSE_NET) up -d
	@echo "🛡️ Starting Core Infra..."
	docker compose $(COMPOSE_INFRA) up -d

up-manage:
	@echo "🛠️ Starting Management Stack..."
	docker compose $(COMPOSE_MANAGE) up -d

up-apps:
	@echo "📦 Starting Applications..."
	@for d in apps/*/; do \
		if [ -f "$$d/compose.yaml" ]; then \
			echo "   -> Starting $$d"; \
			(cd "$$d" && docker compose up -d); \
		fi \
	done

down-all:
	@echo "🛑 Stopping Applications..."
	@for d in apps/*/; do \
		if [ -f "$$d/compose.yaml" ]; then \
			(cd "$$d" && docker compose down); \
		fi \
	done
	@echo "🛑 Stopping Infra & Networks..."
	docker compose $(COMPOSE_MANAGE) down
	docker compose $(COMPOSE_INFRA) down
	docker compose $(COMPOSE_NET) down

logs-traefik:
	docker compose -f infra/traefik/compose.yaml logs -f

# --- GIT AUTOMATION ---
commit:
	@echo "🔍 Ensuring all 'data' folders are tracked..."
	@# 1. Force add .gitkeep to ANY folder named 'data' (Solves your issue)
	@find . -type d -name "data" -not -path '*/.git*' -exec touch "{}/.gitkeep" \;
	
	@echo "🔍 Scanning for other empty directories..."
	@# 2. Add .gitkeep to other genuinely empty folders (like 'logs' or 'config')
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
	@echo "🚀 Committed successfully! - Don't forget to  run git push 😉"