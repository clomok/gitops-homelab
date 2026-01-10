# Application Directory

To add a new application:

1.  Create a folder: `mkdir -p my-app/data`
2.  Create `my-app/compose.yaml`.
3.  Copy contents from `[template.md](//template.md)`
4.  Use `traefik-public` network for external access.
5.  Use `traefik-private` network for internal access.
6.  Run `make up-apps`.
