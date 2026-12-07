# Choosing a VM

**What you need:** Ubuntu 24.04, 4+ vCPU, 8+ GB RAM (16–24 GB if you run databases and a browser), 50+ GB disk, and a provider firewall you can lock down to UDP 41641. You don't need a GPU for agent-driven development: the model runs at the provider. If you need GPUs for your own workloads, rent them by the hour separately.

## Options

| Provider | Typical fit | Notes |
|---|---|---|
| Oracle Cloud A1 (Ampere, arm64) | Free or nearly free | The free Arm allowance covers a 2–4 OCPU / 12–24 GB VM, depending on account type and current terms; check them. Capacity in popular regions can be scarce. Upgrading to pay-as-you-go avoids idle reclamation of free instances, but anything beyond the free allowance is then billed. |
| Hetzner Cloud CAX (Ampere, arm64) or CX (x86) | Cheap and predictable | Local NVMe is much faster than network block storage for installs and Docker builds. |
| DigitalOcean, Linode, Vultr | Simple | About twice the price for the same RAM. |

## Disk throughput matters

Network block volumes are often throttled by size. For example, Oracle's Balanced volumes give about 0.48 MB/s and 60 IOPS per GB, which is roughly 48 MB/s on 100 GB. Large writes (Docker layers, database imports) feel that limit; many small files usually don't. Measure with `bench/bench.py` (see [benchmarks.md](benchmarks.md)).

## arm64 notes

- Most language toolchains, Playwright's Chromium and common images (Postgres, Redis, Node, Python) have arm64 builds.
- Check less common images for an `arm64` variant. Use `--platform linux/amd64` with emulation only as a last resort; it is slow.
- Google Chrome for Linux arm64 may not be available for your setup; the kit uses Chromium, through Playwright and the linuxserver image, which runs on both architectures.

## Oracle specifics

- **Firewall.** Ubuntu images ship iptables rules that reject everything except SSH. Leave them; Tailscale inserts its own accept chain for tailnet traffic.
- **The `admin` name.** Ubuntu already has an `admin` group, so cloud-init fails to create a user named `admin`. The kit uses `ops`.
- **Reaching the VM before Tailscale is up.** Use the console connection, or a temporary ingress rule for port 22 limited to your IP, and remove it afterwards.
- **Rebuilding in place.** Replace Boot Volume rebuilds the VM and keeps its IP and free-tier slot.
