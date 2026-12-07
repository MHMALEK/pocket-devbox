#!/usr/bin/env bash
# Vendor skills from Supabase and Vercel, pinned to reviewed commits (no scripts, no tool grants).
# Bump a commit only after reading what changed.
set -euo pipefail
dest=~/.claude/skills
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
get() { # repo commit src-dir skill-name
  local repo=$1 sha=$2 src=$3 name=$4
  git -C "$tmp" init -q "$name" && git -C "$tmp/$name" fetch -q --depth 1 "https://github.com/$repo" "$sha" && git -C "$tmp/$name" checkout -q FETCH_HEAD
  rm -rf "${dest:?}/$name"; mkdir -p "$dest"; cp -r "$tmp/$name/$src" "$dest/$name"
  echo "skill $name @ ${sha:0:7}"
}
get supabase/agent-skills c9be0e931b7930f7d02126d04774d904c381e7d7 skills/supabase-postgres-best-practices supabase-postgres-best-practices
get vercel-labs/agent-skills 5a37a6329fbad3666c3207392a6a7c0110e92efb skills/react-best-practices vercel-react-best-practices
get vercel-labs/agent-skills 5a37a6329fbad3666c3207392a6a7c0110e92efb skills/web-design-guidelines web-design-guidelines
