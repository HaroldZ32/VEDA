# 02 · Toolchain Catalog & Mounting Guide (All 16 Real Tools)

> [**English**](./02-toolchain-catalog-and-mounting.md) | [**简体中文**](../zh-CN/02-toolchain-catalog-and-mounting.md)  
> **Source of Truth**: [`manifests/components.toml`](../../manifests/components.toml) & [`manifests/versions.env`](../../manifests/versions.env)

---

## 1. Core Engine Mount (`CI-VeriCore` inside `VPlatform`)

`VPlatform`'s MIT adapter `components/VPlatform/plugins/vp-plugin-vericore/src/index.ts` resolves `vericore-cli` through `host/tool.resolve`:
- **Environment override**: `VPLATFORM_VERICORE_BIN`
- **Bundled / pack relative path**: `plugins/vp-plugin-vericore/bin/vericore-cli` or `tools/packs/vp-plugin-vericore/bin/vericore-cli`
- **Launch command**: `vericore-cli daemon --socket ${VP_SOCKET}` inside `PlatformBundledEnv`

In a developer checkout, run `eval "$(./bin/veda env)"` to export `VPLATFORM_VERICORE_BIN` automatically whenever `vericore-cli` exists in `tools/packs/vp-plugin-vericore/bin/` or `components/CI-VeriCore/target/{release,debug}/`.

---

## 2. Build & Desktop Runtime Caches (Tier A)

| Tool ID | Pinned Version & SHA-256 | Mount Slot | Env Vars | Upstream Source Hook |
| :--- | :--- | :--- | :--- | :--- |
| `electron-runtime` | `v33.4.11` (`212d431c...cee8a9`) | `tools/packs/electron/` | `VPLATFORM_ELECTRON_BIN`, `VPLATFORM_ELECTRON_DIR` | `components/VPlatform/packaging/runtime/stage-electron.sh` |
| `libslang-source` | `v12.2` (`29c8dee8...61b6ab`) | `tools/packs/slang/` | `VERICORE_SLANG_PREFIX`, `VERICORE_SLANG_TARBALL`, `VERICORE_SLANG_CACHE_DIR` | `components/CI-VeriCore/scripts/fetch-slang.sh` |

Stage both offline with SHA-256 verification:
```bash
./bin/veda fetch-tools --tier permissive --offline-cache /path/to/offline-cache
```

---

## 3. SystemVerilog Formatting Tools (Tier A — `CI-VeriCore` LSP)

`components/CI-VeriCore/crates/vericore-lsp/src/formatter.rs` probes `["verible-verilog-format", "slang-format"]` in order (`explicit > <exe_dir>/bin > local checkout > PATH > VERICORE_FORMATTER / VERICORE_FORMATTER_DIR`):
- **`verible-format`** (`Apache-2.0`): `verible-verilog-format` piped cleanly via stdin/stdout (`verible-verilog-format -`) with timeout and `EPIPE` resilience.
- **`slang-format`** (`MIT`): Alternative SV2023 formatter in the same discovery chain.
- **Mount slot**: `tools/packs/permissive/bin/` (automatically exported to `VERICORE_FORMATTER_DIR` by `bin/veda env` and the assembled `./veda` launcher).

---

## 4. Tier-3 Auto-Formal Synthesis & Solvers (Tier A — `CI-VeriCore` Formal)

`components/CI-VeriCore/crates/vericore-formal/src/discovery.rs` probes frontends (`["yosys", "sby"]`, plus `slang.so`) and solvers (`["rIC3", "ric3", "btormc", "bitwuzla", "yosys-smtbmc", "z3"]`):

| Tool ID | Binaries | Role | Env Vars |
| :--- | :--- | :--- | :--- |
| `yosys` | `yosys`, `yosys-smtbmc` | RTL -> BTOR2/SMT2 synthesis & SMT-BMC driver | `VERICORE_YOSYS`, `VERICORE_YOSYS_DIR` |
| `yosys-slang` | `slang.so` | Full SV-2017/2023 `read_slang` frontend for Yosys | `VERICORE_YOSYS_SLANG` |
| `symbiyosys` | `sby` | Standalone formal orchestrator | `VERICORE_YOSYS`, `VERICORE_YOSYS_DIR` |
| `ric3` | `rIC3`, `ric3` | Highest-priority bit-level IC3/PDR hardware model checker | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `boolector` | `btormc` | Word-level BTOR2 bounded model checker with VCD traces | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `bitwuzla` | `bitwuzla` | Bit-vector & array SMT solver | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `z3` | `z3` | General SMT2 theorem prover | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |

Mount from a local OSS CAD Suite or custom solver directory:
```bash
./bin/veda fetch-tools --tier permissive --from-dir /opt/oss-cad-suite/bin
```

---

## 5. Mixed-Language VHDL Workers (Tier A Permissive + Tier C GPL BYOT)

`components/CI-VeriCore/crates/vericore-vhdl/src/discovery.rs` always activates the built-in pure-Rust VHDL-2008 parser and optionally enhances it via:
- **`vericore-vhdl-worker`** (`MIT OR Apache-2.0`, Tier A): `vericore-vhdl-worker` or `rust_hdl_worker` mounted in `tools/packs/permissive/bin/` (`VERICORE_VHDL_WORKER`).
- **`ghdl`** (`GPL-2.0-or-later`, **Tier C BYOT**): Optional `ghdl -a` semantic checker invoked strictly in `HostCleanEnv` (`VERICORE_GHDL` or host `PATH`). Never bundled in default VEDA archives; opt-in locally via:
  ```bash
  ./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot --from-dir /opt/ghdl/bin
  ```

---

## 6. Version Control, Remote SSH, Waveform & Commercial EDA Bridges

- **`subversion-and-ssh`** (`Apache-2.0` / `BSD-2-Clause`, Tier A `HostCleanEnv`): Host `svn` used by `VPlatform/crates/vp-vcs` (read/write gated with scrubbed `LD_LIBRARY_PATH`), and host `ssh` used by `shells/{micro-client,tauri}` zero-port `--stdio-mux` remote sessions.
- **`ghdl-and-host-git`** (`GPL-2.0-only` for host `git`, Tier C `HostCleanEnv`): Host `git` CLI invoked by `VPlatform/crates/vp-vcs`; never bundled.
- **`surfer-wcp`** (`MPL-2.0`, Tier B `HostCleanEnv`): Optional external WCP waveform viewer synchronized with `VPlatform/packages/plugin-waveform/src/wcpBridge.ts` (`VEDA_SURFER_BIN` / `tools/packs/weak-copyleft/bin`).
- **`commercial-eda-host`** (`Proprietary`, Tier D `HostCleanEnv`):
  - **`.fsdb` waveforms**: Open via `VPlatform`'s `host/wave.registerBackend` pointing to `tools/wrappers/veda-fsdb-bridge`, which invokes host `fsdb2vcd` inside `HostCleanEnv`.
  - **SpyGlass signoff diff**: Run `vericore-cli baseline-diff --vericore-json ... --baseline moresimple.rpt`.
  - **VCS / Verdi / Xcelium / LSF**: Run directly inside `VPlatform`'s built-in `plugin-terminal` PTY with original host `VP_ORIG_*` environment variables restored verbatim.
