# Troubleshooting

These are problems found while building this kit. The scripts already work around them.

| Symptom | Cause | Fix |
|---|---|---|
| cloud-init creates no users; SSH says "Permission denied (publickey)" | A user named `admin` clashes with Ubuntu's `admin` group, and cloud-init aborts the whole users step | Use another name (the kit uses `ops`) |
| Rootless Docker: `timeout waiting for containerd to start`, log says "waiting for response from boltdb open" | Another rootless daemon, often started by hand with a custom `XDG_RUNTIME_DIR`, holds the data directory lock | Stop the stray `dockerd`/`rootlesskit`, then `systemctl --user enable --now docker` |
| Rootless Docker won't start on Ubuntu 24.04 | AppArmor restricts unprivileged user namespaces | Set `kernel.apparmor_restrict_unprivileged_userns=0` (cloud-init does this) |
| `systemctl --user` fails under `sudo -u dev` | No user session bus | Enable linger, and pass `XDG_RUNTIME_DIR=/run/user/<uid>` (the bootstrap's `as_dev` does this) |
| Remote Control service fails right after a restart | The old server is still deregistering, so the new one exits | Wait in `ExecStopPost` (`files/wait-rc-exit.sh`) and make `ExecStop` non-fatal (`-`) |
| `remote-control` exits immediately as a plain service | It needs a TTY for prompts | Run it inside tmux on its own socket (`tmux -L rc`) |
| mise: "encrypted to a post-quantum age recipient" | age 1.4+ creates post-quantum keys by default, and mise's built-in decryption reads only X25519 | Generate the key with `age-keygen -pq=false` |
| git push fails after a `gh` upgrade | `gh auth setup-git` stored the versioned path to gh | Point the credential helper at the mise shim (`setup-github` does this) |
| Browser tool says Chromium is missing | The Playwright MCP version and the installed browser revision differ | Pin `@playwright/mcp@<version>` and install Chromium with that version's own `playwright-core` |
| `oci` prints `SyntaxWarning: invalid escape sequence` | The OCI CLI's own code on newer Python | Install it with `uv tool install --compile-bytecode --python 3.12 oci-cli` |
| Glance: `yaml: did not find expected key` with `$include` | An include inside a list doesn't line up | The kit renders the whole config from a template instead (`devbox-status`) |
| `tailscale serve` of a static folder fails as `dev` | Serving files or folders needs root | Serve an HTTP port instead |
| Dashboard links to `http://<name>:<port>` don't open | The dev server is bound to 127.0.0.1 | Bind `0.0.0.0`; the provider firewall and Oracle's iptables still block the public side |
| A login code is not accepted | The device or OAuth code expired, or you pasted the link instead of the code | Start the login again and use the newest code |
| The bootstrap stops at `go install` with "cannot determine current directory: stat .: permission denied" | `sudo -u dev` keeps the caller's working directory, which `dev` can't read | Run each `dev` step from its home (`bash -lc "cd ~ && …"`, as `as_dev` does) |
| `git pull` of the kit fails on a fresh VM ("could not read Username") | The first `gh auth login` didn't configure git's credential helper | Run `gh auth setup-git` right after the login (the bootstrap does) |
| The bootstrap freezes while installing packages; the processes show state `T` (stopped) | needrestart's interactive "restart services?" prompt can't show inside the run, so it suspends | Run apt with `DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a` (the bootstrap and `root-setup.sh` export both) |
| Launching a VM fails with `QuotaExceeded … standard-a1-core-regional-count` | `zero compute-core quotas` also zeroes the regional counts | Set `standard-a1-core-regional-count` and `standard-a1-memory-regional-count` as well |
| Backup setup after a rebuild says "config file already exists" or "wrong password" | The pasted repository password isn't the one the repository uses (for example, a stale password-manager entry) | Compare with `/etc/devbox/restic-password` on the old machine while you still can, and keep the password manager in sync. Run a rebuild drill once to find out early. |
