# 00 · VEDA System Architecture Overview

> [**English**](./00-architecture-overview.md) | [**简体中文**](../zh-CN/00-architecture-overview.md)  
> **Related**: [01 · License Isolation](./01-license-isolation-and-compliance.md) | [02 · Toolchain Catalog](./02-toolchain-catalog-and-mounting.md) | [03 · Deployment](./03-getting-started-and-deployment.md) | [04 · Packaging & Wrappers](./04-integrator-packaging-and-wrappers.md)

---

## 1. Mission & Positioning

**VEDA** is the **MIT-licensed Turnkey Integrator & Distribution Repository** that unifies:
1. **[`VPlatform`](../../components/VPlatform)** (`MIT`, `dev` @ `dc363fe453f8`, `v0.1.0`) — the engine-neutral `Cordis` + `Dockview` micro-kernel EDA plugin workbench, zero-port `vplatform-host` Rust supervisor, 10 built-in UI/data plugins, MIT `vp-plugin-vericore` adapter, and FUSE-free portable high-version Linux private runtime;
2. **[`CI-VeriCore`](../../components/CI-VeriCore)** (`LGPL-2.1-only`, `dev` @ `5162946ec36b`, `v0.1.1`) — the headless incremental SystemVerilog / Verilog / VHDL-2008 RTL Lint (68 rules), native LSP 3.17, hierarchy, Graph-RCA, `.vcw.toml` waiver, `.libdb`, `.vcilm`, and Tier-3 Auto-Formal engine (`vericore-cli` / `vericore-daemon`);
3. **16 Real Mounted Third-Party Enhancement Tools** — every formatter, formal synthesis frontend, formal solver, VHDL worker, runtime shell, SCM/SSH tool, waveform companion, and commercial host bridge that `VPlatform` and `CI-VeriCore` already invoke in code.

`VEDA` deliberately avoids mutating either upstream repository and avoids fabricating unreleased plugins; instead, it pins their `dev` commits as Git submodules, mounts their enhancement toolchains into exact upstream discovery slots, and automates packaging and compliance gates.

---

## 2. Zero-Port Process Topology

Every runtime interaction across `VPlatform`, `CI-VeriCore`, `veda-fsdb-bridge`, and optional third-party tools opens **0 listening TCP ports**:

```mermaid
sequenceDiagram
    participant User as Engineer / ./veda Launcher
    participant Shell as VPlatform Micro-Client (Electron / Tauri)
    participant Host as vplatform-host (Rust · PlatformBundledEnv)
    participant VC as CI-VeriCore Daemon (LGPL-2.1 · Unix Socket)
    participant Pack as Tier A Tool Pack (Verible / Yosys / rIC3 / Z3)
    participant Clean as HostCleanEnv (git / svn / fsdb2vcd / VCS / Verdi)

    User->>Shell: Launch ./veda --workspace /proj/vplatform.toml
    Note over User,Shell: Snapshots clean host env into VP_ORIG_* BEFORE setting VP_RUNTIME_ROOT
    Shell->>Host: Anonymous OS pipes (stdin/stdout JSON-RPC + fd 3/4 binary LOD)
    Host->>VC: Spawn vericore-cli daemon --socket /tmp/vplatform-$UID/*.sock (0700)
    VC->>Pack: Subprocess pipes (verible-verilog-format / yosys + rIC3 / bitwuzla / z3)
    Host->>Clean: Scrubbed HostCleanEnv (VP_ORIG_* restored; zero runtime/lib leakage)
```

- Closing `vplatform-host`'s `stdin` (`EOF`) cascades `killpg` across all supervised daemons, waveform bridges, PTY terminals, and task process groups within `< 1s` and cleans up all `0700` Unix Domain Socket files.
- Remote server compute mode uses `ssh -T -o BatchMode=yes -o ClearAllForwardings=yes ... vplatform-host serve --stdio-mux`, preserving zero open TCP ports on shared compute farms.

---

## 3. Dual Execution Environments (`PlatformBundledEnv` vs `HostCleanEnv`)

Enterprise IC server farms commonly run legacy **CentOS 7.9 x86_64 (`glibc 2.17`, `kernel 3.10`, no root, no FUSE)** alongside modern Rocky 8/9 and Ubuntu 22.04/24.04 nodes. VEDA inherits `VPlatform`'s dual execution boundary:

| Execution Mode | Dynamic Linker & Libraries | Intended Consumers |
| :--- | :--- | :--- |
| **`PlatformBundledEnv`** | `$VP_RUNTIME_ROOT/ld-linux-x86-64.so.2 --library-path $VP_RUNTIME_ROOT/lib` with `glibc.pthread.rseq=0` | `vplatform-host`, `CI-VeriCore` (`vericore-cli`), Tier A modern native tools (`verible-verilog-format`, `slang-format`, `yosys`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`) |
| **`HostCleanEnv`** | Restores `VP_ORIG_PATH`, `VP_ORIG_LD_LIBRARY_PATH`, `VP_ORIG_XDG_*` verbatim; unsets `VP_RUNTIME_ROOT` and `VP_EXEC_*` | `plugin-terminal` PTY shells, host `git`/`svn`/`ssh`, `ghdl`, `surfer`, `tools/wrappers/veda-fsdb-bridge` invoking host `fsdb2vcd`, and commercial EDA suites (`vcs`, `verdi`, `spyglass`, `xrun`, `bsub`) |

---

## 4. Unified Discovery Precedence & Mounting Layout

Both `VPlatform` (`host/tool.resolve`) and `CI-VeriCore` (`formatter.rs`, `formal/discovery.rs`, `vhdl/discovery.rs`) enforce the same deterministic resolution order:

1. **Explicit CLI / RPC path** (e.g., `--formatter`, `--yosys`, `config.binaryPath`)
2. **Platform-bundled / co-located `<exe_dir>/bin/`** (in assembled `dist/veda-*/plugins/vp-plugin-vericore/bin/`)
3. **Plugin / Integrator Tool Packs** (`tools/packs/{vp-plugin-vericore,permissive,weak-copyleft}/bin/`)
4. **Local Workspace Checkout** (`.vericore/tools/bin`, `tools/bin`)
5. **Host `PATH`**
6. **Environment Variables** (`VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER_DIR`, `VERICORE_YOSYS_DIR`, `VERICORE_YOSYS_SLANG`, `VERICORE_FORMAL_SOLVER_DIR`, `VERICORE_VHDL_WORKER`, `VERICORE_GHDL`, `VEDA_FSDB_BRIDGE_BIN`)

Missing optional enhancement tools report one concise row in `./bin/veda doctor` and degrade gracefully without affecting core RTL editing or L1–L3 static signoff.
