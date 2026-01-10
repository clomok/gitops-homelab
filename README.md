# 🏗️ Kyle's GitOps Homelab

Welcome to the central repository for the `domain.com` infrastructure.

This homelab utilizes a **Hybrid-Cloud Island Architecture**. It sits on the local Server VLAN (`192.168.30.x`) but operates as a self-contained datacenter with its own internal DNS, public ingress via Cloudflare Tunnels, and private access via Tailscale.

## 📚 Documentation

- **[Architecture & Plan](./plan.md):** The engineering specs, network topology, and DNS strategy. **Read this first.**
- **[Migration Roadmap](./transition.md):** Current status of the migration from the old stack.
- **[Service Template](./template.md):** Boilerplate for adding new services.

## 📂 Repository Structure

- **`apps/`**: Decentralized application stacks. Each app has its own folder (`compose.yaml`, `.env`, `./data`).
- **`infra/`**: Core services (Traefik, Authentik, DNS, Tunnel).
- **`networks/`**: Definition of the isolated Docker networks.

## 🚀 Management (Quick Start)

We use a `Makefile` to simplify Docker and Git operations.

### 🐳 Docker Controls

```bash
# Start Infrastructure (Networks, DNS, Traefik, Tunnel, Auth)
make up-infra

# Start Management Tools (Code-Server, Dockge, Dozzle)
make up-manage

# Start ALL Applications (Loops through apps/ folder)
make up-apps

# Stop Everything
make down-all

# Create commit to repo correctly (m="updates" is optional - you will be prompted)
make commit m="updates"
```

## 🔐 Access Zones

- **Public (`*.domain.com`):** Accessible via Internet. Traffic flows through **Cloudflare Tunnel** -> Traefik.
- **Private (`*.local.domain-can-be-different.com`):** Accessible via Tailscale/LAN. Traffic flows directly to Traefik IP.
