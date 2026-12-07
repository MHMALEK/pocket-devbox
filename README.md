# cloud-devbox

A personal cloud development machine you drive from a phone or tablet. Everything runs on one Linux VM: a coding agent (Claude Code through Remote Control), your projects, their containers, a browser you can watch, a dashboard, metrics, logs and backups. Your laptop is optional.

The kit is a set of plain bash scripts, systemd units and config files. A fresh Ubuntu 24.04 VM becomes a working machine with one command, and every script is safe to rerun.

## What you get

- **No public ports.** The machine is reachable only over Tailscale. SSH, the editor, the dashboard and app previews are all tailnet-only.
- **An agent user without sudo.** The agent works as `dev`. Root tasks go through a separate `ops` user. Docker is rootless.
- **Toolchains in user space.** mise installs Go, Node (LTS), Python, Rust, Bun, pnpm and CLIs (gh, vercel, supabase, sops, age, lazygit and more). The agent can add tools without root.
- **Phone-first access.**
  - Remote Control as a reboot-safe service, so sessions start from the Claude app.
  - tmux auto-attach and mosh for SSH apps.
  - code-server for tablets.
  - `notify` sends push alerts through ntfy.
- **Two browsers for the agent.** Headless Chromium for checks and screenshots, and a shared Chromium you can watch and take over from a tablet (Selkies stream), driven by the agent over CDP.
- **Visibility.** A dashboard (Glance) with projects, git state, tools, backup status and containers. Metrics with history and alerts (Beszel). Container logs (Dozzle).
- **Backups the agent cannot delete.** Nightly restic to any S3-compatible or SFTP storage, run as root, with retention, weekly verification and phone alerts on failure. Projects can add database dump hooks.
- **Secrets.** `secret set NAME` keeps per-project secrets encrypted with sops + age in the repo, and mise loads them into tasks and shells.
- **Guardrails.** Auto permission mode with bypass disabled, plus a hook that blocks destructive commands against hosted projects, repos and backups. Cloud access is scoped (see [docs/cloud-access.md](docs/cloud-access.md)).
- **Updates.** Security updates install nightly and reboot in a fixed window only when needed. Everything comes back after a reboot.
- **Conventions.** One folder per repo, a `new-project` skill, a port registry, and standard `mise run` tasks.

## How it fits together

```mermaid
flowchart LR
  subgraph Devices
    P[Phone: Claude app, Tailscale, SSH app, ntfy]
    T[Tablet: browser]
  end
  subgraph VM["VM (Ubuntu 24.04), tailnet only"]
    RC[Remote Control service] --> A[Agent sessions as dev]
    A --> PR[~/projects + rootless Docker]
    A --> HB[Headless Chromium]
    A -->|CDP| SB[Shared Chromium]
    CS[code-server]
    D[Glance / Beszel / Dozzle]
    B[restic as root]
  end
  P -->|Claude app| RC
  P -->|SSH / mosh| VM
  T -->|tailscale serve HTTPS| CS & D & SB
  B -->|nightly| S[(Object storage)]
  A --> C[(GitHub, Vercel, Supabase, cloud APIs)]
```

## Quick start

1. **Make your private copy.** Click "Use this template" and create a **private** repository named `devbox`. Clone it, copy `config.env.example` to `config.env`, fill it in, and commit.
2. **Create the VM.** You need Ubuntu 24.04 (arm64 or amd64), 4+ vCPU, 8+ GB RAM (16–24 GB is comfortable) and a 50+ GB disk. Paste `cloud-init.yaml` as user data, with your SSH public keys and `YOUR_GITHUB_USER/devbox` filled in. Allow only UDP 41641 inbound (Tailscale direct connections) plus temporary SSH for the first login. See [docs/providers.md](docs/providers.md).
3. **Bootstrap.** SSH in as `ops` and run `sudo devbox-bootstrap`. It:
   - asks you to approve a GitHub device login and clones your copy;
   - runs `root-setup.sh`, `user-tools.sh`, `user-config.sh` and `services/setup-services.sh`;
   - asks for the Tailscale login;
   - offers backup setup and a restore;
   - walks you through the Claude, Vercel and Supabase logins.
4. **Lock it down.** Remove the temporary SSH rule. From now on, connect over Tailscale.
5. **Check reboot recovery.** `sudo reboot` once and confirm everything comes back.
6. **One-time account steps.** The code-server password is in `~dev/.config/code-server/config.yaml`. Create the Beszel admin account and add the machine (host `127.0.0.1`, port `45876`). Subscribe to the ntfy topic in `/etc/devbox/ntfy.conf`. In the Tailscale admin console, disable key expiry for the machine.

Then follow [docs/phone-workflow.md](docs/phone-workflow.md).

## URLs on your tailnet

| Port | What |
|---|---|
| `https://<name>.<tailnet>.ts.net` | code-server |
| `:8443` | Dashboard (Glance) |
| `:8444` | Metrics and alerts (Beszel) |
| `:8445` | Container logs (Dozzle) |
| `:8446` | Shared browser |
| `http://<name>:<port>` | Your dev servers (bind `0.0.0.0`) |

## Layout

| Path | Run as | Purpose |
|---|---|---|
| `config.env.example` | | Settings; copy to `config.env` |
| `cloud-init.yaml` | first boot | Users, base packages, Tailscale, Docker, code-server, uv, the agent CLI, `devbox-bootstrap` |
| `bootstrap.sh` | `ops` (sudo) | Runs everything in order, skipping what is done |
| `root-setup.sh` | `ops` (sudo) | Build libraries, swap, sysctl, time zone, updates and reboot window, restic, backups, ntfy |
| `user-tools.sh` | `dev` | mise toolchains and CLIs, shell setup |
| `user-config.sh` | `dev` | tmux, git, secrets, agent settings, guard hook, skills, Remote Control service, editor extensions |
| `services/` | `dev` | Dashboard, metrics, logs, shared browser, tailnet URLs |
| `files/` | | Everything the scripts install |
| `bench/bench.py` | anyone | Developer-workload benchmark to compare machines |

## Docs

- [docs/phone-workflow.md](docs/phone-workflow.md): daily use from a phone and tablet
- [docs/security.md](docs/security.md): threat model, what is protected and what is not
- [docs/cloud-access.md](docs/cloud-access.md): giving the agent GitHub, Vercel, Supabase and cloud access safely
- [docs/providers.md](docs/providers.md): choosing a VM, costs, arm64 notes
- [docs/benchmarks.md](docs/benchmarks.md): how to compare the VM with your laptop
- [docs/troubleshooting.md](docs/troubleshooting.md): problems you are likely to hit, and fixes

## License

MIT. The tools it installs keep their own licenses.
