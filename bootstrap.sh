#!/usr/bin/env bash
# One command from a fresh box (after cloud-init.yaml) to a working devbox.
# Run as ops in a terminal:  sudo bash bootstrap.sh   (or: sudo devbox-bootstrap)
# Safe to rerun: every step skips what is already done. Logins ask you to approve on the phone.
# DEVBOX_YES=1 skips the optional questions (restore, logins).
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
[ "$(id -u)" = 0 ] || { echo "Run it with sudo."; exit 1; }
# apt must never wait for input (needrestart would otherwise suspend the run in a terminal)
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a

DEV=dev
DEV_UID=$(id -u "$DEV")
REPO=${DEVBOX_REPO:-$KIT_REPO}
KIT=/home/$DEV/projects/devbox
ask() { [ "${DEVBOX_YES:-0}" = 1 ] && return 1; read -rp "$1 [y/N] " a; [ "${a,,}" = y ]; }
as_dev() { # run in dev's login shell, from dev's home, with the user systemd session available
  sudo -u "$DEV" XDG_RUNTIME_DIR=/run/user/$DEV_UID DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$DEV_UID/bus \
    bash -lc "cd ~ && $1"
}
step() { printf '\n== %s\n' "$*"; }

loginctl enable-linger "$DEV"
systemctl start "user@$DEV_UID.service"

step "GitHub login and the kit"
if ! as_dev "gh auth status" >/dev/null 2>&1; then
  echo "Approve the GitHub login on your phone (code below)."
  as_dev "gh auth login -h github.com -p https -w -s workflow"
fi
as_dev "gh auth setup-git"
if [ ! -d "$KIT/.git" ]; then
  as_dev "mkdir -p ~/projects && gh repo clone '$REPO' ~/projects/devbox"
else
  as_dev "git -C ~/projects/devbox pull --ff-only" || true
fi

step "System setup"
bash "$KIT/root-setup.sh"

step "Tailscale"
if ! tailscale status >/dev/null 2>&1; then
  echo "Open the login link on your phone."
  tailscale up --operator="$DEV" --hostname="$DEVBOX_NAME"
fi
tailscale set --operator="$DEV" --auto-update

step "Languages and tools (mise)"
as_dev "bash ~/projects/devbox/user-tools.sh"

step "Rootless Docker"
if ! as_dev "systemctl --user is-active --quiet docker"; then
  as_dev "dockerd-rootless-setuptool.sh install && systemctl --user enable --now docker"
fi

step "Agent, shell and editor config"
as_dev "bash ~/projects/devbox/user-config.sh"

step "Headless Chromium for the agent's browser tools"
as_dev "npx -y @playwright/mcp@0.0.86 --version >/dev/null"
core=$(as_dev "grep -l '\"version\": \"0.0.86\"' ~/.npm/_npx/*/node_modules/@playwright/mcp/package.json | head -1 | sed 's|@playwright/mcp/package.json|playwright-core/cli.js|'")
as_dev "node '$core' install chromium"
node_bin=$(as_dev "dirname \$(mise which node)")
PATH="$node_bin:$PATH" node "$core" install-deps chromium

step "Machine services"
as_dev "bash ~/projects/devbox/services/setup-services.sh"

step "Backups"
if [ ! -s /etc/devbox/restic-password ]; then
  if ask "Set up backups now (needs the storage key and, after a rebuild, the saved repository password)?"; then
    devbox-backup-setup --no-first-run || true
  fi
fi
if [ -s /etc/devbox/restic-password ] && ask "Restore the latest backup over this machine's home folder?"; then
  set -a; . /etc/devbox/backup.conf; . /etc/devbox/backup.env; set +a
  RESTIC_PASSWORD_FILE=/etc/devbox/restic-password restic restore latest --host "${BACKUP_HOST:-devbox}" --target /
  chown -R "$DEV:$DEV" "/home/$DEV"
fi

step "Logins (each is skipped when already done)"
as_dev "claude auth status" >/dev/null 2>&1 || { ask "Log in to Claude now?" && as_dev "claude"; } || true
as_dev "vercel whoami" >/dev/null 2>&1 || { ask "Log in to Vercel now?" && as_dev "vercel login"; } || true
as_dev "supabase orgs list" >/dev/null 2>&1 || { ask "Log in to Supabase now?" && as_dev "supabase login --no-browser"; } || true

step "Remote Control"
as_dev "systemctl --user daemon-reload && systemctl --user enable claude-rc && systemctl --user restart claude-rc"

step "Done"
tailscale serve status | head -20
echo "Reboot once to check everything comes back: sudo reboot"
