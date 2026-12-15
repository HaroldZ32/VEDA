# 03 · Quick Start, Multi-Target Projects & CentOS 7.9 Deployment

> [**English**](./03-getting-started-and-deployment.md) | [**简体中文**](../zh-CN/03-getting-started-and-deployment.md)  
> **Config Example**: [`configs/veda.example.toml`](../../configs/veda.example.toml)

---

## 1. Prerequisites

- **For CLI Checks & Gates (`bin/veda doctor`, `scripts/gates.sh`)**:
  - `git` >= 2.38, `bash`, `node` >= 22.13.0 (recommended Node 24), `python3` (with `Pillow` for brand asset verification).
- **For Building Full Portable Bundles (`./bin/veda assemble --full`)**:
  - Rust `1.99.0` (matching `VPlatform` & `CI-VeriCore` `rust-toolchain.toml`), C++20 compiler (`g++`), `cmake`, `ninja`, `pnpm` `12.16.1`, `gzip`/`pigz`, `zstd` (build-host intermediate staging only), `unzip`.
  - Target Linux x86_64 execution baseline: **CentOS 7.9 (`glibc 2.17`, `kernel 3.10`, native `tar -xzf`, no `zstd`/EPEL/root/FUSE)** as well as Rocky 8/9 and Ubuntu 22.04/24.04.

---

## 2. Clone & Verify the `dev` Baseline

```bash
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA
./bin/veda sync --check
./bin/veda doctor
bash scripts/gates.sh --job all
```

If submodules were not cloned recursively:
```bash
./bin/veda sync
```

---

## 3. Online Turnkey Build & Air-Gapped Enterprise Build

On a connected Ubuntu 24.04/26.04 build host, one command downloads, builds, smoke-tests, and packages **both** portable archives:

```bash
./bin/veda fetch-tools --download
./bin/veda assemble --full
# Or headless server Core + Tools archives (emits veda-0.1.0-headless-linux-x86_64.tar.gz,
# veda-0.1.0-headless-tools-linux-x86_64.tar.gz, and SHA256SUMS-headless without overwriting desktop builds):
./bin/veda assemble --full --headless
# Or Core-only / All-in-One mode:
./bin/veda assemble --full --package-mode core
./bin/veda assemble --full --package-mode all-in-one
```

In air-gapped IC intranets with no public internet access, use either complete offline workflow:

- **Option 3A — Pre-staged `tools/packs/` transfer (recommended for full dual-pack)**:
  1. Run `./bin/veda fetch-tools --download` once on an internet-connected mirror host to populate `tools/packs/` (with Electron, `libslang`, Verible, `slang`, OSS CAD Suite formal/VHDL/Surfer runtime, and `rIC3`).
  2. Copy `tools/packs/` onto the air-gapped build host and assemble completely offline:
     ```bash
     ./bin/veda assemble --full --no-download
     ```
- **Option 3B — Local cache & directory staging (`--offline-cache` + `--from-dir`)**:
  1. Place the two SHA-256-pinned upstream archives into `/shared/eda-cache/`:
     - `electron-v33.4.11-linux-x64.zip` (`212d431c7c916292311c797cd91f84467c5abd6e6983cf24b162efff64cee8a9`)
     - `slang-v12.2.tar.gz` (`29c8dee801e489e10f84ebc8a65b641bbcee18614fd183223b35e85c2461b6ab`)
  2. Stage the offline caches and local enhancement binaries (`--scope pack --from-dir` detects an unpacked `oss-cad-suite` root or flat binary folder and populates `permissive/bin/*`, `permissive/share/yosys/plugins/slang.so`, `ghdl/bin/ghdl`, and `surfer/bin/surfer`):
     ```bash
     ./bin/veda fetch-tools --scope pack --offline-cache /shared/eda-cache
     ./bin/veda fetch-tools --scope pack --from-dir /shared/oss-cad-suite
     ./bin/veda fetch-tools --scope pack --from-dir /shared/extra-tools/bin   # verible-verilog-format, slang, rIC3
     ./bin/veda assemble --full --no-download
     # Or build only the Core Portable Bundle without external enhancement tools:
     ./bin/veda assemble --full --package-mode core --no-download
     ```

---

## 4. Deploying on CentOS 7.9 VNC Servers & Shared NFS

Copy `dist/veda-0.1.0-linux-x86_64.tar.gz`, `dist/veda-0.1.0-tools-linux-x86_64.tar.gz`, and `dist/SHA256SUMS` to the target Linux machine (uses standard `tar -xzf`; no `zstd`, no EPEL, no root, no FUSE required):

```bash
sha256sum --check SHA256SUMS
tar -xzf veda-0.1.0-linux-x86_64.tar.gz
# Optional (recommended): overlay the Enhancement Tools Pack into the same folder
tar -xzf veda-0.1.0-tools-linux-x86_64.tar.gz
cd veda-0.1.0-linux-x86_64

# Self-check private glibc loader, zero TCP ports, and HostCleanEnv scrubbing
./veda --selfcheck

# Verify bundled vericore-cli (68 rules) and all overlaid enhancement tools
./veda --doctor-tools

# Run batch CI-VeriCore CLI through the bundled private glibc runtime
./veda vericore rule-list --format json

# Open an RTL / SoC workspace
./veda --workspace /proj/soc/vplatform.toml
```

- **Shared Team Plugin Path**: Set `export VPLATFORM_PLUGIN_PATH=/proj/eda_tools/vplatform/plugins` on shared read-only NFS so future external `.vpext` plugins roll out team-wide automatically.
- **Remote SSH Compute Mode**: On a headless server, connect from a local Tauri or Micro-Client shell using `./veda serve --stdio-mux` over OpenSSH with zero open TCP ports.
- **Multi-Target Workspace Setup**: Copy [`configs/veda.example.toml`](../../configs/veda.example.toml) as `vplatform.toml` in your project root and use **Project → Project Settings & Libraries…** or **Hierarchy → Set Top…** in the workbench UI.
