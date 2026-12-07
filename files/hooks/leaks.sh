#!/usr/bin/env bash
# PreToolUse (Bash): scan staged changes for secrets before a git commit. Exit 2 blocks the commit.
in=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$in")
printf '%s' "$cmd" | grep -Eq '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit([[:space:]]|$)' || exit 0
cd "$(jq -r '.cwd // "."' <<<"$in")" 2>/dev/null || exit 0
git rev-parse --git-dir >/dev/null 2>&1 || exit 0
out=$(gitleaks git --pre-commit --staged --redact --no-banner 2>&1) && exit 0
echo "gitleaks found possible secrets in the staged changes; remove them (or use 'secret set') before committing:" >&2
tail -30 <<<"$out" >&2
exit 2
