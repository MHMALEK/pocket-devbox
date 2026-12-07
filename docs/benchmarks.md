# Comparing the VM with your laptop

`bench/bench.py` times everyday developer work on any machine with git, Node/npm, Go, Rust and Python 3:

```bash
python3 bench/bench.py ~/scratch/bench ~/scratch/bench/result.json
```

It runs:

- single-thread Python;
- creating, reading and deleting 30k small files;
- a 1 GiB sequential write with fsync;
- `npm install` (warm cache), `tsc`, and `vite build` for a Vite React-TS app;
- `go build` of fzf with a clean cache;
- `cargo build --release` of ripgrep.

Setup steps (clones, downloads) are not timed, and each job reports the median of its runs. Run it on both machines and compare the JSON files.

## What to expect

In one comparison (a 4-OCPU Oracle A1 VM against a recent Apple Silicon laptop):

- **CPU.** Ampere Altra cores (Oracle A1, Hetzner CAX) are roughly 2–3.5× slower per core than recent Apple Silicon. Builds and type checks take about 1.5–2.5× longer on a 4-core VM.
- **Disk.** On throttled network volumes, large sequential writes can be 10–20× slower than a laptop SSD. Small-file workloads are often competitive, sometimes faster than a laptop running endpoint-security software.
- **Agent work.** Most of the wall-clock time in an agent session is spent waiting for the model, not the machine, so a slower CPU matters less than you might expect. It matters most for long builds and test suites.

Track the machine over time with Beszel (CPU, steal time, memory, disk I/O) before deciding to upgrade.
