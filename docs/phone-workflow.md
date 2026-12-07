# Phone and tablet workflow

## Apps

- **Tailscale**, signed in to the same tailnet as the VM. Leave it on.
- **Claude app** (Code tab). It starts and continues agent sessions through Remote Control.
- **An SSH app with mosh support**, such as Termius or Blink. Add two hosts with the same key: `dev@<name>` for work and `ops@<name>` for root tasks. Use the MagicDNS name.
- **ntfy**, subscribed to the topic in `/etc/devbox/ntfy.conf`.
- **A browser on the tablet** for code-server, the dashboard and app previews.

## Daily loop

1. **Start a session.** Open the Claude app → Code → pick the machine's environment → new session. The agent starts in `~/projects`; tell it which project to work in.
2. **Approvals.** Sessions run in auto mode: routine actions go ahead, and risky ones still ask you through push notifications. Prompts expire after a few minutes, so answer them or ask again.
3. **Preview.** The agent reports `http://<name>:<port>`; open it on the phone or tablet. For HTTPS-only features, it can publish a port with `tailscale serve`.
4. **Review.** Use code-server on the tablet (`https://<name>.<tailnet>.ts.net`), or the GitHub app for pull requests.
5. **Watch or take over the browser.** Open `:8446`. Use this for logins, captchas or checking what the agent sees. The agent's `browser-shared` tools drive the same window.
6. **Logs and health.** The dashboard (`:8443`) shows projects, git state, containers and backups; Beszel (`:8444`) shows CPU, memory, disk and container history; Dozzle (`:8445`) shows container logs live.
7. **SSH when you need a shell.** You land in a persistent tmux session (`main`) that survives dropped connections. `rc-attach` shows the Remote Control server.

## Notes

- **Keep the phone readable.** Ask for short answers and file references instead of long diffs. The machine's `CLAUDE.md` has a "Working style" section for this.
- **Long tasks.** Ask the agent to call `notify "Done" "..."` when it finishes.
- **Lost connectivity.** The Remote Control server exits after about 10 minutes without network, and the service restarts it.
- **Usage limits.** On consumer plans, model usage limits usually run out before the VM does. Pick the model per session.
