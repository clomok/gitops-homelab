# GitOps Homelab "The Island" 🏝️

A production-grade, split-horizon homelab setup managed via GitOps.

## 🏗️ Architecture

This lab uses a **Split-Horizon** ingress strategy to keep private services private while exposing specific apps to the public internet securely.

### Zone A: Public Ingress (Orange Cloud ☁️)

- **Traffic:** Internet -> Cloudflare Tunnel -> Traefik -> App
- **DNS:** CNAME to Tunnel UUID (Proxied)
- **Security:** Protected by Cloudflare WAF & Zero Trust.
- **Use Case:** `auth.domain.com`, `whoami.domain.com` (Services you need outside the house).

### Zone B: Private Ingress (Grey Cloud 🏠)

- **Traffic:** LAN Device -> Local IP -> Traefik -> App
- **DNS:** A-Record to LAN IP (DNS Only / Grey Cloud)
- **Security:** Firewall blocks all non-LAN traffic. Valid SSL via DNS-01 Challenge.
- **Use Case:** `traefik.local.domain.com`, `pihole.local.domain.com` (Admin dashboards).

## 🚀 Quick Start

### 1. Prerequisites

- Ubuntu Server (or Debian)
- - make sure `curl` is installed for the script
- Cloudflare Account (Tunnel + DNS API Token)

### 2. Installation

#### The Easy Way

```bash
curl -fsSL https://raw.githubusercontent.com/clomok/gitops-homelab/main/install.sh | sudo bash
```

_to specify an uncached version_

```bash
curl -fsSL https://raw.githubusercontent.com/clomok/gitops-homelab/main/install.sh?v=$(date +%s) | sudo bash
```

#### The Almost just as Easy Way

```bash
# Clone and enter
git clone https://github.com/clomok/gitops-homelab.git
cd gitops-homelab

# Copy secrets template
cp .env.example .env
nano .env # (Fill in tokens and domains)

# Launch
make up-infra

```

#### If you run into an error

Log out and log back in again. If you installed Docker for the first time with the `[install.sh](install.sh)` script, it needs to reload your user to work correctly.

## 🛠️ Management Commands

| Command             | Description                             |
| ------------------- | --------------------------------------- |
| `make up-infra`     | Start Core (Traefik, Auth, Tunnel, DNS) |
| `make up-apps`      | Start all apps in `apps/`               |
| `make up-manage`    | Start management tools                  |
| `make down-all`     | Stop everything                         |
| `make logs-traefik` | Tail Traefik logs                       |

## 📝 DNS Configuration Reference

| Type    | Name      | Proxy Status    | Purpose              |
| ------- | --------- | --------------- | -------------------- |
| `CNAME` | `*`       | ☁️ Proxied      | Public Wildcard      |
| `A`     | `*.local` | ☁️ **DNS Only** | Private LAN Wildcard |
