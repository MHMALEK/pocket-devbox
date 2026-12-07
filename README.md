# pocket-devbox

**Your dev machine lives in the cloud, a coding agent works on it, and your phone is the remote control.**

> It's 8 pm. You're on a train with only your phone, and you remember the bug in your side project. You open the Claude app and type two sentences.
>
> On a small cloud machine (free tier, or about €10 a month), the agent reads the code, writes the fix, runs the tests, checks the page in a real browser, and opens a pull request. Your phone buzzes with the preview link. You tap through it, merge, and put the phone away.
>
> Your laptop never left your bag.

pocket-devbox is the setup behind that evening. It turns a fresh Ubuntu VM into a private, always-on development machine that a coding agent can work on safely while you steer from a phone or tablet. It is plain bash, systemd units and config files, one command to install, and safe to run again.

## Why it exists

Laptops are a poor home for coding agents: they sleep, lose Wi-Fi, run out of battery, and hold everything you own. A cloud VM is awake and online, and you can throw it away. The part nobody wants to build is everything else:

- private networking;
- an agent user that can't get root;
- toolchains and browsers;
- dashboards and backups;
- secrets and guardrails;
- a way to rebuild it all after a bad day.

This repo is that part.

**It's for you if:**

- you build personal projects and want to do it from a phone or tablet, with an agent doing the typing;
- you want your laptop to be optional: on trips, during an iPad-only week, or on a shared family computer;
- you'd rather own a setup you can read in an evening than rent a black box.

**It's not for:** company environments with compliance requirements (see [security](docs/security.md)), GPU workloads, or teams sharing one machine.

## At a glance

```mermaid
flowchart TB
  subgraph you["You, anywhere"]
    phone["Phone<br/>Claude app · SSH app · push alerts"]
    tablet["Tablet or any browser<br/>editor · dashboard · previews"]
  end

  subgraph tailnet["Private Tailscale network: no public ports"]
    subgraph vm["One cloud VM (Ubuntu 24.04, arm64 or x86)"]
      direction TB
      agent["Coding agent<br/>Claude Code via Remote Control<br/>runs as 'dev', no sudo"]
      work["~/projects<br/>git · mise toolchains · rootless Docker"]
      browsers["Browsers<br/>headless for checks · shared one you can watch"]
      see["Visibility<br/>dashboard · metrics · container logs"]
      guard["Guardrails<br/>auto mode · guard hooks · encrypted secrets"]
      backup["Nightly encrypted backups<br/>run as root, agent can't delete"]
    end
  end

  services["GitHub · Vercel · Supabase · your cloud account"]
  storage[("Object storage<br/>R2 · B2 · S3 · SFTP")]

  phone -->|prompts and approvals| agent
  tablet -->|HTTPS inside the tailnet| see
  tablet -.->|live view| browsers
  agent --> work
  agent --> browsers
  guard -.->|checks every command| agent
  agent -->|PRs, previews, deploys| services
  backup -->|every night| storage
  see -.->|alerts| phone
```

## A day with it

```mermaid
sequenceDiagram
  actor You as You (phone)
  participant Agent as Agent on the VM
  participant VM as VM (code, tests, browser)
  participant GH as GitHub + preview
  You->>Agent: Fix the signup bug from issue 12
  Agent->>VM: read code, plan, edit
  VM-->>Agent: format on save, tests, type checks
  Agent->>VM: open the page in Chromium, screenshot
  Agent->>GH: push a branch, open a pull request
  GH-->>You: preview link, CI green
  Note over You: push notification
  You->>GH: review on the phone, merge
  Note over VM: nightly backup, updates if needed
```

## What's inside

| Area | What you get |
|---|---|
| **Access** | Tailscale-only machine; HTTPS URLs for the editor and tools on your tailnet; SSH with tmux auto-attach and mosh for flaky mobile networks |
| **Agent** | Claude Code with Remote Control as a reboot-safe service; auto mode; Opus for planning and Sonnet for the work; language-server plugins for TypeScript, Python and Go; current library docs (context7); security review; a `new-project` skill plus Supabase and Vercel best-practice skills; a notes file that explains the machine to the agent |
| **Build** | mise toolchains (Go, Node LTS, Python, Rust, Bun, pnpm) and CLIs (gh, vercel, supabase, sops, age, gitleaks, lazygit…); rootless Docker; per-project port blocks; standard `mise run dev/test/check` tasks |
| **Browsers** | Headless Chromium for the agent's checks and screenshots; a shared Chromium you can watch and take over from a tablet, driven by the agent over CDP |
| **Visibility** | One dashboard (projects, git state, tools, backups, containers, CPU, RAM, disk), metrics with history and alerts, live container logs, push notifications to your phone |
| **Quality gates** | Formatting on every edit, gitleaks before every commit, and `mise run check` before the agent may finish; the Explore subagent on Haiku to save usage |
| **Safety** | An agent user without sudo; a guard hook against destructive cloud and repo commands; encrypted per-project secrets; scoped cloud access recipes |
| **Recovery** | Nightly restic backups the agent can't delete; no snapshot on nights without changes; `backup-now` before risky work; weekly pruning and verification; a size alert before the storage free tier runs out; database dump hooks; security updates with a reboot window; a one-command rebuild |

## Quick start

1. **Make your private copy.** Click "Use this template" and create a **private** repo, for example `devbox`. Copy `config.env.example` to `config.env`, fill it in, and commit.
2. **Create the VM.** Use Ubuntu 24.04, 4+ vCPU, 8+ GB RAM (16–24 GB is comfortable) and a 50+ GB disk. Paste `cloud-init.yaml` as user data, with your SSH public keys and repo name filled in. Allow only UDP 41641 inbound, plus temporary SSH for the first login. Provider notes are in [docs/providers.md](docs/providers.md).
3. **Bootstrap.** SSH in as `ops` and run `sudo devbox-bootstrap`. It:
   - logs in to GitHub, clones your copy and installs everything;
   - asks for the Tailscale login;
   - offers backup setup and a restore;
   - walks you through the Claude, Vercel and Supabase logins.
4. **Lock it down.** Remove the temporary SSH rule. From now on, everything goes over Tailscale.
5. **Check reboot recovery.** `sudo reboot` once and confirm everything comes back.
6. **One-time account steps.** Create the metrics admin account, subscribe to the ntfy topic on your phone, and disable key expiry for the machine in Tailscale. The code-server password is in `~dev/.config/code-server/config.yaml`.

Then read [docs/phone-workflow.md](docs/phone-workflow.md).

## URLs on your tailnet

| Address | What |
|---|---|
| `https://<name>.<tailnet>.ts.net` | Editor (code-server) |
| `:8443` | Dashboard (Glance) |
| `:8444` | Metrics and alerts (Beszel) |
| `:8445` | Container logs (Dozzle) |
| `:8446` | Shared browser |
| `http://<name>:<port>` | Your dev servers (bind `0.0.0.0`) |

## Safety in one table

| Risk | What the kit does | What it does not do |
|---|---|---|
| The machine is exposed to the internet | No public ports; everything runs over Tailscale | Protect you from devices already on your tailnet |
| The agent runs something destructive | No sudo, rootless Docker, a guard hook, auto mode with bypass disabled | Make string-matching hooks a hard boundary |
| A secret is leaked or committed | Encrypted per-project secrets; gitleaks blocks commits with secrets | Hide credentials from the agent itself |
| Cloud bills or damage | Recipes for scoped tokens, a sandbox compartment with quotas, budget alerts | Limit services you give full access to |
| The VM dies | Nightly encrypted backups (root-only), weekly checks, a one-command rebuild | Back up anything outside the listed folders |

Details are in [docs/security.md](docs/security.md).

## What it costs

| Item | Typical cost |
|---|---|
| VM | €0 on Oracle's free Arm allowance, or about €8–10/month at Hetzner |
| Tailscale, GitHub, ntfy | Free personal tiers |
| Backups | Free up to about 10 GB on Cloudflare R2 or Backblaze B2 |
| Coding agent | Your Claude plan. On consumer plans, usage limits usually run out before the VM does. |

## FAQ

**Why not GitHub Codespaces or a hosted dev environment?**
Those environments are per repo, go to sleep and bill by the hour. Here one machine stays on with your services, databases, browser and agent, and you own all of it.

**Do I need a GPU?**
No. The model runs at the provider. The VM builds, tests and serves.

**Is it safe to give an agent my cloud logins?**
Only partly. That's why the kit scopes access where providers allow it, blocks the worst commands, and keeps backups out of the agent's reach. Read [docs/security.md](docs/security.md) and [docs/cloud-access.md](docs/cloud-access.md) before you connect accounts.

**What if the VM disappears?**
Create a new one with the same `cloud-init.yaml`, run `sudo devbox-bootstrap`, and restore last night's backup. A rebuild drill on a fresh VM takes about 25 minutes of machine time. Run one yourself early: it's the only way to know your saved backup password actually works.

**How fast is it compared with my laptop?**
In one comparison, a 4-core Arm VM was 1.4–2.6× slower than a recent MacBook on builds, much slower on large disk writes, and faster on small-file churn. Most agent time goes to waiting for the model anyway. Measure your own with [docs/benchmarks.md](docs/benchmarks.md).

**Can I use another coding agent?**
The machine works with any CLI agent. The phone flow, hooks, skills and notes file are written for Claude Code.

## Repo layout

| Path | Run as | Purpose |
|---|---|---|
| `config.env.example` | | Settings; copy to `config.env` |
| `cloud-init.yaml` | first boot | Users, base packages, Tailscale, Docker, code-server, the `devbox-bootstrap` entry point |
| `bootstrap.sh` | `ops` (sudo) | Runs everything in order, skipping what is done |
| `root-setup.sh` | `ops` (sudo) | System packages, swap, time zone, updates, backups, alerts |
| `user-tools.sh` | `dev` | Toolchains and CLIs through mise, shell setup |
| `user-config.sh` | `dev` | Git, secrets, agent settings and hooks, skills, Remote Control service, editor |
| `services/` | `dev` | Dashboard, metrics, logs, shared browser, tailnet URLs |
| `files/` | | Everything the scripts install |
| `bench/bench.py` | anyone | Compare this machine with your laptop |

## Docs

- [Phone and tablet workflow](docs/phone-workflow.md)
- [Security model](docs/security.md)
- [Cloud access for the agent](docs/cloud-access.md)
- [Choosing a VM](docs/providers.md)
- [Benchmarks](docs/benchmarks.md)
- [Troubleshooting](docs/troubleshooting.md)

## License

MIT. The tools it installs keep their own licenses.
