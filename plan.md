# 📐 Engineering Plan: The "Island" Architecture

## 1. Network Topology

The system runs on the Server VLAN (`192.168.30.x`) but isolates traffic into two distinct flows.

### A. The "Island" Concept

1.  **Public Ingress (Cloudflare Tunnel):**
    - No open ports on the firewall.
    - `cloudflared` container connects outbound to Cloudflare Edge.
    - Traffic for `${DOMAIN_PUBLIC}` (e.g., domain.com) is routed to `traefik`.
2.  **Private Ingress (Tailscale/LAN):**
    - Users connect via Tailscale (Subnet Router on VLAN).
    - Traffic for `${DOMAIN_PRIVATE}` (e.g., local.domain.com) hits the Docker Host IP directly.
3.  **Internal Resolution (The Glue):**
    - A local Pi-hole container serves DNS for the Docker network.
    - Ensures `app-A` can talk to `app-B` via URL, even if internet is down.

### B. Docker Networks

- `traefik-public`: Zone A Ingress - For internet-facing apps. Isolated from private apps.
- `traefik-private`: Zone B Ingress - For internal tools.
- `[app]-internal`: **Micro-Segmentation.** Each app gets its own isolated backend network (see Template).
- `dns-net`: A static subnet (`172.20.0.0/24`) for Pi-hole.

---

## 2. Infrastructure Stack

### I. Traefik (The Router)

- **Entrypoints:**
  - `websecure` (443): Receives traffic from Cloudflare Tunnel.
  - `websecure-local` (8443): Receives traffic from LAN/Tailscale.
- **Discovery:** Reads labels from `docker.sock`.

### II. Cloudflared (The Tunnel)

- **Config:** Managed via Cloudflare Zero Trust Dashboard (or config.yaml).
- **Route:** `*` (Wildcard) -> `http://traefik:80`.

### III. Internal Pi-hole

- **Role:** Authoritative DNS for the Docker Island.
- **Upstream:** Cloudflare (`1.1.1.1`).
- **Local Records:**
  - `${DOMAIN_PRIVATE}` -> `192.168.30.X` (Host IP).
  - `*.${DOMAIN_PRIVATE}` -> CNAME `${DOMAIN_PRIVATE}`.

### IV. Management Stack

- **Code-Server:** Web-based VS Code.
  - _Security:_ Protected by Authentik.
  - _Mounts:_ `/home/kyle/gitops-homelab` (The whole repo).
- **Dockge:** Stack manager.
  - _Mounts:_ `./apps` -> `/opt/stacks`.
- **Dozzle:** Log viewer.

---

## 3. Storage & Backups

- **Strategy:** Bind Mounts.
- **Location:** Data lives _inside_ the app folder: `apps/[app_name]/data`.
- **Backup Target:** The entire `/home/kyle/gitops-homelab` directory.
- **Procedure:** "Backup Agent" container runs nightly, pauses critical containers (or dumps DBs), and snapshots the whole GitOps directory to the NAS.

---

## 4. Reference Configs

### Network Definition (`networks/compose.yaml`)

```yaml
networks:
  traefik-public:
    name: traefik-public
    external: true
  traefik-private:
    name: traefik-private
    external: true
  dns-net:
    name: dns-net
    ipam:
      config:
        - subnet: 172.20.0.0/24
```

### Cloudflare Tunnel (`infra/cloudflared/compose.yaml`)

```yaml
services:
  tunnel:
    image: cloudflare/cloudflared
    command: tunnel run
    environment:
      - TUNNEL_TOKEN=${TUNNEL_TOKEN}
    networks:
      - traefik-public
```

### Code-Server (`infra/management/compose.yaml`)

```yaml
services:
  codeserver:
    image: lscr.io/linuxserver/code-server
    networks:
      - traefik-private
    volumes:
      - /home/kyle/gitops-homelab:/config/workspace
      - /var/run/docker.sock:/var/run/docker.sock
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.code.rule=Host(`code.${DOMAIN_PRIVATE}`)"
      - "traefik.http.routers.code.middlewares=authentik@docker"
```
