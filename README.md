# Fluxer .env Setup Script

Generates a `.env` file from `.env.example` for a Fluxer deployment.

## What it does

1. Prompts for domain, Caddy site address, and VAPID contact email.
2. Copies `.env.example` to `.env` (overwrites any existing `.env`).
3. Writes the prompted values to `.env`.
4. Generates random secrets with `openssl` and writes them to `.env`.
5. Generates a VAPID key pair using a temporary Node.js Docker container and writes it to `.env`.

## Requirements

- bash
- docker
- openssl
- jq
- sed (GNU sed; on macOS change `sed -i` to `sed -i ''` in the script)

## Usage

Run from the directory containing `.env.example`:

```
chmod +x setup.sh
./setup.sh
```

## Start Fluxer

The script does not start any services. After it finishes, run these manually:

```
docker compose pull
```

```
docker compose up
```

## Prompts

| Prompt | Variable | Default |
|---|---|---|
| Domain | `FLUXER_DOMAIN` | `fluxer.example.com` |
| Caddy site address | `FLUXER_CADDY_SITE_ADDRESS` | Value of domain |
| VAPID contact email | `FLUXER_VAPID_EMAIL` | `admin@example.com` |

Press Enter to accept the default.

## Generated values

Random hex (`openssl rand -hex 32`):

- `POSTGRES_PASSWORD`
- `MEILI_MASTER_KEY`
- `FLUXER_S3_SECRET_KEY`
- `FLUXER_SUDO_MODE_SECRET`
- `FLUXER_CONNECTION_INITIATION_SECRET`
- `FLUXER_GATEWAY_RPC_AUTH_TOKEN`
- `FLUXER_MEDIA_PROXY_SECRET_KEY`
- `FLUXER_ADMIN_SECRET_KEY_BASE`
- `FLUXER_ADMIN_OAUTH_CLIENT_SECRET`
- `LIVEKIT_API_SECRET`
- `FLUXER_SETUP_TOKEN`
- `FLUXER_PROFILE_PSEUDONYM_SECRET`
- `FLUXER_ERLANG_COOKIE`

Random base64 (`openssl rand -base64 32`):

- `FLUXER_MEDIA_PROXY_UPLOAD_RELAY_SECRET_BASE64`

VAPID keys (`web-push generate-vapid-keys`):

- `FLUXER_VAPID_PUBLIC_KEY`
- `FLUXER_VAPID_PRIVATE_KEY`

## Notes

- Existing `.env` is overwritten. Back it up first if needed.
- `sed` only replaces existing lines, so every variable above must exist in `.env.example`.
- The script exits on any error (`set -euo pipefail`).
- Do not commit `.env` to version control.
