#!/bin/bash
set -e

# --- Configuration ---
REPO_URL="https://github.com/clomok/gitops-homelab.git" 
REAL_USER="${SUDO_USER:-$USER}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🚀 Starting Homelab Bootstrap...${NC}"

# 1. ROOT CHECK
if [ "$EUID" -ne 0 ]; then 
  echo -e "${RED}Please run as root (use sudo)${NC}"
  exit 1
fi

# 2. DEPENDENCY CHECK (Make & Docker)
echo -e "${YELLOW}🔍 Checking system dependencies...${NC}"

# Install Make if missing
if ! command -v make &> /dev/null; then
    echo -e "${YELLOW}🛠️  Make not found. Installing...${NC}"
    apt-get update && apt-get install -y make
    echo -e "${GREEN}✅ Make installed.${NC}"
fi

# Install Docker if missing
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}🐳 Docker not found. Installing...${NC}"
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    echo -e "${GREEN}✅ Docker installed.${NC}"
else
    echo -e "${GREEN}✅ Docker is already installed.${NC}"
fi

# 3. USER PERMISSIONS
if ! groups "$REAL_USER" | grep -q "\bdocker\b"; then
    echo -e "${YELLOW}🔑 Adding $REAL_USER to docker group...${NC}"
    usermod -aG docker "$REAL_USER"
    GROUP_UPDATED=true
    echo -e "${GREEN}✅ User added to group.${NC}"
else
    GROUP_UPDATED=false
fi

# 4. PORT 53 CONFLICT FIX
if lsof -i :53 -t >/dev/null; then
    echo -e "${YELLOW}🔧 Fixing Port 53 conflict (systemd-resolved)...${NC}"
    sed -r -i.orig 's/#?DNSStubListener=yes/DNSStubListener=no/g' /etc/systemd/resolved.conf
    rm -f /etc/resolv.conf
    ln -s /run/systemd/resolve/resolv.conf /etc/resolv.conf
    systemctl restart systemd-resolved
    echo -e "${GREEN}✅ Port 53 freed.${NC}"
fi

# 5. REPOSITORY SETUP
CURRENT_DIR=$(pwd)
TARGET_DIR="$CURRENT_DIR/gitops-homelab"

if [ -f "Makefile" ] && [ -d "infra" ]; then
    echo -e "${GREEN}📂 Detected running inside the repository.${NC}"
    PROJECT_ROOT="$CURRENT_DIR"
elif [ -d "$TARGET_DIR" ]; then
    echo -e "${GREEN}📂 Existing 'gitops-homelab' folder found in current directory.${NC}"
    PROJECT_ROOT="$TARGET_DIR"
else
    echo -e "${YELLOW}📥 Cloning repository to ./gitops-homelab...${NC}"
    sudo -u "$REAL_USER" git clone "$REPO_URL" "$TARGET_DIR"
    PROJECT_ROOT="$TARGET_DIR"
fi

cd "$PROJECT_ROOT"

# 6. CONFIGURATION CHECK
if [ ! -f ".env" ]; then
    echo -e "${YELLOW}⚠️  .env file not found! Copying from example...${NC}"
    sudo -u "$REAL_USER" cp .env.example .env
    echo -e "${RED}🛑 ACTION REQUIRED: You must configure your .env file now.${NC}"
    echo -e "   Run: ${YELLOW}nano $PROJECT_ROOT/.env${NC}"
    echo -e "   Set your DOMAIN_PUBLIC, DOMAIN_PRIVATE, and passwords."
    echo -e "   Then re-run this script."
    exit 1
fi

# 7. INTERACTIVE CONFIRMATION (PATCHED)
echo -e "${YELLOW}❓ Have you updated .env with your real secrets and domains? [y/N]${NC}"

# Force read from /dev/tty to bypass the curl pipe
if read -r response < /dev/tty; then
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo -e "${RED}❌ Aborting. Please update .env and try again.${NC}"
        exit 1
    fi
else
    echo -e "${RED}❌ Failed to read input. Are you running non-interactively?${NC}"
    exit 1
fi

# 8. TRAEFIK CONFIG
TRAEFIK_CONFIG="infra/traefik/compose.yaml"
if ! grep -q "acme.httpchallenge" "$TRAEFIK_CONFIG"; then
    echo -e "${YELLOW}🔧 Configuring Traefik for HTTP-01 Challenge (No API Key needed)...${NC}"
    sed -i '/--api.dashboard/i \      - "--certificatesresolvers.production.acme.httpchallenge=true"\n      - "--certificatesresolvers.production.acme.httpchallenge.entrypoint=web"\n      - "--certificatesresolvers.production.acme.storage=/acme.json"' "$TRAEFIK_CONFIG"
    echo -e "${GREEN}✅ Traefik configured for HTTP Challenge.${NC}"
fi

# 9. PERMISSIONS & IGNITION
echo -e "${GREEN}🔒 Setting executable permissions...${NC}"
chmod +x init.sh reset.sh

echo -e "${GREEN}🚀 Launching Infrastructure...${NC}"
COMMAND="make up-infra"

if [ "$GROUP_UPDATED" = true ]; then
    echo -e "${YELLOW}🔄 Using newgrp/sg wrapper to bypass logout...${NC}"
    sudo -u "$REAL_USER" sg docker -c "cd $PROJECT_ROOT && $COMMAND"
else
    sudo -u "$REAL_USER" bash -c "cd $PROJECT_ROOT && $COMMAND"
fi

echo -e "${GREEN}✅ Installation Complete!${NC}"
echo -e "   Check status with: cd $(basename "$PROJECT_ROOT") && docker ps"