#!/usr/bin/env bash
# User-level toolchains for dev. No sudo needed; rerun any time to update.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"

# mise: version manager for languages and CLI tools, installed in ~/.local/bin
[ -x ~/.local/bin/mise ] || curl -fsSL https://mise.run | sh
MISE=~/.local/bin/mise
$MISE self-update -y >/dev/null 2>&1 || true

add_block() { # file marker content; replaces the block if present
  local f=$1 m=$2 c=$3
  touch "$f"
  sed -i "/^# >>> $m\$/,/^# <<< $m\$/d" "$f"
  printf '# >>> %s\n%s\n# <<< %s\n' "$m" "$c" "$m" >> "$f"
}

add_block ~/.profile devbox-env '# Tool shims for login and non-interactive shells
eval "$($HOME/.local/bin/mise activate bash --shims)"
export DOCKER_HOST="unix:///run/user/$(id -u)/docker.sock"
export EDITOR=nano'

add_block ~/.bashrc devbox-shell '# Full mise activation for interactive shells
eval "$($HOME/.local/bin/mise activate bash)"
export DOCKER_HOST="unix:///run/user/$(id -u)/docker.sock"
HISTSIZE=50000; HISTFILESIZE=100000; shopt -s histappend
alias ll="ls -alF" lg=lazygit lzd=lazydocker
alias rc-attach="tmux -L rc attach -t rc"
# Phone sessions: land in a persistent tmux session (not inside code-server)
if [ -t 0 ] && [ -z "$TMUX" ] && [ "${TERM_PROGRAM:-}" != vscode ] && [ -n "${SSH_TTY:-}${MOSH_SERVER_PID:-}" ]; then
  tmux new-session -A -s main
fi'

export MISE_YES=1
$MISE use -g \
  go@latest node@lts python@latest rust@latest bun@latest pnpm@latest \
  gh@latest vercel@latest supabase@latest sops@latest age@latest gitleaks@latest ruff@latest npm:prettier@latest npm:typescript@latest npm:typescript-language-server@latest npm:pyright@latest go:golang.org/x/tools/gopls@latest fzf@latest fd@latest bat@latest yq@latest lazygit@latest lazydocker@latest
if [ -n "$OCI_COMPARTMENT_ID" ]; then
  uv tool install -q --force --compile-bytecode --python /usr/bin/python3.12 oci-cli
  add_block ~/.profile devbox-oci 'export OCI_CLI_AUTH=instance_principal'
  mkdir -p ~/.oci && (umask 077; printf '[DEFAULT]\ncompartment-id = %s\n' "$OCI_COMPARTMENT_ID" > ~/.oci/oci_cli_rc)
fi
$MISE reshim
echo "tools done"
