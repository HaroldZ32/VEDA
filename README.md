<div align="center">

<a href="./assets/logo/veda-icon.svg">
  <img src="./assets/logo/veda-banner.svg" alt="VEDA — Unified EDA Workbench & Process-Isolated Toolchain Integrator" width="920"/>
</a>

<h3>Unified Open-Architecture EDA Workbench &amp; Process-Isolated Toolchain Integrator</h3>

<p>
  <strong>Turnkey integration of <a href="https://github.com/HaroldZ32/VPlatform">VPlatform</a> (MIT Micro-Kernel Workbench) + <a href="https://github.com/HaroldZ32/CI-VeriCore">CI-VeriCore</a> (LGPL-2.1 RTL Lint / LSP / Auto-Formal Engine) + all 16 real third-party enhancement tools with strict Four-Tier License Isolation.</strong>
</p>

<p>
  <a href="./README.md"><strong>English</strong></a> ·
  <a href="./README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT_(Integrator)-38BDF8?style=flat-square" alt="License: MIT"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/VPlatform-dev%40b52c942_(v0.1.0)-0284C7?style=flat-square" alt="VPlatform dev"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/CI--VeriCore-dev%405162946_(v0.1.1)-059669?style=flat-square" alt="CI-VeriCore dev"/></a>
  <a href="./docs/en/01-license-isolation-and-compliance.md"><img src="https://img.shields.io/badge/Isolation-4--Tier_OS_Process-F59E0B?style=flat-square" alt="4-Tier License Isolation"/></a>
  <a href="./docs/en/00-architecture-overview.md"><img src="https://img.shields.io/badge/IPC-Zero_TCP_Ports-8B5CF6?style=flat-square" alt="Zero-Port IPC"/></a>
  <a href="./docs/en/03-getting-started-and-deployment.md"><img src="https://img.shields.io/badge/Linux-CentOS_7.9%2B_x86__64-475569?style=flat-square" alt="Linux x86_64"/></a>
</p>

<p>
  <a href="#why-veda">Why VEDA</a> •
  <a href="#architecture--license-isolation">License Isolation</a> •
  <a href="#mounted-third-party-enhancement-tools">16 Mounted Tools</a> •
  <a href="#quick-start">Quick Start</a> •
  <a href="#documentation">Documentation</a> •
  <a href="#contributing">Contributing</a>
</p>

</div>

---

<details>
<summary><strong>Table of Contents</strong></summary>

1. [Why VEDA](#why-veda)
2. [Architecture & License Isolation](#architecture--license-isolation)
3. [Core Integrated Components (dev Baseline)](#core-integrated-components-dev-baseline)
4. [Mounted Third-Party Enhancement Tools](#mounted-third-party-enhancement-tools)
5. [Quick Start](#quick-start)
6. [CLI Orchestrator Reference (`bin/veda`)](#cli-orchestrator-reference-binveda)
7. [Repository Structure](#repository-structure)
8. [Documentation](#documentation)
9. [Roadmap & Future Plugin Slots](#roadmap--future-plugin-slots)
10. [Contributing & Git Workflow](#contributing--git-workflow)
11. [License & Attribution](#license--attribution)

</details>

---

## Why VEDA

Modern digital IC / FPGA engineering teams need a unified workbench that combines **fast incremental RTL editing & Lint**, **hierarchy/schematic cones**, **waveform inspection**, **object-level waiver governance**, and **Tier-3 bounded formal verification** — and runs identically on **legacy enterprise CentOS 7.9 (`glibc 2.17`, no root, no FUSE)** and modern Linux workstations.

However, upstream EDA software spans incompatible license boundaries:
- **`VPlatform`** is strictly **MIT-licensed** and engine-neutral (cannot hard-bundle copyleft engines inside its core repository).
- **`CI-VeriCore`** is **GNU LGPL v2.1-only** (keeps external formatters, formal solvers, and optional GPL VHDL checkers decoupled).
- **Enhancement tools** span **MIT / Apache-2.0 / ISC / BSD**, **LGPL / MPL**, **GPL-2.0+**, and **Proprietary Commercial EDA** (`VCS`, `Verdi`, `fsdb2vcd`, `SpyGlass`, `Xcelium`, `LSF`).

**`VEDA`** solves this cleanly by acting purely as an **MIT-licensed Turnkey Integrator & Process-Isolated Distribution Orchestrator**:
- Pins and integrates the latest **`dev`** branches of **`VPlatform`** (`b52c942`) and **`CI-VeriCore`** (`5162946`) via Git submodules.
- Mounts **all 16 real third-party enhancement tools & runtime dependencies** that `VPlatform` and `CI-VeriCore` already invoke in code — without fabricating unreleased plugins.
- Enforces **OS Process Boundaries** + **Dual Execution Environments (`PlatformBundledEnv` vs `HostCleanEnv`)** + **Automated 4-Tier License Isolation Gates** so every license stays cleanly separated under *mere aggregation*.

---

## Architecture & License Isolation

> **Why positioning VEDA as an Integrator prevents open-source license contamination**:
> `VEDA` never statically or dynamically links LGPL, GPL, or proprietary libraries into MIT code. Every core engine and third-party tool executes as an **independent OS executable** communicating exclusively over documented IPC protocols (`Unix Domain Socket` LSP 3.17 / JSON-RPC 2.0, `stdin`/`stdout` `Content-Length` pipes, or standard artifact files `.vcd`/`.fst`/`.sarif`/`.vcilm`). Under copyright law and the FSF's own GPL/LGPL aggregation boundary, separate executables communicating over documented IPC form an **aggregate**, not a combined derivative work.

```mermaid
flowchart TB
    subgraph VEDA["VEDA Turnkey Integrator (MIT · Zero Copyleft Linkage)"]
      CLI["bin/veda Orchestrator<br/>doctor · sync · env · fetch-tools · assemble"]
      VP["components/VPlatform (MIT · dev@b52c942)<br/>Cordis Micro-Kernel · 10 Built-in Plugins · vp-plugin-vericore<br/>Zero-Port vplatform-host · High-Version Linux Runtime"]
      FSDB["tools/wrappers/veda-fsdb-bridge (MIT)<br/>Clean-Room SubprocessWaveBackend JSON-RPC"]
    end

    subgraph TIERB["Tier B · Weak-Copyleft Isolated OS Processes"]
      VC["components/CI-VeriCore (LGPL-2.1 · dev@5162946)<br/>vericore-cli / vericore-daemon<br/>Swappable via VPLATFORM_VERICORE_BIN"]
      SURFER["Surfer WCP Viewer (MPL-2.0)<br/>WCP JSON Bridge"]
    end

    subgraph TIERA["Tier A · Permissive Tool Packs (MIT / Apache-2.0 / ISC / BSD)"]
      FMT["verible-verilog-format · slang-format"]
      FORMAL["yosys · yosys-slang · sby<br/>rIC3 · btormc · bitwuzla · z3"]
      VHDL["vericore-vhdl-worker · libslang · Electron"]
    end

    subgraph TIERC["Tier C · GPL BYOT Opt-In Only (Never Bundled)"]
      GPL["ghdl (VERICORE_GHDL) · Host git<br/>~/.veda/optin-gpl/bin or Host PATH"]
    end

    subgraph TIERD["Tier D · Commercial EDA (HostCleanEnv Scrubbed)"]
      COMM["fsdb2vcd · Verdi · SpyGlass · VCS · Xcelium · LSF<br/>VP_ORIG_* Restored · Zero Redistribution"]
    end

    CLI --> VP
    VP -- "Unix Socket JSON-RPC 2.0 (0 TCP Ports)" --> VC
    VP -- "WCP JSON" --> SURFER
    VP -- "stdin/stdout Content-Length JSON-RPC" --> FSDB
    FSDB -- "HostCleanEnv Subprocess" --> COMM
    VP -- "HostCleanEnv PTY / vp-vcs / SSH" --> COMM
    VP -- "HostCleanEnv vp-vcs" --> GPL
    VC -- "PlatformBundledEnv Subprocess Pipes" --> FMT
    VC -- "PlatformBundledEnv BTOR2/SMT2/VCD" --> FORMAL
    VC -- "PlatformBundledEnv JSON / Build Cache" --> VHDL
    VC -- "HostCleanEnv Optional Subprocess" --> GPL
```

### Four-Tier Compliance Ring

| Compliance Tier | Licenses Covered | Coupling Mechanism | Default Bundle Policy | Runtime Environment | User Replacement / Opt-In |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier A · Permissive** | `MIT`, `Apache-2.0`, `BSD`, `ISC` | OS subprocess / build cache | Bundlable in `tools/packs/` with notices | `PlatformBundledEnv` (or `HostCleanEnv` for `svn`/`ssh`) | Env vars (`VERICORE_*`, `VPLATFORM_*`) |
| **Tier B · Weak Copyleft** | `LGPL-2.1-only`, `MPL-2.0` | Isolated OS process (`Unix Socket` / `WCP`) | Standalone executable + separate `LICENSE` | `PlatformBundledEnv` / `HostCleanEnv` | Always swappable via `VPLATFORM_VERICORE_BIN` / `VEDA_SURFER_BIN` |
| **Tier C · Strong Copyleft (BYOT)** | `GPL-2.0+`, `GPL-3.0+` | Isolated OS subprocess only | **NEVER bundled** (`redistribute_in_default_bundle = false`) | `HostCleanEnv` | Host `PATH` or explicit `veda fetch-tools --tier optin-gpl --ack-gpl-byot` -> `~/.veda/optin-gpl/bin` |
| **Tier D · Commercial EDA** | `Proprietary` | Isolated OS subprocess / clean-room wrapper | **NEVER bundled** (`redistribute_in_default_bundle = false`) | Strictly `HostCleanEnv` (`VP_ORIG_*` scrubbed) | Host `PATH` / `VERDI_HOME` / `VCS_HOME` / `SPYGLASS_HOME` |

Read the complete compliance analysis in [docs/en/01-license-isolation-and-compliance.md](./docs/en/01-license-isolation-and-compliance.md).

---

## Core Integrated Components (`dev` Baseline)

| Component | Submodule Path | Branch & Pinned Commit | Version | License | Role in VEDA |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **[VPlatform](./components/VPlatform)** | `components/VPlatform` | `dev` @ `b52c9422ed26` | `0.1.0` | `MIT` | Engine-neutral Cordis + Dockview workbench, 10 built-in plugins (`workspace`, `vedit`, `chipinsight`, `schematic`, `waveform`, `vcs`, `search`, `terminal`, `ai-fixer`, `fim`), `vp-plugin-vericore` adapter, zero-port `vplatform-host`, portable Linux runtime |
| **[CI-VeriCore](./components/CI-VeriCore)** | `components/CI-VeriCore` | `dev` @ `5162946ec36b` | `0.1.1` | `LGPL-2.1-only` | Incremental RTL Lint (68 rules L1–L4), native LSP 3.17, hierarchy, Graph-RCA, `.vcw.toml` waivers, `.libdb`, `.vcilm`, built-in VHDL-2008 parser, and Tier-3 Auto-Formal engine (`vericore-cli` / `vericore-daemon`) |
| **[veda-fsdb-bridge](./tools/wrappers/veda-fsdb-bridge)** | `tools/wrappers/veda-fsdb-bridge` | Built-in | `0.1.0` | `MIT` | Clean-room `SubprocessWaveBackend` JSON-RPC 2.0 bridge connecting `VPlatform/crates/vp-wave` to host `fsdb2vcd` (or direct `.vcd`) in `HostCleanEnv` |

---

## Mounted Third-Party Enhancement Tools

All **16 real third-party enhancement tools & runtimes** invoked directly by `VPlatform` (`dev`) and `CI-VeriCore` (`dev`) are declared in [manifests/components.toml](./manifests/components.toml), verified against upstream source code by `tests/integrator.test.mjs`, and probed live by `./bin/veda doctor`:

| # | Tool ID | Binaries / Artifacts | Used By | License (SPDX) | Tier | Exec Env | Mount Slot / Env Hook |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `electron-runtime` | `electron` (`v33.4.11`) | VPlatform | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/electron` · `VPLATFORM_ELECTRON_BIN` |
| 2 | `libslang-source` | `slang` (`v12.2`) | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/slang` · `VERICORE_SLANG_TARBALL` |
| 3 | `verible-format` | `verible-verilog-format` | CI-VeriCore | `Apache-2.0` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 4 | `slang-format` | `slang-format` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 5 | `yosys` | `yosys`, `yosys-smtbmc` | CI-VeriCore | `ISC` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 6 | `yosys-slang` | `slang.so` (`read_slang`) | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/share/yosys/plugins` · `VERICORE_YOSYS_SLANG` |
| 7 | `symbiyosys` | `sby` | CI-VeriCore | `ISC` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 8 | `ric3` | `rIC3`, `ric3` | CI-VeriCore | `Apache-2.0 OR MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 9 | `boolector` | `btormc` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 10 | `bitwuzla` | `bitwuzla` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 11 | `z3` | `z3` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 12 | `vericore-vhdl-worker` | `vericore-vhdl-worker`, `rust_hdl_worker` | CI-VeriCore | `MIT OR Apache-2.0` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_VHDL_WORKER` |
| 13 | `subversion-and-ssh` | `svn`, `ssh` | VPlatform | `Apache-2.0 AND BSD-2-Clause` | Tier A | `HostCleanEnv` | Host `PATH` (`crates/vp-vcs` & `ssh_transport`) |
| 14 | `surfer-wcp` | `surfer` | VPlatform | `MPL-2.0` | Tier B | `HostCleanEnv` | `tools/packs/weak-copyleft/bin` · `VEDA_SURFER_BIN` |
| 15 | `ghdl-and-host-git` | `ghdl`, `git` | CI-VeriCore / VPlatform | `GPL-2.0-or-later AND GPL-2.0-only` | **Tier C (BYOT)** | `HostCleanEnv` | `~/.veda/optin-gpl/bin` · `VERICORE_GHDL` / Host `PATH` (never bundled) |
| 16 | `commercial-eda-host` | `fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub` | VPlatform / CI-VeriCore | `Proprietary` | **Tier D (Host)** | `HostCleanEnv` | `tools/wrappers/veda-fsdb-bridge` · `VERDI_HOME` / `PATH` (never bundled) |

> **Graceful Degradation**: Every optional tool above degrades cleanly when absent — core RTL editing, incremental 68-rule Lint, Hierarchy, Graph-RCA, Waivers, Schematic, built-in `wellen` VCD/FST/GHW waveform viewing, and built-in pure-Rust VHDL-2008 parsing continue working without errors.

---

## Quick Start

### 1. Clone with Pinned `dev` Submodules

```bash
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA
```

### 2. Inspect Toolchain & License Isolation Health

```bash
./bin/veda sync --check
./bin/veda doctor
```

### 3. Mount Optional Local Enhancement Tool Binaries (Offline-Friendly)

```bash
# Stage Tier A permissive binaries (e.g. from a local OSS CAD Suite / Verible / rIC3 build directory)
./bin/veda fetch-tools --tier permissive --from-dir /opt/eda/oss-tools/bin

# Stage SHA-256-verified Electron v33.4.11 ZIP & libslang v12.2 tarball from an offline cache
./bin/veda fetch-tools --tier permissive --offline-cache /opt/eda/offline-cache

# Optional Tier C GPL BYOT opt-in (installs strictly into user-local ~/.veda/optin-gpl/bin, never bundled)
./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot --from-dir /opt/eda/ghdl/bin
```

### 4. Wire Environment or Assemble the Turnkey Distribution

```bash
# Export integrated environment variables into your current shell
eval "$(./bin/veda env)"

# Run all compliance, bilingual-doc, upstream contract & FSDB bridge gates
bash scripts/gates.sh --job all

# Assemble a self-contained CentOS 7.9+ relocatable bundle (dist/veda-0.1.0-linux-x86_64.tar.zst)
./bin/veda assemble --full
```

---

## CLI Orchestrator Reference (`bin/veda`)

| Command | Purpose |
| :--- | :--- |
| `./bin/veda doctor [--json]` | Audits submodule `dev` pins, `vericore-cli`, `veda-fsdb-bridge`, and all 16 enhancement tools across the 4 compliance tiers |
| `./bin/veda sync [--check]` | Verifies or initializes `components/VPlatform` and `components/CI-VeriCore` against `manifests/versions.env` |
| `eval "$(./bin/veda env)"` | Exports `VPLATFORM_VERICORE_BIN`, `VERICORE_*_DIR`, `VEDA_FSDB_BRIDGE_BIN`, and staged pack paths |
| `./bin/veda fetch-tools [opts]` | Policy-gated staging for Tier A permissive packs, Tier B weak-copyleft tools, or opt-in Tier C GPL BYOT (`--ack-gpl-byot`) |
| `./bin/veda assemble [--dry-run\|--full\|--headless]` | Builds & combines `VPlatform` + `CI-VeriCore` + Tier A tool packs + `./veda` launcher + `SHA256SUMS` (with zero-GPL guard) |
| `./bin/veda launch [args...]` | Launches the assembled VEDA turnkey workbench with integrated environment variables |
| `./bin/veda gates [--job <name>]` | Runs the canonical local & CI quality/compliance gate suite (`scripts/gates.sh`) |

---

## Repository Structure

```text
VEDA/
├── assets/logo/                 # Vector SVG (veda-icon.svg, veda-banner.svg) + 4x-supersampled PNG/ICO brand icons
├── bin/veda                     # Unified VEDA integrator CLI entrypoint
├── components/
│   ├── VPlatform/               # Git submodule pinned to VPlatform dev (v0.1.0, MIT)
│   └── CI-VeriCore/             # Git submodule pinned to CI-VeriCore dev (v0.1.1, LGPL-2.1-only)
├── configs/
│   ├── veda.example.toml        # Example multi-target workspace configuration
│   └── profiles/                # VPlatform profile presets (rtl-dev, lint-signoff, sim-debug, headless-host)
├── docs/
│   ├── en/                      # Complete English architecture, compliance, toolchain & releasing guides
│   └── zh-CN/                   # Complete 1:1 Simplified Chinese documentation mirrors
├── manifests/
│   ├── versions.env             # Fail-closed pinned dev commits, SHA-256 digests & upstream tool versions
│   └── components.toml          # Machine-readable catalog of 2 core submodules + 16 real enhancement tools
├── scripts/
│   ├── generate-brand-assets.py # Deterministic SVG + 4x-supersampled Pillow PNG/ICO generator
│   ├── toolchain-doctor.mjs     # Live tool probe & environment exporter backing `bin/veda doctor|env`
│   ├── fetch-tools.sh           # Policy-gated 4-tier tool pack stager & offline SHA-256 verifier
│   ├── assemble-veda.sh         # Turnkey distribution assembler with zero-GPL contamination guard
│   ├── check-license-isolation.mjs # Fail-closed 4-tier license gate + 4 negative-control self-tests
│   ├── check-bilingual-docs.mjs # 1:1 EN/zh-CN documentation parity & relative link integrity gate
│   └── gates.sh                 # Canonical local & GitHub Actions gate runner
├── tests/
│   └── integrator.test.mjs      # Upstream contract parity, FSDB bridge JSON-RPC E2E & CLI policy tests
└── tools/
    ├── packs/                   # Gitignored staging directory for Tier A/B offline packs
    └── wrappers/
        └── veda-fsdb-bridge     # Clean-room MIT SubprocessWaveBackend JSON-RPC 2.0 adapter
```

---

## Documentation

All documentation in VEDA is maintained in strict **1:1 English & Simplified Chinese parity** (enforced by `scripts/check-bilingual-docs.mjs`):

| Topic | English | 简体中文 |
| :--- | :--- | :--- |
| **System Architecture Overview** | [docs/en/00-architecture-overview.md](./docs/en/00-architecture-overview.md) | [docs/zh-CN/00-architecture-overview.md](./docs/zh-CN/00-architecture-overview.md) |
| **4-Tier License Isolation & Compliance** | [docs/en/01-license-isolation-and-compliance.md](./docs/en/01-license-isolation-and-compliance.md) | [docs/zh-CN/01-license-isolation-and-compliance.md](./docs/zh-CN/01-license-isolation-and-compliance.md) |
| **16-Tool Mounting & Discovery Catalog** | [docs/en/02-toolchain-catalog-and-mounting.md](./docs/en/02-toolchain-catalog-and-mounting.md) | [docs/zh-CN/02-toolchain-catalog-and-mounting.md](./docs/zh-CN/02-toolchain-catalog-and-mounting.md) |
| **Getting Started & CentOS 7.9 Deployment** | [docs/en/03-getting-started-and-deployment.md](./docs/en/03-getting-started-and-deployment.md) | [docs/zh-CN/03-getting-started-and-deployment.md](./docs/zh-CN/03-getting-started-and-deployment.md) |
| **Integrator Packaging & FSDB Bridge** | [docs/en/04-integrator-packaging-and-wrappers.md](./docs/en/04-integrator-packaging-and-wrappers.md) | [docs/zh-CN/04-integrator-packaging-and-wrappers.md](./docs/zh-CN/04-integrator-packaging-and-wrappers.md) |
| **Branching, Submodules & Releasing** | [docs/en/RELEASING.md](./docs/en/RELEASING.md) | [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md) |
| **Agent & Contributor Rules** | [AGENT.md](./AGENT.md) | [AGENT.zh-CN.md](./AGENT.zh-CN.md) |
| **Third-Party Notices & Tool Packs** | [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) · [tools/README.md](./tools/README.md) | [THIRD_PARTY_NOTICES.zh-CN.md](./THIRD_PARTY_NOTICES.zh-CN.md) · [tools/README.zh-CN.md](./tools/README.zh-CN.md) |

---

## Roadmap & Future Plugin Slots

- **`dev` v0.1.0 (Current)**: Turnkey integration of `VPlatform` `dev@b52c942` + `CI-VeriCore` `dev@5162946` + all 16 real third-party enhancement tool mounts + clean-room `veda-fsdb-bridge` + 4-Tier License Isolation & bilingual doc gates.
- **Future External Plugin Ecosystem (Deferred / Out-of-Tree)**: `VPlatform`'s offline 3-tier plugin discovery (`$VP_ROOT/plugins/`, shared NFS `$VPLATFORM_PLUGIN_PATH`, `~/.vplatform/plugins/`) is ready to mount future independent out-of-tree plugins (such as Scala HDL generators or Python `cocotb` runners) once those independent repositories are released — VEDA intentionally avoids fabricating premature placeholder plugins.

---

## Contributing & Git Workflow

VEDA follows the exact same Git discipline as `VPlatform` and `CI-VeriCore`:
- `dev` is the permanent integration branch; `main` is the release branch.
- Never commit directly to `main` or `dev` — branch `feat/*`, `fix/*`, `chore/*`, or `docs/*` off `dev`, use Conventional Commits, run `bash scripts/gates.sh --job all`, and merge via PR.
- Upstream code changes belong in `VPlatform` or `CI-VeriCore` first and enter `VEDA` via an explicit submodule SHA bump PR.

See [CONTRIBUTING.md](./CONTRIBUTING.md) ([简体中文](./CONTRIBUTING.zh-CN.md)) and [CHANGELOG.md](./CHANGELOG.md) ([简体中文](./CHANGELOG.zh-CN.md)).

---

## License & Attribution

- `VEDA` integrator scripts, manifests, clean-room wrappers, icons, and documentation are licensed under the **[MIT License](./LICENSE)** (Copyright © 2026 Harold Zhao).
- Each integrated submodule (`VPlatform` MIT, `CI-VeriCore` LGPL-2.1-only) and optional external third-party tool retains its own license and remains strictly isolated across OS process boundaries. See [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) ([简体中文](./THIRD_PARTY_NOTICES.zh-CN.md)) for full attribution details.
