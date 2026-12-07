#!/usr/bin/env bash
# Shell, git, editor and agent config for dev. Expects files/ next to it. Safe to rerun.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
here=$kit

install -m 644 "$here/files/tmux.conf" ~/.tmux.conf
install -D -m 755 "$here/files/setup-github" ~/.local/bin/setup-github
ts_name=$(tailscale status --json 2>/dev/null | jq -r '.Self.DNSName // empty' | sed 's/\.$//')
mkdir -p ~/.claude
sed -e "s/{{TS_NAME}}/${ts_name:-$DEVBOX_NAME}/g" -e "s/{{DEVBOX_NAME}}/$DEVBOX_NAME/g" "$here/files/CLAUDE.md" > ~/.claude/CLAUDE.md
mkdir -p ~/.claude/hooks ~/.claude/agents
install -m 755 "$here"/files/hooks/*.sh ~/.claude/hooks/
install -m 644 "$here"/files/agents/*.md ~/.claude/agents/
install -D -m 644 "$here/files/claude-rc.service" ~/.config/systemd/user/claude-rc.service
install -D -m 755 "$here/files/secret" ~/.local/bin/secret
install -D -m 755 "$here/files/port-alloc" ~/.local/bin/port-alloc
mkdir -p ~/.claude/skills ~/scratch ~/.config/devbox/backup.d
cp -r "$here/files/skills/." ~/.claude/skills/
bash "$here/files/vendor-skills.sh"

# Secrets: one age key (classic X25519; mise cannot read post-quantum keys yet), shared by sops and mise
if [ ! -s ~/.config/mise/age.txt ]; then (umask 077; mkdir -p ~/.config/mise; age-keygen -pq=false -o ~/.config/mise/age.txt 2>/dev/null); fi
mkdir -p ~/.config/sops/age && ln -sf ~/.config/mise/age.txt ~/.config/sops/age/keys.txt
mkdir -p ~/projects
printf 'creation_rules:\n  - path_regex: \\.env\\.(json|yaml)$\n    age: %s\n' "$(age-keygen -y ~/.config/mise/age.txt)" > ~/projects/.sops.yaml

name=${GIT_NAME:-$(gh api user -q .name 2>/dev/null || true)}
[ -n "$name" ] && git config --global user.name "$name"
git config --global init.defaultBranch main
git config --global push.autoSetupRemote true
git config --global fetch.prune true

# Agent settings: model, auto mode, bypass mode disabled, hooks (guard, gitleaks, format, check, phone alerts)
s=~/.claude/settings.json; [ -f "$s" ] || echo '{}' > "$s"
jq --arg model "$AGENT_MODEL" --arg review_model "$REVIEW_MODEL" -f "$here/files/agent-settings.jq" "$s" > "$s.tmp" && mv "$s.tmp" "$s"

# Headless browser tools, pinned to the version whose Chromium is installed
claude mcp remove playwright -s user >/dev/null 2>&1 || true
claude mcp add playwright -s user -- npx -y @playwright/mcp@0.0.86 --headless --browser chromium --isolated >/dev/null

# Plugins from the official marketplace: language servers, library docs, security review, design, skill authoring
claude plugin marketplace add anthropics/claude-plugins-official >/dev/null 2>&1 || true
for p in typescript-lsp pyright-lsp gopls-lsp context7 security-guidance frontend-design skill-creator; do
  claude plugin install "$p@claude-plugins-official" >/dev/null 2>&1 || echo "plugin failed: $p"
done

for ext in ms-python.python charliermarsh.ruff golang.go dbaeumer.vscode-eslint esbenp.prettier-vscode \
           redhat.vscode-yaml tamasfe.even-better-toml eamodio.gitlens ms-azuretools.vscode-docker; do
  code-server --install-extension "$ext" >/dev/null 2>&1 || echo "extension failed: $ext"
done
# GitHub: credential helper through the mise shim and the noreply commit email (logs in if needed)
if gh auth status >/dev/null 2>&1; then setup-github; else echo "GitHub: run setup-github to log in"; fi

systemctl --user daemon-reload
echo "config done"
