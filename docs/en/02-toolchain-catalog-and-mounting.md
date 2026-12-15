# 02 · External Enhancement Tools & Configuration

> [**English**](./02-toolchain-catalog-and-mounting.md) | [**简体中文**](../zh-CN/02-toolchain-catalog-and-mounting.md)  
> **Manifest Reference**: [`manifests/components.toml`](../../manifests/components.toml) & [`manifests/versions.env`](../../manifests/versions.env)

---

## 1. Core Engine Wiring (`CI-VeriCore` in `VPlatform`)

`VPlatform`'s `vp-plugin-vericore` adapter resolves `vericore-cli` through `host/tool.resolve`:
- **Environment override**: `VPLATFORM_VERICORE_BIN`
- **Bundled / pack relative path**: `plugins/vp-plugin-vericore/bin/vericore-cli` or `tools/packs/vp-plugin-vericore/bin/vericore-cli`
- **Daemon command**: `vericore-cli daemon --socket ${VP_SOCKET}` (`PlatformBundledEnv`)

In a source checkout, run `eval "$(./bin/veda env)"` to auto-export `VPLATFORM_VERICORE_BIN` whenever `vericore-cli` exists under `tools/packs/vp-plugin-vericore/bin/` or `components/CI-VeriCore/target/{release,debug}/`.

---

## 2. Offline Runtime & Compiler Frontend Caches

| Tool ID | Pinned Version & SHA-256 | Mount Slot | Env Vars | Upstream Hook |
| :--- | :--- | :--- | :--- | :--- |
| `electron-runtime` | `v33.4.11` (`212d431c...cee8a9`) | `tools/packs/electron/` | `VPLATFORM_ELECTRON_BIN`, `VPLATFORM_ELECTRON_DIR` | `components/VPlatform/packaging/runtime/stage-electron.sh` |
| `libslang-source` | `v12.2` (`29c8dee8...61b6ab`) | `tools/packs/slang/` | `VERICORE_SLANG_PREFIX`, `VERICORE_SLANG_TARBALL`, `VERICORE_SLANG_CACHE_DIR` | `components/CI-VeriCore/scripts/fetch-slang.sh` |

Auto-fetch and verify all open-source enhancement tools (Electron, `libslang` + `slang` CLI, Verible, OSS CAD Suite formal/synthesis/`ghdl`/`surfer` subset, and `rIC3`), or stage offline caches:
```bash
./bin/veda fetch-tools --download
# Air-gapped offline staging:
./bin/veda fetch-tools --scope pack --offline-cache /path/to/offline-cache
```

---

## 3. SystemVerilog Code Formatters (`CI-VeriCore` LSP & `VEdit`)

`components/CI-VeriCore/crates/vericore-lsp/src/formatter.rs` probes `["verible-verilog-format", "slang-format"]`:
- **`verible-format`**: Invokes `verible-verilog-format -` over pipe-safe stdin/stdout with timeout and broken-pipe protection.
- **`slang-format`**: Alternative IEEE 1800-2023 SystemVerilog formatter.
- **Mount directory**: `tools/packs/permissive/bin/` (automatically wired to `VERICORE_FORMATTER_DIR` by `./bin/veda env` and `./veda`).

---

## 4. Tier-3 Auto-Formal Synthesis & Solvers

`components/CI-VeriCore/crates/vericore-formal/src/discovery.rs` probes frontends (`["yosys", "sby"]` + `slang.so`) and solvers (`["rIC3", "ric3", "btormc", "bitwuzla", "yosys-smtbmc", "z3"]`):

| Tool ID | Binaries | Capability | Env Vars |
| :--- | :--- | :--- | :--- |
| `yosys` | `yosys`, `yosys-smtbmc` | RTL -> BTOR2/SMT2 synthesis & SMT-BMC driver | `VERICORE_YOSYS`, `VERICORE_YOSYS_DIR` |
| `yosys-slang` | `slang.so` | Full SV-2017/2023 `read_slang` frontend for Yosys | `VERICORE_YOSYS_SLANG` |
| `symbiyosys` | `sby` | Standalone formal orchestrator | `VERICORE_YOSYS`, `VERICORE_YOSYS_DIR` |
| `ric3` | `rIC3`, `ric3` | Highest-priority bit-level IC3/PDR hardware model checker | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `boolector` | `btormc` | Word-level BTOR2 bounded model checker with VCD traces | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `bitwuzla` | `bitwuzla` | Bit-vector & array SMT solver | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |
| `z3` | `z3` | General SMT2 theorem prover | `VERICORE_FORMAL_SOLVER`, `VERICORE_FORMAL_SOLVER_DIR` |

Auto-fetch & extract the formal/VHDL subset via `--download`, or stage from a local directory:
```bash
./bin/veda fetch-tools --download
# Or offline from a local binary directory:
./bin/veda fetch-tools --scope pack --from-dir /opt/oss-cad-suite/bin
```

---

## 5. Mixed-Language VHDL Enhancements

`CI-VeriCore`'s built-in pure-Rust VHDL-2008 parser is always enabled. Optional deeper checks can be added via:
- **`vericore-vhdl-worker`** (`vericore-vhdl-worker` / `rust_hdl_worker`): External JSON worker mounted in `tools/packs/permissive/bin/` (`VERICORE_VHDL_WORKER`).
- **`ghdl`**: Bundled directly inside the Enhancement Tools Overlay Pack (`tools/packs/ghdl/bin/ghdl` with precompiled IEEE VHDL-93/08 libraries in `tools/packs/oss-cad/lib/ghdl`) via `./bin/veda fetch-tools --download`, and also overridable via `VERICORE_GHDL`, `~/.veda/local-tools/bin`, or host `PATH`:
  ```bash
  ./bin/veda fetch-tools --scope local-vhdl --from-dir /opt/ghdl/bin
  ```

---

## 6. Version Control, Remote SSH, Waveform & Commercial Host Tools

- **Git & Subversion (`git`, `svn`)**: Invoked in `HostCleanEnv` by `VPlatform/crates/vp-vcs` with read/write gating for status, history, diff, and 3-column visual SVN conflict merging.
- **OpenSSH (`ssh`)**: Powers zero-port remote compute sessions (`vplatform-host serve --stdio-mux`).
- **Surfer (`surfer`)**: Optional external WCP waveform viewer synchronized with `plugin-waveform` (`VEDA_SURFER_BIN` / `tools/packs/surfer/bin`).
- **Host Commercial EDA (`fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub`)**:
  - Open **`.fsdb`** waveforms via `tools/wrappers/veda-fsdb-bridge` (invoking host `fsdb2vcd` inside `HostCleanEnv`).
  - Compare signoff findings against **SpyGlass** `moresimple.rpt` via `vericore-cli baseline-diff`.
  - Run **VCS / Verdi / Xcelium / LSF** directly inside the built-in `plugin-terminal` PTY with original host `VP_ORIG_*` paths restored.
