#!/usr/bin/env bash
# PostToolUse (Edit|Write): format the edited file, only in projects that already use that formatter.
f=$(jq -r '.tool_input.file_path // empty'); [ -f "$f" ] || exit 0
root=$(git -C "$(dirname "$f")" rev-parse --show-toplevel 2>/dev/null) || exit 0
case "$f" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.css|*.scss|*.json)
    if ls "$root"/.prettierrc* "$root"/prettier.config.* >/dev/null 2>&1 || grep -q '"prettier"' "$root/package.json" 2>/dev/null; then
      p="$root/node_modules/.bin/prettier"; [ -x "$p" ] || p=prettier
      "$p" --write --log-level silent "$f"
    fi ;;
  *.py)
    if [ -f "$root/ruff.toml" ] || [ -f "$root/.ruff.toml" ] || grep -q 'ruff' "$root/pyproject.toml" 2>/dev/null; then ruff format -q "$f"; fi ;;
  *.go) gofmt -w "$f" ;;
esac >/dev/null 2>&1
exit 0
