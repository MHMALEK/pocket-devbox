#!/usr/bin/env bash
# PreToolUse guard for Bash: refuse commands that destroy hosted projects, repos or backups.
# Exit code 2 blocks the call and shows stderr to the agent.
cmd=$(jq -r '.tool_input.command // empty')
patterns=(
  'supabase[[:space:]].*db[[:space:]]+reset([[:space:]].*)?--linked'
  'supabase[[:space:]]+(projects|orgs|branches)[[:space:]]+delete'
  'vercel[[:space:]]+(rm|remove)([[:space:]]|$)'
  'vercel[[:space:]]+(project|projects|domains|dns)[[:space:]]+(rm|remove)([[:space:]]|$)'
  'gh[[:space:]]+repo[[:space:]]+delete'
  'restic[[:space:]](.*[[:space:]])?(forget|prune)([[:space:]]|$)'
)
for p in "${patterns[@]}"; do
  if printf '%s' "$cmd" | grep -Eq -- "$p"; then
    printf '%s blocked: %s\n' "$(date -Is)" "$cmd" >> ~/.claude/hooks/guard.log
    echo "Blocked by the devbox guard: destructive command on a hosted project, repo or backup. Ask the owner to run it." >&2
    exit 2
  fi
done
exit 0
