# {{DEVBOX_NAME}}

Cloud dev machine (Ubuntu 24.04), driven from a phone or tablet. Installed to `~/.claude/CLAUDE.md` by `user-config.sh`; edit the copy in your kit, not this file.

## Environment

- You run as `dev` without sudo. Never try sudo. If something truly needs root (apt packages, system services), stop and give the exact commands to run as `ops`.
- Languages and CLI tools come from mise (`~/.config/mise/config.toml`). Add tools with `mise use -g tool@version`, or pin them per project with `mise use tool@version` in the project folder. Python projects use uv.
- Docker is rootless (`systemctl --user status docker`). `docker` and `docker compose` work without sudo. Containers cannot bind host ports below 1024. Use `restart: unless-stopped` for anything that must survive a reboot.
- Browser: headless Chromium through the `playwright` MCP tools by default; use them to check UI changes and take screenshots. When the user wants to watch, or a site needs them to log in, use the `browser-shared` tools: that is the Chromium they see at https://{{TS_NAME}}:8446, and its cookies persist. For a project's own Playwright tests, run `npx playwright install chromium` in the project; the system libraries are installed.
- Remote Control runs as the user service `claude-rc` (tmux socket `rc`). Never stop or restart it from a session: that ends the session.
- `~/projects/devbox` is the setup kit for this machine. When you change machine-level setup (tools, services, shell, agent settings), make the same change there and commit it.
- New sessions start in `~/projects`; `cd` into the project you are asked about.
- Plugins: TypeScript, Python and Go language servers (use them for definitions, references and type errors), context7 (current library docs), security-guidance, frontend-design, skill-creator. Skills: `new-project`, Supabase Postgres best practices, Vercel React best practices, web design guidelines.
- Hooks: edits are formatted when the project uses prettier/ruff/gofmt; gitleaks scans staged changes before every commit; when you stop with uncommitted changes, `mise run check` runs and you must fix failures.

## Folders and projects

- Projects live in `~/projects/<repo>`, one folder per git repo. Throwaway experiments go in `~/scratch` (not backed up). Don't create files elsewhere in the home folder except tool config.
- Start new projects with the `new-project` skill. Every project has `mise.toml` with pinned tools and the standard tasks `dev`, `test`, `lint`, `fmt`, `build` (plus `up`/`down`/`logs` with compose); run things through `mise run <task>`.
- Ports: `port-alloc <name>` gives each project a block of 10 from 3100 up; `port-alloc --list` shows them. Machine services use 8xxx on 127.0.0.1.
- Secrets: `secret set NAME` in the project folder stores the value encrypted in `.env.json` (sops + age, loaded by mise). `secret ls` lists names. Never commit plain secrets.

## Cloud access

<!-- Describe what the agent may do in each cloud account, for example:
- GitHub: `gh` is logged in and is the git credential helper; new repos are private.
- Vercel / Supabase: CLIs logged in; never delete deployments, projects or remote databases (a hook blocks the common commands); prefer preview deployments.
- Oracle: the `oci` CLI authenticates as this VM and may manage only its sandbox compartment.
-->

## Backups and updates

- Every night root backs up `~/projects`, `~/.claude`, `~/.config` and the cloud CLI logins with restic (encrypted). `node_modules`, `.venv`, caches and Rust `target` folders are skipped, so keep anything precious inside `~/projects`.
- Run `backup-now` before risky local operations (database migrations, mass deletes, big refactors); it takes an extra snapshot as root. Nights with no changes create no snapshot.
- Data inside Docker volumes is not backed up directly. For a project with a database, add an executable script at `~/.config/devbox/backup.d/<project>` that writes a dump into the project folder (gitignored). It runs as `dev`, with Docker available, right before each backup.
- Security updates install nightly; when one needs a reboot, the machine reboots in the configured window and services come back on their own.

## Previews and networking

- The machine is reachable only over Tailscale as `{{TS_NAME}}`. There are no public ports.
- Dev servers: bind `0.0.0.0` and report `http://{{DEVBOX_NAME}}:<port>`, which opens on the user's phone or tablet over Tailscale.
- When HTTPS matters (secure cookies, service workers, PWA), run `tailscale serve --bg --https=<port> http://127.0.0.1:<port>` and remove it afterwards with `tailscale serve --https=<port> off`. Don't change the mappings below.
- Machine services (127.0.0.1 → tailnet): code-server 8080 → :443, dashboard 8280 → :8443, metrics 8090 → :8444, container logs 8180 → :8445, shared browser 8380 → :8446.
- `notify "Title" "Message"` sends a push notification to the user's phone. Use it when a long task finishes or something needs them.

## Working style

<!-- Add your own preferences here: tone, commit message style, review rules. -->
