# Security model

An agent that runs unattended with your logins is the main risk. Assume that anything the `dev` user can read, the agent can read, and that a malicious web page or file could try to steer it (prompt injection). The controls below limit the damage. Each section says what stays exposed.

## Network

- **No public ports.** The provider firewall allows only Tailscale's UDP port (41641) and ICMP. On Oracle images, the stock iptables rules also reject everything else; Tailscale's own chain accepts tailnet traffic.
- **Machine services bind to 127.0.0.1** and are published with `tailscale serve`, which serves HTTPS to tailnet devices only. Dev servers bind `0.0.0.0` so tailnet devices can open them; the provider firewall (and Oracle's iptables) keep them off the public internet. The dashboard, logs and shared browser have no login of their own, so anyone on your tailnet can use them. Keep the tailnet to your own devices, or tag the machine and restrict it with ACLs.
- **SSH uses keys only.** Password login and root login are off.

## Users

- **`ops`** has passwordless sudo and is for humans only. **`dev`** has no sudo and runs the agent, projects and user services (linger is on, so they start at boot).
- **Docker is rootless.** Container root maps to `dev`, so an escape gets `dev`'s rights, including the agent's credentials, but not root on the host.
- **Backups run as root.** Their storage key and repository password are root-only files in `/etc/devbox`, so the agent cannot read them or delete snapshots. Dump hooks are owned by `dev` and run as `dev`, never as root.

## Agent settings

- **Auto permission mode.** Risky actions still ask you. `disableBypassPermissionsMode` stops anyone switching to bypass mode.
- **Guard hook.** A `PreToolUse` hook (`files/hooks/guard-bash.sh`) blocks:
  - deleting Vercel deployments or projects;
  - resetting or deleting remote Supabase databases or projects;
  - `gh repo delete`;
  - restic `forget` and `prune`.

  It matches command text, so treat it as a seatbelt, not a boundary.
- **Credentials.** The agent can read every credential that `dev` holds: CLI tokens, `.env` files and the age key. If you don't want that, add `permissions.deny` rules for those paths. Like the hook, those rules are not a hard boundary.

## Cloud credentials (the real limits)

The controls that hold even if the agent misbehaves live on the provider side. See [cloud-access.md](cloud-access.md).

- **GitHub:** device-flow login with an expiring token; no `delete_repo` scope.
- **Oracle:** instance-principal auth (no key on disk) limited to one compartment, with quotas and a budget alert.
- **Vercel / Supabase:** use scoped tokens if you want less than full account access.
- **Spending:** set budget alerts everywhere the agent can create billable resources.

## Secrets at rest

- **Project secrets** are encrypted with sops + age, so the encrypted `.env.json` is safe in git. The age key is in `~/.config/mise/age.txt`. Keep a copy in your password manager.
- **Backups** are encrypted by restic. Without the repository password, saved outside the machine, nothing can be restored.

## Updates

Ubuntu security updates install nightly, with an automatic reboot window. Tailscale updates itself. Re-run `user-tools.sh` to update the toolchains, and `services/setup-services.sh` for Glance and Beszel. Containers update with `docker compose pull && up -d`.

## If the machine is compromised

1. In the Tailscale admin console, remove the machine.
2. Revoke the sessions and tokens: GitHub (Settings → Applications), Vercel, Supabase, the agent's account, and the storage key.
3. Rebuild from your kit and restore a snapshot from before the incident (nightly snapshots taken afterwards may include the compromise). Review `~/.claude` and `~/.config/systemd/user` in the restored files for anything you didn't add.
