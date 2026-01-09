# 📋 New Service Template

_Copy this content to `apps/your-new-app/compose.yaml`._

**Pre-flight Checklist:**

1. [ ] Create folder: `mkdir -p apps/new-app/data`
2. [ ] Create `.env` file for app-specific secrets.
3. [ ] Determine Zone: Public (`kyleo.me`) or Private (`local.kyleo.me`).

```yaml
services:
  app-name:
    image: name:tag # Always pin the app version
    container_name: app-name
    restart: unless-stopped

    # --- NETWORK SELECTION ---
    networks:
      - traefik-public # Use for Public Apps
      - traefik-private # Use for Private Apps

    # --- DATA PERSISTENCE ---
    volumes:
      - ./data/config:/config
      - ./data/data:/data

    # --- CONFIGURATION ---
    environment:
      - PUID=${PUID}
      - PGID=${PGID}
      - TZ=${TZ}

    # --- RESOURCE LIMITS (Prevent Crashes) ---
    deploy:
      resources:
        limits:
          cpus: "0.50"
          memory: 512M

    # --- TRAEFIK LABELS ---
    labels:
      - "traefik.enable=true"

      # [OPTION A] PUBLIC CONFIG (kyleo.me)
      # - "traefik.docker.network=traefik-public"
      # - "traefik.http.routers.app-name.rule=Host(`app.kyleo.me`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure"
      # - "traefik.http.routers.app-name.middlewares=authentik@docker" # Optional Auth Protection

      # [OPTION B] PRIVATE CONFIG (local.kyleo.me)
      # - "traefik.docker.network=traefik-private"
      # - "traefik.http.routers.app-name.rule=Host(`app.local.kyleo.me`)"
      # - "traefik.http.routers.app-name.entrypoints=websecure-local"

networks:
  traefik-public:
    external: true
  traefik-private:
    external: true
```
