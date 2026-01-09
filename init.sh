#!/bin/bash
# Startup Initialization Script
# Ensures all required directories exist before Docker starts.

echo "👷 Checking directory structure..."

# --- Function to create folder if missing ---
ensure_dir() {
    if [ ! -d "$1" ]; then
        echo "   ➕ Creating: $1"
        mkdir -p "$1"
    fi
}

# --- Function to create empty file if missing ---
ensure_file() {
    if [ ! -f "$1" ]; then
        echo "   ➕ Creating file: $1"
        touch "$1"
    fi
}

# --- 1. CORE INFRASTRUCTURE ---
# Traefik
ensure_dir "infra/traefik/data"
ensure_file "infra/traefik/data/acme.json"
chmod 600 infra/traefik/data/acme.json # Secure permissions

# Pi-hole
ensure_dir "infra/pihole/data/etc-pihole"
ensure_dir "infra/pihole/data/etc-dnsmasq.d"

# Authentik
ensure_dir "infra/authentik/data/database"
ensure_dir "infra/authentik/data/redis"
ensure_dir "infra/authentik/data/media"
ensure_dir "infra/authentik/data/certs"
ensure_dir "infra/authentik/data/custom-templates"

# --- 2. APPS ---
# Homepage
ensure_dir "apps/gethomepage/data/config"

# Watchtower
ensure_dir "apps/watchtower/data"

echo "✅ Initialization complete."