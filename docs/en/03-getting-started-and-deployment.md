# 03 · Getting Started & Enterprise Deployment Guide

> [**English**](./03-getting-started-and-deployment.md) | [**简体中文**](../zh-CN/03-getting-started-and-deployment.md)  
> **Example Config**: [`configs/veda.example.toml`](../../configs/veda.example.toml)

---

## 1. Prerequisites

- **For Orchestrator & Gates (`bin/veda doctor`, `scripts/gates.sh`)**:
  - `git` >= 2.38, `bash`, `node` >= 22.13.0 (recommended Node 24), `python3` (with `Pillow` for brand asset verification).
- **For Building Full Turnkey Bundles (`./bin/veda assemble --full`)**:
  - Rust `1.99.0` (matching `VPlatform` & `CI-VeriCore` `rust-toolchain.toml`), C++20 compiler (`g++`), `cmake`, `ninja`, `pnpm` `12.16.1`, `zstd`, `unzip`.
  - Target Linux x86_64 execution baseline: **CentOS 7.9 (`glibc 2.17`, `kernel 3.10`, no root, no FUSE)** as well as Rocky 8/9 and Ubuntu 22.04/24.04.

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

## 3. Air-Gapped / Offline Enterprise Setup

In air-gapped IC design intranets with no public internet access:
1. Pre-stage the two SHA-256-verified upstream archives into an internal directory `/shared/eda-cache/`:
   - `electron-v33.4.11-linux-x64.zip` (`212d431c7c916292311c797cd91f84467c5abd6e6983cf24b162efff64cee8a9`)
   - `slang-v12.2.tar.gz` (`29c8dee801e489e10f84ebc8a65b641bbcee18614fd183223b35e85c2461b6ab`)
2. Stage optional Tier A permissive tools (`verible-verilog-format`, `slang-format`, `yosys`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`, `slang.so`):
   ```bash
   ./bin/veda fetch-tools --tier permissive --offline-cache /shared/eda-cache
   ./bin/veda fetch-tools --tier permissive --from-dir /shared/oss-cad-suite/bin
   ```
3. Assemble the relocatable archive on an Ubuntu 24.04 build machine (or `--headless` for compute-farm server mode):
   ```bash
   ./bin/veda assemble --full
   # Or headless server archive (no Electron):
   ./bin/veda assemble --full --headless
   ```

---

## 4. Deploying on Legacy CentOS 7.9 & Shared NFS

Copy `dist/veda-0.1.0-linux-x86_64.tar.zst` and `SHA256SUMS-veda-0.1.0-linux-x86_64` to the CentOS 7.9 VNC server (no root, no FUSE required):

```bash
sha256sum --check SHA256SUMS-veda-0.1.0-linux-x86_64
zstd -dc veda-0.1.0-linux-x86_64.tar.zst | tar -xf -
cd veda-0.1.0-linux-x86_64

# Verify private glibc loader, zero TCP ports, and HostCleanEnv scrubbing
./veda --selfcheck

# Launch GUI workbench on an RTL / SoC workspace
./veda --workspace /proj/soc/vplatform.toml
```

- **Shared Team Plugin Path**: Set `export VPLATFORM_PLUGIN_PATH=/proj/eda_tools/vplatform/plugins` on shared read-only NFS so future external `.vpext` plugin packs deploy team-wide automatically.
- **Remote SSH Compute Mode**: On a headless server, connect from a local Tauri or Micro-Client shell using `./veda serve --stdio-mux` over OpenSSH with zero listening TCP ports.
- **Multi-Target Workspace Config**: Copy [`configs/veda.example.toml`](../../configs/veda.example.toml) as `vplatform.toml` in your project root and select a profile preset from [`configs/profiles/`](../../configs/profiles/).
