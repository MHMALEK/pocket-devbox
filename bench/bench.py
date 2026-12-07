#!/usr/bin/env python3
"""Developer-workload benchmark: run the same jobs on two machines and compare.

Usage: python3 bench.py <workdir> <out.json>
Needs git, node/npm, go, cargo, python3 on PATH. Setup steps (clones, downloads)
are not timed; each timed job reports the median of its runs.
"""
import json, os, platform, shutil, statistics, subprocess, sys, time

work = os.path.abspath(sys.argv[1])
out = sys.argv[2]
os.makedirs(work, exist_ok=True)
results = {"machine": {}, "jobs": {}}


def sh(cmd, cwd=None, quiet=True):
    return subprocess.run(cmd, shell=True, cwd=cwd, check=True,
                          stdout=subprocess.DEVNULL if quiet else None,
                          stderr=subprocess.DEVNULL if quiet else None)


def ver(cmd):
    try:
        return subprocess.run(cmd, shell=True, capture_output=True, text=True).stdout.strip().splitlines()[0]
    except Exception:
        return "-"


def timed(name, cmd, cwd=None, runs=3, before=None):
    times = []
    for _ in range(runs):
        if before:
            sh(before, cwd)
        t = time.perf_counter()
        sh(cmd, cwd)
        times.append(time.perf_counter() - t)
    results["jobs"][name] = round(statistics.median(times), 2)
    print(f"{name:40s} {results['jobs'][name]:8.2f} s", flush=True)


def py_cpu():
    # single-thread Python: integer math, dicts, json
    t = time.perf_counter()
    primes = []
    for i in range(2, 300_000):
        for p in primes:
            if p * p > i:
                primes.append(i)
                break
            if i % p == 0:
                break
        else:
            primes.append(i)
    d = {str(i): i * i for i in range(400_000)}
    for _ in range(5):
        json.loads(json.dumps(d))
    return time.perf_counter() - t


def small_files(root, count=30_000):
    t = time.perf_counter()
    for i in range(count):
        d = os.path.join(root, str(i // 500))
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, f"f{i}.js"), "w") as f:
            f.write("export const x = %d;\n" % i * 20)
    total = 0
    for dirpath, _, files in os.walk(root):
        for fn in files:
            with open(os.path.join(dirpath, fn)) as f:
                total += len(f.read())
    shutil.rmtree(root)
    return time.perf_counter() - t


def big_write(path, mib=1024):
    block = os.urandom(1024 * 1024)
    t = time.perf_counter()
    with open(path, "wb") as f:
        for _ in range(mib):
            f.write(block)
        f.flush()
        os.fsync(f.fileno())
    el = time.perf_counter() - t
    os.remove(path)
    return el


results["machine"] = {
    "platform": platform.platform(), "cpus": os.cpu_count(),
    "node": ver("node --version"), "go": ver("go version"), "rustc": ver("rustc --version"),
    "python": platform.python_version(),
}
print(json.dumps(results["machine"], indent=1), flush=True)

# Python CPU and disk
results["jobs"]["python cpu (single thread)"] = round(statistics.median(py_cpu() for _ in range(3)), 2)
print(f"{'python cpu (single thread)':40s} {results['jobs']['python cpu (single thread)']:8.2f} s")
results["jobs"]["30k small files write+read+delete"] = round(statistics.median(small_files(os.path.join(work, "sf")) for _ in range(3)), 2)
print(f"{'30k small files write+read+delete':40s} {results['jobs']['30k small files write+read+delete']:8.2f} s")
t = big_write(os.path.join(work, "big.bin"))
results["jobs"]["1 GiB sequential write + fsync"] = round(t, 2)
print(f"{'1 GiB sequential write + fsync':40s} {t:8.2f} s  ({1024 / t:.0f} MiB/s)")

# Node: Vite + React + TypeScript app
app = os.path.join(work, "vite-app")
if not os.path.isdir(app):
    sh(f"npm create -y vite@6 vite-app -- --template react-ts", cwd=work)
    sh("npm install", cwd=app)
timed("npm install (warm cache, no node_modules)", "npm install --prefer-offline --no-audit --no-fund", cwd=app,
      before="rm -rf node_modules")
timed("tsc typecheck", "npx tsc -b --force", cwd=app)
timed("vite build", "npx vite build", cwd=app)

# Go: fzf
fzf = os.path.join(work, "fzf")
if not os.path.isdir(fzf):
    sh("git clone -q --depth 1 --branch v0.56.3 https://github.com/junegunn/fzf", cwd=work)
    sh("go mod download", cwd=fzf)
timed("go build fzf (clean cache)", "go build -o /dev/null .", cwd=fzf, before="go clean -cache")

# Rust: ripgrep release build (one run, it is long)
rg = os.path.join(work, "ripgrep")
if not os.path.isdir(rg):
    sh("git clone -q --depth 1 --branch 14.1.1 https://github.com/BurntSushi/ripgrep", cwd=work)
    sh("cargo fetch", cwd=rg)
timed("cargo build --release ripgrep", "cargo build --release --offline", cwd=rg, runs=1, before="cargo clean")

with open(out, "w") as f:
    json.dump(results, f, indent=1)
print("saved", out)
