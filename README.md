<div align="center">

<a href="./assets/logo/veda-icon.svg">
  <img src="./assets/logo/veda-banner.svg" alt="VEDA — Turnkey RTL Workbench, Incremental Signoff & Waveform Debug Suite" width="920"/>
</a>

<h3>Turnkey RTL Workbench, Incremental Static Signoff, Auto-Formal &amp; Waveform Debug Suite</h3>

<p>
  <strong>Out-of-the-box full edition powered by <a href="https://github.com/HaroldZ32/VPlatform">VPlatform</a> and <a href="https://github.com/HaroldZ32/CI-VeriCore">CI-VeriCore</a> — built for large-scale digital IC &amp; FPGA engineering on CentOS 7.9+ and modern Linux.</strong>
</p>

<p>
  <a href="./README.md"><strong>English</strong></a> ·
  <a href="./README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-38BDF8?style=flat-square" alt="License: MIT"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/VPlatform-v0.1.1_(fe6afa7)-0284C7?style=flat-square" alt="VPlatform v0.1.1"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/CI--VeriCore-v0.1.2_(e66e3d1)-059669?style=flat-square" alt="CI-VeriCore v0.1.2"/></a>
  <a href="./docs/en/01-capabilities-and-workflows.md"><img src="https://img.shields.io/badge/RTL_Analysis-68_Rules_%2B_Auto--Formal-F59E0B?style=flat-square" alt="68 Rules + Auto-Formal"/></a>
  <a href="./docs/en/00-architecture-overview.md"><img src="https://img.shields.io/badge/IPC-Zero_TCP_Ports-8B5CF6?style=flat-square" alt="Zero-Port IPC"/></a>
  <a href="./docs/en/03-getting-started-and-deployment.md"><img src="https://img.shields.io/badge/Linux-CentOS_7.9%2B_x86__64-475569?style=flat-square" alt="Linux x86_64"/></a>
</p>

<p>
  <a href="#core-highlights">Highlights</a> •
  <a href="#architecture--full-flow-dataflow">Architecture</a> •
  <a href="#workbench--engine-modules">Modules</a> •
  <a href="#supported-external-enhancement-tools">Enhancement Tools</a> •
  <a href="#quick-start">Quick Start</a> •
  <a href="#documentation">Documentation</a>
</p>

</div>

---

<details>
<summary><strong>Table of Contents</strong></summary>

1. [Core Highlights](#core-highlights)
2. [Architecture & Full-Flow Dataflow](#architecture--full-flow-dataflow)
3. [Workbench & Engine Modules](#workbench--engine-modules)
4. [Supported External Enhancement Tools](#supported-external-enhancement-tools)
5. [Quick Start](#quick-start)
6. [Workspace Configuration & VEdit Shortcuts](#workspace-configuration--vedit-shortcuts)
7. [CLI Reference (`bin/veda`)](#cli-reference-binveda)
8. [Repository Layout](#repository-layout)
9. [Documentation](#documentation)
10. [Contributing](#contributing)
11. [License](#license)

</details>

---

## Core Highlights

**VEDA** delivers the complete **`VPlatform` + `CI-VeriCore`** engineering suite in a single ready-to-run package — taking digital IC / FPGA teams from RTL editing straight through incremental signoff, logic-cone tracing, bounded formal verification, and synchronized waveform debugging.

### 1. Hardware-Native `VEdit` Editor (Monaco + Signal Tracing + Multi-Encoding)
- **Offline Monaco + TextMate/Oniguruma HDL Highlighting**: Built-in Verilog & SystemVerilog grammars work offline out of the box, with conditional-compilation (`ifdef`/`ifndef`) inactive-code dimming driven by active project macros.
- **1-Click Signal Driver & Load Tracing**: Press `Alt+Shift+D` / `Alt+Shift+L` (or right-click any identifier) to trace direct signal drivers and loads across instantiated hierarchies (expanding up to 64 instances automatically).
- **Industrial Editing Ergonomics**: Split-pane editing, centralized plugin & `VEdit` preferences, rectangular column selection (`Shift+Alt+Drag`), multi-line cursors (`Shift+Alt+I`), in-buffer find/replace with full preview, customizable keyboard shortcuts, two-file side-by-side visual `Compare With...`, module-following `Problems` panel (`Ctrl+Shift+M`), exact CJK UTF-8/UTF-16 dual coordinates, and lossless multi-encoding (`Reopen as` / `Save as`) protection with external modification conflict detection.

### 2. Sub-Second Incremental RTL Lint & Native LSP 3.17 (`CI-VeriCore`)
- **Hybrid Rust + C++20 `libslang` v12.2 Core**: Full IEEE 1800-2023 SystemVerilog/Verilog elaboration combined with a built-in pure-Rust VHDL-2008 parser and **68 built-in L1–L4 rules** (style, bit-width, latches, multi-driver, cross-hierarchy combinational loops, clock/reset domains, FSM deadlocks, and bounds checks).
- **4-Tier Incremental Engine & Configurable Rule Profiles**: Tier 0 single-file checks, Tier 1 intra-module edit reuse, Tier 2 DAG interface propagation, and Tier 3 asynchronous formal jobs, plus configurable RTL rule profiles (`LINT_RTL`, `LINT_RTL_ENHANCED`, `LINT_FUNCTIONAL_RTL`) and background workspace analysis jobs keep IDE feedback responsive on thousand-file SoC trees.
- **Real-World SoC & SpyGlass Filelist Compatibility**:
  - Shares `.f` / `-F` filelists directly with commercial flows: binary, encrypted, or opaque IP sources gracefully emit `VC-L1-SOURCE-SKIPPED` so the rest of the chip continues elaborating, and **automatically recover full parent elaboration** the moment a cleartext stub is saved over that path.
  - Precompiles foundry Liberty `.lib` files into binary `.libdb` caches, parses SGDC / SDC clock/reset/constant/blackbox constraints, exports hierarchical `.vcilm` subsystem abstracts (preserving transitive feedthrough matrices and promoting Block waivers to Top), and compares findings against SpyGlass `moresimple.rpt`, SARIF, or CSV via `vericore-cli baseline-diff`.

### 3. Graph-RCA Signoff, Object-Level Waivers & On-Demand Logic-Cone Schematics
- **`ChipInsight` Signoff Workbench**: Virtualized table handling million-scale findings effortlessly, **Graph-RCA root-cause clustering** to collapse cascade noise into actionable root causes, `.vcw.toml` object-level waiver governance (add/remove/audit/Block-to-Top promotion), SARIF 2.1.0 export, and Top-scoped reachable Hierarchy tree.
- **On-Demand `Schematic` Canvas**: `elkjs` WebWorker layout + Canvas2D/`rbush` spatial indexing renders module block diagrams and fault logic cones instantly, with bidirectional jump to RTL source.
- **Sandbox-Verified `AI Fixer` & Intranet `FIM`**: Consumes root-cause clusters and logic cones to propose patches verified inside a sub-millisecond single-module sandbox before presenting visual Diff approval; built on zero-OpenSSL `ureq` + `rustls` for private enterprise LLM endpoints.

### 4. Tier-3 Auto-Formal & Three-Pane Synchronized Waveform Debugging
- **One-Click Auto-Formal with Counterexamples**: Invokes optional `yosys` (`yosys-slang` / `sby`) + `rIC3` / `btormc` / `bitwuzla` / `z3` to prove assertions, refute false combinational loops, and export VCD counterexamples directly to the failing cycle.
- **High-Speed `wellen` Waveform Engine + Three-Pane Back-Annotation**: Built-in pure-Rust `wellen` indexes GB-class VCD/FST/GHW dumps in under a second and streams `< 32 KB` viewport LOD binary frames over zero-port pipes. Dragging the waveform cursor **synchronously back-annotates live `0/1/X/Z` values onto both RTL source (`VEdit`) and schematic cones (`Schematic`)**; also supports external **Surfer WCP** sync and **`.fsdb`** traces via the included `veda-fsdb-bridge`.

### 5. Built-In Git + Visual 3-Way SVN Merge & Linear-Time RE2 Search
- **Industrial Git & Subversion (`VCS`)**: Async read/write-gated Git and SVN with selective commits, revision history inspection, historical diff comparison, alignment-slash visual diff, chunk-by-chunk copy/edit, and **3-column visual SVN conflict merging** (`Remote | Result | Local`, `From base`, `L+R` / `R+L`, `Keep edit`, `Save result`, `Mark resolved`) — with automatic patch-view fallback.
- **Multi-Target Workspace & RE2 Search**: Manage `lint`, `sim`, and custom targets with shared/per-target filelists, `$VAR` expansion, and library search paths in `vplatform.toml`; run linear-time RE2 project-wide search and validated atomic replacement.

### 6. Zero-Port Enterprise Linux Runtime (`CentOS 7.9+` Without Root or FUSE)
- **One Deliverable Across Legacy & Modern Linux**: Self-contained high-version private `glibc` loader (`ld-linux-x86-64.so.2` + runtime library closure) runs identically on **CentOS 7.9 (`glibc 2.17`, `kernel 3.10`, no root, no FUSE)** VNC farms, Rocky 8/9, and Ubuntu 22.04/24.04 — with **0 listening TCP ports** (anonymous pipes + `0700` Unix sockets + remote `ssh --stdio-mux` compute mode).
- **Dual Execution Environments (`PlatformBundledEnv` vs `HostCleanEnv`)**: Modern workbench daemons run on the private runtime while `HostCleanEnv` restores clean host `VP_ORIG_*` variables verbatim so the built-in `xterm.js` PTY terminal and host commercial tools (`VCS`, `Verdi`, `SpyGlass`, `Xcelium`, `LSF`) run with zero library conflicts.
- **Micro-Kernel Extensibility**: `Cordis` + `Dockview` architecture with LIFO `ctx.effect()` zero-leak hot-plug, multi-monitor popout windows, offline `.vpext` plugin SDK, and shared read-only NFS `$VPLATFORM_PLUGIN_PATH` discovery.

---

## Architecture & Full-Flow Dataflow

```mermaid
flowchart TB
    subgraph UI["VPlatform Micro-Kernel Workbench (Cordis + Dockview · 0 TCP Ports)"]
      VEDIT["VEdit (Monaco + TextMate)<br/>Signal Trace · Multi-Encoding · Compare"]
      CI["ChipInsight & Hierarchy<br/>Graph-RCA · .vcw.toml Waivers · SARIF"]
      SCH["Schematic (elkjs + Canvas2D)<br/>Module Blocks · Logic Cones"]
      WAVE["Waveform (wellen + WCP)<br/>VCD/FST/GHW · 3-Pane Value Back-Annotation"]
      VCS["Git / SVN 3-Way Merge · RE2 Search<br/>AI Fixer Sandbox · xterm.js PTY"]
    end

    subgraph HOST["vplatform-host (Pure Rust Supervisor · Dual Execution Environments)"]
      SUP["Process-Group Supervisor · Workspace .f/-F · vp-wave · vp-vcs · vp-search"]
    end

    subgraph ENGINE["CI-VeriCore Engine (Rust + libslang v12.2 · Unix Socket LSP 3.17 / JSON-RPC)"]
      DB["vericore-db Incremental Tier 0–3<br/>68 L1–L4 Rules · .libdb · SGDC · .vcilm · VHDL-2008"]
    end

    subgraph ENH["Mounted External Enhancement Tools"]
      FMT["Formatters<br/>verible-verilog-format · slang-format"]
      FORMAL["Tier-3 Auto-Formal<br/>yosys · yosys-slang · sby · rIC3 · btormc · bitwuzla · z3"]
      WAVEX["Waveform & VHDL Helpers<br/>surfer WCP · veda-fsdb-bridge · vericore-vhdl-worker · ghdl"]
      HOSTEDA["HostCleanEnv Enterprise Tools<br/>git · svn · ssh · fsdb2vcd · Verdi · SpyGlass · VCS · Xcelium · LSF"]
    end

    UI -- "Anonymous Pipes (JSON-RPC + Binary LOD)" --> HOST
    HOST -- "Unix Domain Socket (0700)" --> ENGINE
    ENGINE --> FMT
    ENGINE --> FORMAL
    ENGINE --> WAVEX
    HOST -- "SubprocessWaveBackend / WCP" --> WAVEX
    HOST -- "HostCleanEnv (VP_ORIG_* Restored)" --> HOSTEDA
```

---

## Workbench & Engine Modules

| Module | Powered By | Core Engineering Capability |
| :--- | :--- | :--- |
| **`VEdit`** | `VPlatform` (`plugin-vedit`) | Offline Monaco + TextMate SV/Verilog editing, `ifdef` dimming, multi-encoding, visual `Compare With...`, signal driver/load tracing (`Alt+Shift+D/L`), module-scoped `Problems` |
| **`CI-VeriCore`** | `CI-VeriCore` (`vericore-cli`) | 68-rule incremental Lint, native LSP 3.17, `.libdb`, SGDC/SDC, `.vcilm`, opaque IP auto-skip & stub recovery, `baseline-diff`, built-in VHDL-2008 parser, Tier-3 Auto-Formal |
| **`ChipInsight`** | `VPlatform` (`plugin-chipinsight`) | Million-finding virtualized dashboard, Graph-RCA root-cause folding, `.vcw.toml` waiver audit/promotion, SARIF 2.1.0 export, Top-scoped Hierarchy |
| **`Schematic`** | `VPlatform` (`plugin-schematic`) | `elkjs` WebWorker + Canvas2D/`rbush` module & cone-of-influence schematics with live cursor value annotation and bidirectional RTL jump |
| **`Waveform`** | `VPlatform` (`vp-wave` + `plugin-waveform`) | Pure-Rust `wellen` VCD/FST/GHW (`< 32 KB` LOD frames), Surfer WCP bridge, `.fsdb` sidecar (`veda-fsdb-bridge`), Formal counterexample jump & 3-pane back-annotation |
| **`VCS`** | `VPlatform` (`vp-vcs` + `plugin-vcs`) | Async Git + SVN status/log/diff, historical revision compare, 3-column visual SVN conflict merge (`Remote \| Result \| Local`) |
| **`Workspace` & `Search`** | `VPlatform` (`vp-workspace` + `vp-search`) | Multi-target `vplatform.toml`, `-f`/`-F`/`$VAR` filelists, library resolution, linear-time RE2 project search & verified atomic replace |
| **`Terminal` & `AI Fixer`** | `VPlatform` (`portable-pty`, `vp-fim`, `plugin-ai-fixer`) | Clean `HostCleanEnv` `xterm.js` PTY terminal for commercial EDA tools + zero-OpenSSL FIM completion & sandbox-verified AI patching |

---

## Supported External Enhancement Tools

All **16 optional external tools & runtime mounts** supported directly by `VPlatform` and `CI-VeriCore` are registered in [manifests/components.toml](./manifests/components.toml) and probed automatically by `./bin/veda doctor`:

| # | Tool | Binaries / Artifacts | Consumer | Capability Unlocked | Exec Env | Env / Mount Slot |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Electron Runtime** | `electron` (`v33.4.11`) | VPlatform | Zero-port portable Linux desktop GUI shell | `PlatformBundledEnv` | `tools/packs/electron` · `VPLATFORM_ELECTRON_BIN` |
| 2 | **libslang Frontend** | `slang` (`v12.2`) | CI-VeriCore | Offline SHA-256-pinned SV2023 compiler source cache & standalone `slang` CLI | `PlatformBundledEnv` | `tools/packs/slang` & `tools/packs/permissive/bin` · `VERICORE_SLANG_TARBALL` |
| 3 | **Verible Formatter** | `verible-verilog-format` | CI-VeriCore | Pipe-safe SystemVerilog/Verilog auto-formatting in LSP & VEdit | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 4 | **Slang Formatter** | `slang-format` | CI-VeriCore | Alternative IEEE 1800-2023 SystemVerilog formatter | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 5 | **Yosys & SMT-BMC** | `yosys`, `yosys-smtbmc` | CI-VeriCore | RTL -> BTOR2/SMT2 synthesis for Tier-3 Auto-Formal | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 6 | **Yosys-Slang Plugin** | `slang.so` (`read_slang`) | CI-VeriCore | Full SystemVerilog-2017/2023 frontend for Yosys formal flows | `PlatformBundledEnv` | `tools/packs/permissive/share/yosys/plugins` · `VERICORE_YOSYS_SLANG` |
| 7 | **SymbiYosys** | `sby` | CI-VeriCore | Standalone formal verification orchestrator | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 8 | **rIC3** | `rIC3`, `ric3` | CI-VeriCore | Primary Rust bit-level IC3/PDR hardware model checker | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 9 | **BtorMC** | `btormc` | CI-VeriCore | Word-level BTOR2 bounded model checker with VCD counterexamples | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 10 | **Bitwuzla** | `bitwuzla` | CI-VeriCore | Bit-vector & array SMT solver for Auto-Formal | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 11 | **Z3** | `z3` | CI-VeriCore | General SMT2 theorem prover backing `yosys-smtbmc` | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 12 | **External VHDL Worker** | `vericore-vhdl-worker`, `rust_hdl_worker` | CI-VeriCore | Optional external JSON VHDL analysis alongside built-in parser | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_VHDL_WORKER` |
| 13 | **SVN & OpenSSH** | `svn`, `ssh` | VPlatform | Visual SVN diff / 3-way merge & zero-port `--stdio-mux` remote SSH | `HostCleanEnv` | Host `PATH` |
| 14 | **Surfer WCP** | `surfer` | VPlatform | External WCP waveform viewer synchronized with workbench cursor | `HostCleanEnv` | `tools/packs/surfer/bin` · `VEDA_SURFER_BIN` |
| 15 | **GHDL & Host Git** | `ghdl`, `git` | CI-VeriCore / VPlatform | `ghdl -a` VHDL-2008 semantic check (bundled in Tools Pack) & host Git VCS panel | `HostCleanEnv` | `tools/packs/ghdl/bin` · `VERICORE_GHDL` / Host `PATH` |
| 16 | **Host Commercial EDA** | `fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub` | VPlatform / CI-VeriCore | `.fsdb` traces via `veda-fsdb-bridge`, SpyGlass `baseline-diff`, clean host terminal | `HostCleanEnv` | `tools/wrappers/veda-fsdb-bridge` · `VERDI_HOME` / `PATH` |

> Missing optional tools degrade gracefully without errors — core RTL editing, 68-rule Lint, Hierarchy, Graph-RCA, Waivers, Schematic, built-in `wellen` VCD/FST/GHW waveforms, and built-in VHDL-2008 parsing always work out of the box.

---

## Quick Start

### Option A: Run a Prebuilt Dual-Package Portable Distribution (Linux x86_64 · CentOS 7.9+ / Ubuntu / Rocky)

VEDA ships two standard `.tar.gz` drop-in archives verified by a single `SHA256SUMS` — unpackable natively with `tar -xzf` on CentOS 7.9+ with zero `zstd`, EPEL, or root privileges:
- **Core Portable Bundle (`veda-0.1.0-linux-x86_64.tar.gz`)**: `VPlatform` workbench + Electron desktop shell + private CentOS 7.9+ `glibc` runtime + `CI-VeriCore` (`vericore-cli` with `libslang v12.2`, 68 Lint rules) + `veda-fsdb-bridge`.
- **Enhancement Tools Overlay Pack (`veda-0.1.0-tools-linux-x86_64.tar.gz`)**: Extracts straight into the same `veda-0.1.0-linux-x86_64/` directory to unlock `verible-verilog-format`, `slang` CLI, `yosys` + `yosys-slang` (`slang.so`) + `yosys-smtbmc`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `ghdl` (VHDL-2008), and `surfer` with zero manual wiring.

```bash
sha256sum --check SHA256SUMS

# 1. Extract lightweight Core Portable Bundle (works natively on CentOS 7.9 tar 1.26)
tar -xzf veda-0.1.0-linux-x86_64.tar.gz

# 2. Optional (recommended): overlay the complete Enhancement Tools Pack into the same folder
tar -xzf veda-0.1.0-tools-linux-x86_64.tar.gz

cd veda-0.1.0-linux-x86_64
./veda --selfcheck
./veda --doctor-tools
./veda --workspace /path/to/rtl-project/vplatform.toml
# Or run batch CI-VeriCore signoff on CentOS 7.9+ via the bundled private runtime:
./veda vericore rule-list --format json
```

### Option B: Build & Assemble Dual Portable Bundles from Source Checkout

```bash
# 1. Clone with pinned VPlatform & CI-VeriCore dev submodules
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA

# 2. Check submodule sync & available enhancement tools
./bin/veda sync --check
./bin/veda doctor

# 3. Automatically download/build & smoke-test all open-source enhancement tools
./bin/veda fetch-tools --download

# 4. Assemble both Core + Enhancement Tools portable archives & SHA256SUMS in dist/
./bin/veda assemble --full
```

---

## Workspace Configuration & VEdit Shortcuts

Create `vplatform.toml` in your RTL project root (template in [configs/veda.example.toml](./configs/veda.example.toml)):

```toml
[project]
default_target = "lint"
filelists = ["rtl/chip.f"]

[targets.lint]
kind = "lint"
top_module = "soc_top"
filelists = ["rtl/lint_extra.f"]
lib_search_paths = ["libs/lint", "$PDK_ROOT/lib"]
lib_names = ["stdcells.lib", "sram.libdb"]

[targets.sim]
kind = "sim"
top_module = "tb_top"
filelists = ["tb/sim.f"]
lib_search_paths = ["libs/sim"]
lib_names = ["stdcells.v", "sram.sv"]
```

Key `VEdit` shortcuts:
- `F12` / `Shift+F12` / `Alt+←` / `Alt+→` — Go to definition, find references, navigate back/forward
- `Alt+Shift+D` / `Alt+Shift+L` — Trace signal drivers / loads across module hierarchy
- `Ctrl+Shift+M` / `F8` / `Shift+F8` — Open module-following `Problems` panel, jump next/previous diagnostic
- `Shift+Alt+Drag` / `Shift+Alt+I` — Column selection / append cursors to selected lines
- `Ctrl+F` / `Ctrl+H` / `Ctrl+Shift+U` — Find, replace with preview, open read-only Output logs

---

## CLI Reference (`bin/veda`)

| Command | Description |
| :--- | :--- |
| `./bin/veda doctor [--json]` | Checks `VPlatform` & `CI-VeriCore` submodules, `vericore-cli`, `veda-fsdb-bridge`, and all 16 enhancement tools |
| `./bin/veda sync [--check]` | Verifies or initializes pinned `VPlatform` and `CI-VeriCore` submodule commits |
| `eval "$(./bin/veda env)"` | Exports wired `VPLATFORM_VERICORE_BIN`, `VERICORE_*_DIR`, `VEDA_FSDB_BRIDGE_BIN`, and staged tool paths |
| `./bin/veda fetch-tools [opts]` | Downloads/builds all open-source enhancement tools (`--download`) or stages offline caches (`--scope`, `--from-dir`, `--offline-cache`) |
| `./bin/veda assemble [--dry-run\|--full\|--package-mode dual\|core\|all-in-one\|--headless]` | Builds & packages the relocatable CentOS 7.9+ Core + Enhancement Tools dual archives + `./veda` launcher + `SHA256SUMS` |
| `./bin/veda launch [args...]` | Launches the built VEDA workbench with mounted tool paths |
| `./bin/veda gates [--job <name>]` | Runs the local verification gate suite (`scripts/gates.sh`) |

---

## Repository Layout

```text
VEDA/
├── assets/logo/                 # VEDA SVG, PNG, and ICO brand icons
├── bin/veda                     # Turnkey suite CLI entrypoint
├── components/
│   ├── VPlatform/               # Git submodule: VPlatform v0.1.1 (fe6afa7)
│   └── CI-VeriCore/             # Git submodule: CI-VeriCore v0.1.2 (e66e3d1)
├── configs/
│   ├── veda.example.toml        # Example multi-target workspace configuration
│   └── profiles/                # Workbench profiles (rtl-dev, lint-signoff, sim-debug, headless-host)
├── docs/
│   ├── en/                      # English documentation
│   └── zh-CN/                   # Simplified Chinese documentation
├── manifests/
│   ├── versions.env             # Pinned submodule commits, SHA-256 checksums & tool versions
│   └── components.toml          # Catalog of core engines & 16 supported enhancement tools
├── scripts/                     # Brand generator, doctor, tool stager, bundle assembler & CI gates
├── tests/                       # Upstream contract parity, FSDB bridge JSON-RPC E2E & CLI tests
└── tools/
    ├── packs/                   # Local staging directory for optional offline tools (gitignored)
    └── wrappers/
        └── veda-fsdb-bridge     # Zero-port JSON-RPC 2.0 waveform bridge for .fsdb / .vcd
```

---

## Documentation

| Guide | English | 简体中文 |
| :--- | :--- | :--- |
| **System Architecture & Runtime** | [docs/en/00-architecture-overview.md](./docs/en/00-architecture-overview.md) | [docs/zh-CN/00-architecture-overview.md](./docs/zh-CN/00-architecture-overview.md) |
| **Core Capabilities & RTL Workflows** | [docs/en/01-capabilities-and-workflows.md](./docs/en/01-capabilities-and-workflows.md) | [docs/zh-CN/01-capabilities-and-workflows.md](./docs/zh-CN/01-capabilities-and-workflows.md) |
| **External Enhancement Tools** | [docs/en/02-toolchain-catalog-and-mounting.md](./docs/en/02-toolchain-catalog-and-mounting.md) | [docs/zh-CN/02-toolchain-catalog-and-mounting.md](./docs/zh-CN/02-toolchain-catalog-and-mounting.md) |
| **Quick Start & CentOS 7.9 Deployment** | [docs/en/03-getting-started-and-deployment.md](./docs/en/03-getting-started-and-deployment.md) | [docs/zh-CN/03-getting-started-and-deployment.md](./docs/zh-CN/03-getting-started-and-deployment.md) |
| **Portable Packaging & FSDB Bridge** | [docs/en/04-packaging-and-fsdb-bridge.md](./docs/en/04-packaging-and-fsdb-bridge.md) | [docs/zh-CN/04-packaging-and-fsdb-bridge.md](./docs/zh-CN/04-packaging-and-fsdb-bridge.md) |
| **Branching & Releasing** | [docs/en/RELEASING.md](./docs/en/RELEASING.md) | [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md) |
| **Contributor & Agent Guide** | [AGENT.md](./AGENT.md) · [CONTRIBUTING.md](./CONTRIBUTING.md) | [AGENT.zh-CN.md](./AGENT.zh-CN.md) · [CONTRIBUTING.zh-CN.md](./CONTRIBUTING.zh-CN.md) |

---

## Contributing

VEDA follows the `VPlatform` / `CI-VeriCore` PR workflow (`main` release line, `dev` integration line, short-lived `feat/*`/`fix/*`/`chore/*`/`docs/*` branches, Conventional Commits, `bash scripts/gates.sh --job all`). See [CONTRIBUTING.md](./CONTRIBUTING.md) and [CHANGELOG.md](./CHANGELOG.md).

---

## License

`VEDA` is licensed under the **[MIT License](./LICENSE)** (Copyright © 2026 Harold Zhao). Integrated components (`VPlatform`, `CI-VeriCore`) and external tools run as separate OS processes under their respective upstream licenses; see [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) for details.
