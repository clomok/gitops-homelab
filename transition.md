# 🚧 Migration Status & Roadmap

## Phase 1: The Foundation (Critical Path)

_The system cannot run until these are green._

- [ ] **VM Setup:** Create Docker Host VM (`192.168.30.X`).
- [ ] **External DNS:** Update Server VLAN Pi-hole -> `${DOMAIN_PRIVATE}` points to New VM IP.
- [ ] **Docker Networks:** Run `networks/compose.yaml`.
- [ ] **Internal DNS:** Deploy `infra/pihole` (Split DNS for the Island).
- [ ] **Cloudflare:** Create Tunnel, get Token, deploy `infra/cloudflared`.
- [ ] **Traefik:** Deploy `infra/traefik`.

## Phase 2: Core Infrastructure

- [ ] **Authentik:** Deploy & Connect to Traefik middlewares.
- [ ] **Management Stack:**
  - [ ] **Code-Server** (Verify Authentik protection).
  - [ ] **Dockge** (Verify it sees `apps/` folder).
  - [ ] **Dozzle**.
- [ ] **Ofelia** (Scheduler).
- [ ] **Watchtower**.

## Phase 3: Public Apps (`${DOMAIN_PUBLIC}`)

_Deploy one by one, verifying Cloudflare Tunnel access._

- [ ] WikiJS
- [ ] n8n
- [ ] FreeScout
- [ ] Zipline
- [ ] PairDrop
- [ ] PrivateBin
- [ ] SearXNG

## Phase 4: Private Apps (`${DOMAIN_PRIVATE}`)

_Deploy one by one, verifying Tailscale/LAN access._

- [ ] GetHomepage
- [ ] Beszel
- [ ] UptimeKuma (Needs access to `traefik-public` to monitor externals?)
- [ ] Syncthing
- [ ] Gotify
- [ ] Planka / Memos / Docmost
- [ ] Homebox / Karakeep / TwentyCRM
- [ ] FreshRSS

## Phase 5: Day 2 Operations

- [ ] **Backup:** Configure Borgmatic/Restic to backup `/home/kyle/gitops-homelab`.
- [ ] **Restore Test:** Delete `apps/wikijs` and restore from backup.
- [ ] **Logs:** Confirm Dozzle is capturing std-out.
