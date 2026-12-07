#!/usr/bin/env bash
# Dashboard, metrics, logs and the shared browser, all on 127.0.0.1 and published on the tailnet.
# Run as dev. Safe to rerun; also updates Glance and Beszel to their latest releases.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/../lib.sh"
opt=~/.local/opt
mkdir -p "$opt/glance" "$opt/beszel" ~/.config/devbox ~/.config/glance ~/.local/share/beszel ~/.config/systemd/user ~/.local/bin

TS_NAME=$(tailscale status --json | jq -r '.Self.DNSName' | sed 's/\.$//')
printf 'TS_NAME=%s\nDEVBOX_NAME=%s\n' "$TS_NAME" "$DEVBOX_NAME" > ~/.config/devbox/env
printf 'APP_URL=https://%s:8444\n' "$TS_NAME" > ~/.config/devbox/beszel-hub.env

fetch() { # repo dir pattern...
  local repo=$1 dir=$2; shift 2
  local tag; tag=$(gh api "repos/$repo/releases/latest" -q .tag_name)
  [ "$(cat "$dir/.version" 2>/dev/null)" = "$tag" ] && return 0
  local tmp; tmp=$(mktemp -d)
  for p in "$@"; do gh release download "$tag" -R "$repo" -p "$p" -D "$tmp"; done
  for t in "$tmp"/*.tar.gz; do tar -xzf "$t" -C "$dir"; done
  rm -r "$tmp"; echo "$tag" > "$dir/.version"; echo "$repo $tag"
}
fetch glanceapp/glance "$opt/glance" "glance-linux-$arch.tar.gz"
fetch henrygd/beszel "$opt/beszel" "beszel_linux_$arch.tar.gz" "beszel-agent_linux_$arch.tar.gz"

install -m 644 "$here/glance/glance.yml" ~/.config/glance/glance.tmpl.yml
install -m 755 "$here/glance/devbox-status" ~/.local/bin/devbox-status
install -m 644 "$here"/units/* ~/.config/systemd/user/
systemctl --user daemon-reload

# Metrics: the hub creates its SSH key on first start; the agent trusts that key
systemctl --user enable --now beszel-hub
for _ in $(seq 1 30); do [ -s ~/.local/share/beszel/id_ed25519 ] && break; sleep 1; done
printf 'KEY=%s\n' "$(ssh-keygen -y -f ~/.local/share/beszel/id_ed25519)" > ~/.config/devbox/beszel-agent.env
systemctl --user enable beszel-agent && systemctl --user restart beszel-agent

# Dashboard
devbox-status || true
systemctl --user enable --now devbox-status.timer
systemctl --user enable glance && systemctl --user restart glance

# Containers: logs viewer and the shared browser
DEVBOX_NAME=$DEVBOX_NAME TZ=$(timedatectl show -p Timezone --value) docker compose -f "$here/compose.yaml" -p devbox up -d --remove-orphans

# Agent browser tools: headless by default, plus the shared browser over CDP
claude mcp remove browser-shared -s user >/dev/null 2>&1 || true
claude mcp add browser-shared -s user -- npx -y @playwright/mcp@0.0.86 --cdp-endpoint http://127.0.0.1:9223 >/dev/null

# Tailnet URLs
tailscale serve --bg 8080 >/dev/null
tailscale serve --bg --https=8443 http://127.0.0.1:8280 >/dev/null
tailscale serve --bg --https=8444 http://127.0.0.1:8090 >/dev/null
tailscale serve --bg --https=8445 http://127.0.0.1:8180 >/dev/null
tailscale serve --bg --https=8446 http://127.0.0.1:8380 >/dev/null
echo "services ready on https://$TS_NAME (443 code, 8443 dashboard, 8444 metrics, 8445 logs, 8446 browser)"
