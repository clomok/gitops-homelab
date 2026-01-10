# 📋 New Service Template

Follow this guide to add a new application to the stack.

## Step 1: Directory Layout

Create a new folder inside `apps/` with the following structure.

```text
apps/
└── your-app-name/          <-- 1. Create this folder
    ├── compose.yaml        <-- 2. Create this file (Copy Step 2 below)
    ├── .env                <-- 3. Create this file (For secrets/variables)
    └── data/               <-- 4. Create this folder
        └── .gitkeep        <-- 5. (Required) "make commit" will add this automatically if folder is empty


```

**Quick Command:**

```bash
mkdir -p apps/your-app-name/data
touch apps/your-app-name/.env
touch apps/your-app-name/compose.yaml


```

---

## Step 2: The Base Template

Copy this content into `apps/your-app-name/compose.yaml` and uncomment the relevant sections.

```yaml
services:
  # --- FRONTEND SERVICE (Talks to Traefik) ---
  app-frontend:
    image: image-name:tag
    container_name: app-name
    restart: unless-stopped

    # --- NETWORK SELECTION ---
    networks:
      - traefik-public # [Ingress] Accessible via Internet (Tunnel)
      - traefik-private # [Ingress] Accessible via LAN/Tailscale
      - default-internal # [Backend] Access to Database/Redis ONLY

    # --- DATA PERSISTENCE ---
    volumes:
      - ./data/config:/config

    # --- CONFIGURATION ---
    environment:
      - PUID=${PUID}
      - PGID=${PGID}
      - TZ=${TZ}
      - DB_HOST=app-backend # Talks to backend via internal net

    # --- TRAEFIK LABELS ---
    labels:
      - "traefik.enable=true"

      # [OPTION A] PUBLIC CONFIG (${DOMAIN_PUBLIC})
      # ---------------------------------------------------------
      # - "traefik.docker.network=traefik-public"
      # - "traefik.http.routers.app-name.rule=Host(`app.${DOMAIN_PUBLIC}`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure"

      # [OPTION B] PRIVATE CONFIG (${DOMAIN_PRIVATE})
      # ---------------------------------------------------------
      # - "traefik.docker.network=traefik-private"
      # - "traefik.http.routers.app-name.rule=Host(`app.${DOMAIN_PRIVATE}`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure-local"

  # --- BACKEND SERVICE (Database/Cache) ---
  # Isolated! Cannot be reached by Traefik or other apps.
  app-backend:
    image: postgres:15-alpine
    container_name: app-name-db
    restart: unless-stopped
    networks:
      - default-internal
    volumes:
      - ./data/db:/var/lib/postgresql/data
    environment:
      - POSTGRES_USER=appuser
      - POSTGRES_PASSWORD=secret

networks:
  # Global Ingress Networks
  traefik-public:
    external: true
  traefik-private:
    external: true

  # Local Backend Network (Micro-Segmentation)
  default-internal:
    internal: true # Blocks internet access (Optional, good for security)
```
