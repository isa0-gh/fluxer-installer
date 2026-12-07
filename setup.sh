#!/usr/bin/env bash
set -euo pipefail

ENV_FILE=".env"

# Escape a value for safe use in the replacement part of sed (delimiter: |)
sed_escape() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

# Set KEY=VALUE in .env
set_env() {
  local key="$1" value
  value="$(sed_escape "$2")"
  sed -i "s|^${key}=.*|${key}=${value}|" "$ENV_FILE"
}

# Prompt with a default; empty input keeps the default
ask() {
  local prompt="$1" default="$2" reply
  read -r -p "$prompt [$default]: " reply
  printf '%s' "${reply:-$default}"
}

# Interactive configuration
FLUXER_DOMAIN="$(ask 'Domain' 'fluxer.example.com')"
FLUXER_CADDY_SITE_ADDRESS="$(ask 'Caddy site address' "$FLUXER_DOMAIN")"
FLUXER_VAPID_EMAIL="$(ask 'VAPID contact email' 'admin@example.com')"

# Create .env from the example template
cp .env.example "$ENV_FILE"

# Write interactive values
set_env FLUXER_DOMAIN "$FLUXER_DOMAIN"
set_env FLUXER_CADDY_SITE_ADDRESS "$FLUXER_CADDY_SITE_ADDRESS"
set_env FLUXER_VAPID_EMAIL "$FLUXER_VAPID_EMAIL"

# Generate random hex secrets
for key in \
  POSTGRES_PASSWORD \
  MEILI_MASTER_KEY \
  FLUXER_S3_SECRET_KEY \
  FLUXER_SUDO_MODE_SECRET \
  FLUXER_CONNECTION_INITIATION_SECRET \
  FLUXER_GATEWAY_RPC_AUTH_TOKEN \
  FLUXER_MEDIA_PROXY_SECRET_KEY \
  FLUXER_ADMIN_SECRET_KEY_BASE \
  FLUXER_ADMIN_OAUTH_CLIENT_SECRET \
  LIVEKIT_API_SECRET \
  FLUXER_SETUP_TOKEN \
  FLUXER_PROFILE_PSEUDONYM_SECRET \
  FLUXER_ERLANG_COOKIE; do
  set_env "$key" "$(openssl rand -hex 32)"
done

# Generate base64 upload relay secret
set_env FLUXER_MEDIA_PROXY_UPLOAD_RELAY_SECRET_BASE64 "$(openssl rand -base64 32)"

# Generate VAPID key pair using a temporary Node.js container
KEYS_JSON="$(docker run --rm node:24-alpine npx --yes web-push generate-vapid-keys --json)"

PUBLIC_KEY="$(jq -r '.publicKey' <<< "$KEYS_JSON")"
PRIVATE_KEY="$(jq -r '.privateKey' <<< "$KEYS_JSON")"

if [[ -z "$PUBLIC_KEY" || "$PUBLIC_KEY" == "null" || -z "$PRIVATE_KEY" || "$PRIVATE_KEY" == "null" ]]; then
  echo "Failed to parse VAPID keys from output:" >&2
  echo "$KEYS_JSON" >&2
  exit 1
fi

set_env FLUXER_VAPID_PUBLIC_KEY "$PUBLIC_KEY"
set_env FLUXER_VAPID_PRIVATE_KEY "$PRIVATE_KEY"

echo "Configuration, secrets, and VAPID keys saved to $ENV_FILE"
chmod 600 .env
