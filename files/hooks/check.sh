#!/usr/bin/env bash
# Stop: when the project has a `check` mise task and there are uncommitted changes, run it once.
# A failure is shown to the agent so it fixes it before finishing.
in=$(cat)
[ "$(jq -r '.stop_hook_active // false' <<<"$in")" = true ] && exit 0
cd "$(jq -r '.cwd // empty' <<<"$in")" 2>/dev/null || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
[ -n "$(git status --porcelain 2>/dev/null)" ] || exit 0
mise tasks ls 2>/dev/null | awk '{print $1}' | grep -qx check || exit 0
out=$(timeout 180 mise run check 2>&1) && exit 0
echo "mise run check failed. Fix it before finishing:" >&2
tail -40 <<<"$out" >&2
exit 2
