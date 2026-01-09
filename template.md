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
  app-name:
    image: image-name:tag
    container_name: app-name
    restart: unless-stopped

    # --- NETWORK SELECTION ---
    # Choose ONE based on your access needs.
    networks:
      - traefik-public # Option A: Accessible via kyleo.me (Internet)
      - traefik-private # Option B: Accessible via local.kyleo.me (LAN/Tailscale)

    # --- DATA PERSISTENCE ---
    # We use bind mounts to keep data inside the app folder.
    volumes:
      - ./data/config:/config
      - ./data/data:/data

    # --- CONFIGURATION ---
    # Define sensitive vars in the .env file
    environment:
      - PUID=${PUID}
      - PGID=${PGID}
      - TZ=${TZ}

    # --- RESOURCE LIMITS ---
    # Essential for preventing server crashes during mass-restarts
    deploy:
      resources:
        limits:
          cpus: "0.50"
          memory: 512M

    # --- TRAEFIK LABELS ---
    labels:
      - "traefik.enable=true"

      # [OPTION A] PUBLIC CONFIG (kyleo.me)
      # ---------------------------------------------------------
      # - "traefik.docker.network=traefik-public"
      # - "traefik.http.routers.app-name.rule=Host(`app.kyleo.me`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure"
      # - "traefik.http.routers.app-name.tls.certresolver=myresolver"
      # - "traefik.http.routers.app-name.middlewares=authentik@docker" # Optional Auth

      # [OPTION B] PRIVATE CONFIG (local.kyleo.me)
      # ---------------------------------------------------------
      # - "traefik.docker.network=traefik-private"
      # - "traefik.http.routers.app-name.rule=Host(`app.local.kyleo.me`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure-local"

networks:
  traefik-public:
    external: true
  traefik-private:
    external: true
```
