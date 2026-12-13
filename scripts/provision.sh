#!/usr/bin/env bash
# Post-install provisioning for the Ubuntu docker host. Run as root (sudo) on the VM.
#   VM_USER=… VM_PASSWORD=… BASE_DOMAIN=lab.example sudo -E ./scripts/provision.sh
# Idempotent: safe to re-run.
set -euo pipefail

: "${VM_USER:?VM_USER not set}"
: "${VM_PASSWORD:?VM_PASSWORD not set}"
BASE_DOMAIN="${BASE_DOMAIN:-lab.smcreative.ch}"
STACK_DIR="${STACK_DIR:-/opt/homelab}"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

export DEBIAN_FRONTEND=noninteractive

# --- Language: English ------------------------------------------------------
apt-get update -qq
apt-get install -y -qq ca-certificates curl locales openssl
locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8

# --- Keyboard: Swiss German (xkb "ch" = German; console keymap "sg") ---------
cat > /etc/default/keyboard <<'KB'
XKBMODEL="pc105"
XKBLAYOUT="ch"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
KB
# Ubuntu's console uses console-setup (/etc/default/keyboard), not vconsole.conf.
dpkg-reconfigure -f noninteractive keyboard-configuration
setupcon --force --save 2>/dev/null || true   # apply to the current console without a reboot
localectl set-x11-keymap ch pc105 2>/dev/null || true

# --- User -------------------------------------------------------------------
id "$VM_USER" &>/dev/null || useradd -m -s /bin/bash "$VM_USER"
printf '%s:%s\n' "$VM_USER" "$VM_PASSWORD" | chpasswd
usermod -aG sudo "$VM_USER"

# --- Docker (official apt repo) ---------------------------------------------
if ! command -v docker &>/dev/null; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi
systemctl enable --now docker
usermod -aG docker "$VM_USER"
apt-get install -y -qq qemu-guest-agent && systemctl enable --now qemu-guest-agent || true

# --- Stacks -----------------------------------------------------------------
mkdir -p "$STACK_DIR"
cp -r "$SRC_DIR/docker/." "$STACK_DIR/"

# Generate secrets once; never overwrite an existing .env.
ENV_FILE="$STACK_DIR/.env"
if [[ ! -f "$ENV_FILE" ]]; then
  umask 077
  cat > "$ENV_FILE" <<ENV
BASE_DOMAIN=${BASE_DOMAIN}
AUTHENTIK_SECRET_KEY=$(openssl rand -base64 60 | tr -d '\n')
AUTHENTIK_PG_PASS=$(openssl rand -base64 36 | tr -d '\n/+=')
GRAFANA_ADMIN_PASSWORD=$(openssl rand -base64 18 | tr -d '\n/+=')
GITEA_DB_PASSWORD=${GITEA_DB_PASSWORD:-$(openssl rand -base64 36 | tr -d '\n/+=')}
ENV
fi
# Existing .env from an earlier run: add the Gitea DB password once.
grep -q '^GITEA_DB_PASSWORD=' "$ENV_FILE" || \
  echo "GITEA_DB_PASSWORD=${GITEA_DB_PASSWORD:-$(openssl rand -base64 36 | tr -d '\n/+=')}" >> "$ENV_FILE"
# Runner token (org secret): add once, or refresh if the secret changed.
: "${RUNNER_TOKEN_GITEA:?RUNNER_TOKEN_GITEA not set}"
sed -i '/^RUNNER_TOKEN_GITEA=/d' "$ENV_FILE"
echo "RUNNER_TOKEN_GITEA=${RUNNER_TOKEN_GITEA}" >> "$ENV_FILE"

docker network inspect proxy &>/dev/null || docker network create proxy

# traefik first so the proxy network has a router when the others start
for s in traefik authentik gitea monitoring; do
  docker compose --env-file "$ENV_FILE" -f "$STACK_DIR/$s/compose.yaml" up -d
done

echo "Done. Add DNS (or /etc/hosts) for git.${BASE_DOMAIN} grafana.${BASE_DOMAIN} auth.${BASE_DOMAIN} -> this VM."
echo "Generated secrets: $ENV_FILE"
