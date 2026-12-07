#!/usr/bin/env bash
set -euo pipefail

ENV_FILE=".env"

# Create .env from the example template
cp .env.example "$ENV_FILE"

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
  sed -i "s|^$key=.*|$key=$(openssl rand -hex 32)|" "$ENV_FILE"
done

# Generate base64 upload relay secret
sed -i "s|^FLUXER_MEDIA_PROXY_UPLOAD_RELAY_SECRET_BASE64=.*|FLUXER_MEDIA_PROXY_UPLOAD_RELAY_SECRET_BASE64=$(openssl rand -base64 32)|" "$ENV_FILE"

# Generate VAPID key pair using a temporary Node.js container
KEYS_JSON="$(docker run --rm node:24-alpine npx --yes web-push generate-vapid-keys --json)"

# Extract the keys with jq
PUBLIC_KEY="$(jq -r '.publicKey' <<< "$KEYS_JSON")"
PRIVATE_KEY="$(jq -r '.privateKey' <<< "$KEYS_JSON")"

if [[ -z "$PUBLIC_KEY" || "$PUBLIC_KEY" == "null" || -z "$PRIVATE_KEY" || "$PRIVATE_KEY" == "null" ]]; then
  echo "Failed to parse VAPID keys from output:" >&2
  echo "$KEYS_JSON" >&2
  exit 1
fi

# Write the VAPID keys to .env
sed -i "s|^FLUXER_VAPID_PUBLIC_KEY=.*|FLUXER_VAPID_PUBLIC_KEY=${PUBLIC_KEY}|" "$ENV_FILE"
sed -i "s|^FLUXER_VAPID_PRIVATE_KEY=.*|FLUXER_VAPID_PRIVATE_KEY=${PRIVATE_KEY}|" "$ENV_FILE"

echo "Secrets and VAPID keys generated and saved to $ENV_FILE"

chmod 600 .env
