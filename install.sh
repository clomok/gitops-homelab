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

# 2. DOCKER INSTALLATION
# Uses the official Docker convenience script to ensure latest version
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}🐳 Docker not found. Installing...${NC}"
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    echo -e "${GREEN}✅ Docker installed.${NC}"
else
    echo -e "${GREEN}✅ Docker is already installed.${NC}"
fi

# 3. USER PERMISSIONS (Avoid Logout)
# Adds the user to the docker group so they don't need 'sudo' for docker commands
if ! groups "$REAL_USER" | grep -q "\bdocker\b"; then
    echo -e "${YELLOW}🔑 Adding $REAL_USER to docker group...${NC}"
    usermod -aG docker "$REAL_USER"
    GROUP_UPDATED=true
    echo -e "${GREEN}✅ User added to group.${NC}"
else
    GROUP_UPDATED=false
fi

# 4. PORT 53 CONFLICT FIX (Ubuntu/Debian)
# Resolves the conflict between Pi-hole and systemd-resolved
if lsof -i :53 -t >/dev/null; then
    echo -e "${YELLOW}🔧 Fixing Port 53 conflict (systemd-resolved)...${NC}"
    # Disable StubListener
    sed -r -i.orig 's/#?DNSStubListener=yes/DNSStubListener=no/g' /etc/systemd/resolved.conf
    # Replace symlink
    rm -f /etc/resolv.conf
    ln -s /run/systemd/resolve/resolv.conf /etc/resolv.conf
    systemctl restart systemd-resolved
    echo -e "${GREEN}✅ Port 53 freed.${NC}"
fi

# 5. REPOSITORY SETUP (Smart Detection)
CURRENT_DIR=$(pwd)
TARGET_DIR="$CURRENT_DIR/gitops-homelab"

# Case A: User cloned it, entered folder, and ran script
if [ -f "Makefile" ] && [ -d "infra" ]; then
    echo -e "${GREEN}📂 Detected running inside the repository.${NC}"
    PROJECT_ROOT="$CURRENT_DIR"

# Case B: User ran script from parent folder, but folder exists
elif [ -d "$TARGET_DIR" ]; then
    echo -e "${GREEN}📂 Existing 'gitops-homelab' folder found in current directory.${NC}"
    PROJECT_ROOT="$TARGET_DIR"

# Case C: Fresh Install (Clone required)
else
    echo -e "${YELLOW}📥 Cloning repository to ./gitops-homelab...${NC}"
    # Clone as the real user to avoid root permission issues later
    sudo -u "$REAL_USER" git clone "$REPO_URL" "$TARGET_DIR"
    PROJECT_ROOT="$TARGET_DIR"
fi

cd "$PROJECT_ROOT"

# 6. CONFIGURATION CHECK (.env)
if [ ! -f ".env" ]; then
    echo -e "${YELLOW}⚠️  .env file not found! Copying from example...${NC}"
    sudo -u "$REAL_USER" cp .env.example .env
    echo -e "${RED}🛑 ACTION REQUIRED: You must configure your .env file now.${NC}"
    echo -e "   Run: ${YELLOW}nano $PROJECT_ROOT/.env${NC}"
    echo -e "   Set your DOMAIN_PUBLIC, DOMAIN_PRIVATE, and passwords."
    echo -e "   Then re-run this script."
    exit 1
fi

# 7. INTERACTIVE CONFIRMATION
echo -e "${YELLOW}❓ Have you updated .env with your real secrets and domains? [y/N]${NC}"
read -r response
if [[ ! "$response" =~ ^[Yy]$ ]]; then
    echo -e "${RED}❌ Aborting. Please update .env and try again.${NC}"
    exit 1
fi

# 8. TRAEFIK CONFIG (HTTP Challenge Injection)
TRAEFIK_CONFIG="infra/traefik/compose.yaml"
# Only inject if we haven't already (check for the flag we are about to add)
if ! grep -q "acme.httpchallenge" "$TRAEFIK_CONFIG"; then
    echo -e "${YELLOW}🔧 Configuring Traefik for HTTP-01 Challenge (No API Key needed)...${NC}"
    # Insert the ACME flags before the "--api.dashboard" line to avoid breaking YAML syntax
    sed -i '/--api.dashboard/i \      - "--certificatesresolvers.production.acme.httpchallenge=true"\n      - "--certificatesresolvers.production.acme.httpchallenge.entrypoint=web"\n      - "--certificatesresolvers.production.acme.storage=/acme.json"' "$TRAEFIK_CONFIG"
    echo -e "${GREEN}✅ Traefik configured for HTTP Challenge.${NC}"
fi

# 9. PERMISSIONS & IGNITION
echo -e "${GREEN}🔒 Setting executable permissions...${NC}"
chmod +x init.sh reset.sh

echo -e "${GREEN}🚀 Launching Infrastructure...${NC}"

# Running the make command
COMMAND="make up-infra"

if [ "$GROUP_UPDATED" = true ]; then
    # Use 'sg' to execute the command with the new group membership immediately
    echo -e "${YELLOW}🔄 Using newgrp/sg wrapper to bypass logout...${NC}"
    sudo -u "$REAL_USER" sg docker -c "cd $PROJECT_ROOT && $COMMAND"
else
    # Run as the user (not root)
    sudo -u "$REAL_USER" bash -c "cd $PROJECT_ROOT && $COMMAND"
fi

echo -e "${GREEN}✅ Installation Complete!${NC}"
echo -e "   Check status with: cd $(basename "$PROJECT_ROOT") && docker ps"