---
name: new-project
description: Scaffold a new project in ~/projects the standard way (git, private GitHub repo, pinned tools and standard tasks in mise.toml, encrypted secrets, port block, compose for databases, backup hook, project CLAUDE.md). Use whenever asked to start, create, bootstrap or scaffold a new project, app, service or repo.
---

# New project

Ask only for what is missing: name (kebab-case), stack, whether it needs a database, deploy target (none, Vercel, Supabase, other). Defaults: private GitHub repo, no database.

1. `mkdir ~/projects/<name> && cd ~/projects/<name> && git init -b main`. One folder per repo, directly under `~/projects`.
2. `base=$(port-alloc <name>)`. The app listens on `$base`; extra services use `base+1` .. `base+9`.
3. Generate the stack with its official tool, non-interactively (for example `pnpm create next-app@latest . --yes`, `uv init`, `go mod init`, `cargo init`).
4. `mise.toml`:
   - `[tools]`: pin exact versions with `mise use <tool>@<version>` (no `latest`).
   - `[env]`: `PORT = "<base>"` and `_.file = { path = ".env.json", redact = true }`.
   - `[tasks]`: `dev`, `test`, `lint`, `fmt`, `build`, and `check` (format check, lint, typecheck and fast tests; quiet output, under two minutes; a Stop hook runs it before a session finishes). Add `up`, `down`, `logs` when compose is used. Everything else calls these tasks (`mise run test`).
5. The dev server binds `0.0.0.0:$PORT`. Report `http://<machine-name>:<base>` (reachable over Tailscale).
6. Secrets: `secret set NAME` (encrypted `.env.json`, safe to commit). Never commit plain `.env`. List the names in `.env.example`.
7. Database (only if needed): `compose.yaml` with the database on `127.0.0.1:<base+1>`, a named volume, `restart: unless-stopped` and label `devbox.project=<name>`. Add an executable `~/.config/devbox/backup.d/<name>` that dumps the database into `~/projects/<name>/.backup/` (gitignored), for example `docker compose -f ~/projects/<name>/compose.yaml exec -T db pg_dump -U postgres -Fc app > ~/projects/<name>/.backup/db.dump`.
8. `CLAUDE.md` for the project (under 60 lines): purpose, stack, `mise run` tasks, ports, deploy target, anything non-obvious.
9. Short `README.md` and a stack-appropriate `.gitignore` that also ignores `.env`, `.backup/`.
10. Commit the scaffold, then `gh repo create <name> --private --source . --push`.
11. Deploy targets, only when asked: Vercel `vercel link --yes` then a preview deploy; Supabase `supabase init` and `supabase link`.
12. Supabase projects also get a read-only database MCP scoped to that project: `claude mcp add -s project --transport http supabase "https://mcp.supabase.com/mcp?project_ref=<ref>&read_only=true&features=database,docs"`. Tell the user to authenticate it once with `/mcp` in a session.
13. CI: `.github/workflows/ci.yml` running `mise run check` on pull requests (`runs-on: ubuntu-24.04-arm`, `jdx/mise-action`).
