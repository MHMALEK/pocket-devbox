# Cloud access for the agent

Give the machine its own logins, scoped as tightly as the provider allows, and prefer flows where the secret never passes through a chat. All of the logins below are device flows: the machine prints a code or link, and you approve it on your phone.

## GitHub

As `dev`, run `setup-github` (also run by the bootstrap).

- **Login.** It uses `gh auth login --web` with the scopes `repo`, `workflow`, `read:org` and `gist`, and no `delete_repo`, so the agent can create repos but not delete them. When the installed gh supports `--expiring`, it asks for a self-refreshing token. The very first login in `devbox-bootstrap` uses Ubuntu's older gh to clone your kit; to switch to an expiring token later, run `gh auth logout && setup-github`.
- **Git.** It routes git's credential helper through the mise shim (`~/.local/share/mise/shims/gh`), so gh upgrades don't break it, and sets your commit email to the GitHub noreply address.
- **Branch protection.** For important repos, add a ruleset on `main` that blocks deletion and force-push.

## Vercel and Supabase

- **Vercel.** Run `vercel login`, a device flow with full access to your account. For less access, create a token scoped to one team or project and set `VERCEL_TOKEN` instead.
- **Supabase.** Run `supabase login --no-browser`: open the link, sign in and type the verification code back into the terminal. Scoped personal access tokens, limited to one organisation or project with read or read-write access per capability, can replace it.
- **Guard hook.** It blocks `vercel rm/remove`, `vercel project rm`, `supabase db reset --linked` and `supabase projects/orgs/branches delete`.

## Oracle Cloud (instance principal)

The VM authenticates as itself, so no API key is stored on disk, and IAM limits it to a sandbox compartment. Run these from a machine with admin access (OCI Cloud Shell works from a phone):

```bash
TEN=<tenancy-ocid>; VM=<instance-ocid>
oci iam compartment create -c "$TEN" --name agent-sandbox --description "Resources the agent may manage"
oci iam dynamic-group create -c "$TEN" --name devbox-agent --description "The dev VM" \
  --matching-rule "Any {instance.id = '$VM'}"
oci iam policy create -c "$TEN" --name devbox-agent --description "Agent: sandbox only, read costs" --statements '[
  "Allow dynamic-group devbox-agent to manage all-resources in compartment agent-sandbox",
  "Allow dynamic-group devbox-agent to read usage-budgets in tenancy",
  "Allow dynamic-group devbox-agent to read usage-report in tenancy"]'
oci limits quota create -c "$TEN" --name agent-sandbox-caps --description "Caps for the agent" --statements '[
  "zero compute quotas in compartment agent-sandbox",
  "zero compute-core quotas in compartment agent-sandbox",
  "set compute-core quota standard-a1-core-count to 2 in compartment agent-sandbox",
  "set compute-core quota standard-a1-core-regional-count to 2 in compartment agent-sandbox",
  "zero compute-memory quotas in compartment agent-sandbox",
  "set compute-memory quota standard-a1-memory-count to 12 in compartment agent-sandbox",
  "set compute-memory quota standard-a1-memory-regional-count to 12 in compartment agent-sandbox",
  "set block-storage quota total-storage-gb to 100 in compartment agent-sandbox",
  "zero database quotas in compartment agent-sandbox"]'
```

Then:

- **Configure the kit.** Set `OCI_COMPARTMENT_ID` in `config.env` and rerun `user-tools.sh`. It sets `OCI_CLI_AUTH=instance_principal` and makes the sandbox the CLI's default compartment.
- **Check it.** `oci os ns get` should succeed. Listing instances in the root compartment should fail with `NotAuthorizedOrNotFound`, which is what keeps the VM itself and anything else you run out of reach.
- **Cap the whole account at the free allowance.** A tenancy-wide quota makes paid compute, storage and databases impossible to create. Adjust the numbers to your free allowance and what you already run:

```text
zero compute quotas in tenancy
zero compute-core quotas in tenancy
set compute-core quota standard-a1-core-count to 4 in tenancy
set compute-core quota standard-a1-core-regional-count to 4 in tenancy
zero compute-memory quotas in tenancy
set compute-memory quota standard-a1-memory-count to 24 in tenancy
set compute-memory quota standard-a1-memory-regional-count to 24 in tenancy
set block-storage quota total-storage-gb to 200 in tenancy
zero database quotas in tenancy
```

  `zero … quotas` also zeroes the regional A1 counts, so set those too or every launch fails with `QuotaExceeded … regional-count`. If you run the free E2 micro VMs, add `set compute quota vm-standard-e2-1-micro-count to 2 in tenancy` and `set compute-core quota standard-e2-micro-core-count to 2 in tenancy`. Raise the quota temporarily when you rebuild with Replace Boot Volume or launch a drill VM, because the new VM or boot volume needs room while the old one still exists.
- **Add a budget alert.** Create one on the whole tenancy (Billing → Budgets) at a small amount. Quotas don't cover every billable service.

If you reach a pay-as-you-go account's free allowance, anything the agent creates is billed.

## Backup storage

- **Cloudflare R2 or Backblaze B2.** Both have a free tier (10 GB at the time of writing). Create a bucket and an API token limited to object read and write on that bucket.
- **Configuring it.** Set `BACKUP_REPOSITORY` in `config.env`, commit it, pull it on the machine, and rerun `sudo bash root-setup.sh`. Then, as `ops`, run `sudo devbox-backup-setup`. You type the key on the machine; it never goes into git or a chat.
- **The repository password.** The setup shows it once. Save it in your password manager; nothing can be restored without it.

## Tailscale

- **Key expiry.** Disable it for the machine (admin console → Machines → … → Disable key expiry), or tag the machine; tagged machines don't expire.
- **Unattended rebuilds.** Create an OAuth client with a tag and pass a one-off, short-lived auth key to `tailscale up --auth-key=…`. Don't put long-lived keys in cloud-init user data, because any local user can read it from the metadata service.
