# AI / LLM Context & Architectural Decisions

## 🏝️ The "Island" Architecture (Split-Horizon)

This lab uses a split-horizon DNS strategy to separate Public vs. Private traffic.

- **Public (Zone A):** Traffic flows via Cloudflare Tunnel.

  - _DNS:_ CNAME to Tunnel UUID (Proxied/Orange Cloud).
  - _Auth:_ Protected by Authentik (Forward Auth) or Tunnel Access Rules.
  - _SSL:_ Valid Let's Encrypt Certs (DNS-01 Challenge).
  - _Example:_ `auth.domain.com`, `whoami.domain.com`

- **Private (Zone B):** Traffic flows via LAN IP (e.g., `192.168.30.x`).
  - _DNS:_ A-Record to LAN IP (DNS Only/Grey Cloud).
  - _Auth:_ Network Layer (only accessible via LAN/VPN).
  - _SSL:_ Valid Let's Encrypt Certs (DNS-01 Challenge).
  - _Example:_ `traefik.local.domain.com`

## 🔧 Key Technical Fixes (Session History)

### 1. Traefik Versioning

- **Issue:** Docker Engine v29+ dropped support for API v1.24.
- **Fix:** Must use `traefik:v3.6` (or newer), NOT `v3.0`.

### 2. Windows Line Endings (CRLF)

- **Issue:** `.env` file was corrupted with `^M` characters, preventing Docker from reading secrets.
- **Fix:** Always write files using Unix line endings (`LF`).
- **Command:** `sed -i 's/\r$//' .env`

### 3. Cloudflare Tunnel Wildcards

- **Issue:** UI warns about wildcard DNS creation and refuses to auto-create records.
- **Fix:** Manually create the CNAME `*` in Cloudflare DNS first, then ignore the UI warning in the Tunnel dashboard when adding the route.
- **Config:** "No TLS Verify" must be ON for the Tunnel to talk to Traefik's self-signed backend.

### 4. Makefile "Down-All" Crash

- **Issue:** Empty `compose.yaml` files in `apps/` caused the loop to crash.
- **Fix:** Added `|| true` to the stop command in Makefile to ensure it continues even on error.

## 📝 Future Prompt Context

_If starting a new chat, paste this section to orient the AI:_

> "I am running a GitOps Homelab using Docker Compose and Make.
> **Architecture:** Split-Horizon DNS (Public via CF Tunnel, Private via LAN IP).
> **Domains:** Uses `domain.com` (Public) and `local.domain.com` (Private).
> **Stack:** Traefik v3.6 (DNS-01 Challenge), Authentik, Pi-hole, Cloudflared.
> **Status:** Core infra is stable. Apps work on both public/private routes with valid SSL."
