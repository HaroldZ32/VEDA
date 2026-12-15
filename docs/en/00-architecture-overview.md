# 00 · VEDA System Architecture & Runtime Design

> [**English**](./00-architecture-overview.md) | [**简体中文**](../zh-CN/00-architecture-overview.md)  
> **Related**: [01 · Core Capabilities & Workflows](./01-capabilities-and-workflows.md) | [02 · External Enhancement Tools](./02-toolchain-catalog-and-mounting.md) | [03 · Deployment](./03-getting-started-and-deployment.md) | [04 · Packaging & FSDB Bridge](./04-packaging-and-fsdb-bridge.md)

---

## 1. Suite Architecture

**VEDA** packages two tightly complementary core engines together with pre-wired external enhancement tool support into a single ready-to-run EDA suite:
1. **[`VPlatform`](../../components/VPlatform)** (`dev` @ `b52c9422ed26`, `v0.1.0`) — the `Cordis` + `Dockview` micro-kernel workbench (Monaco `VEdit`, `ChipInsight`, `Schematic`, `Waveform`, Git/SVN 3-way merge, RE2 `Search`, `xterm.js` `Terminal`, `AI Fixer`, `FIM`), zero-port `vplatform-host` Rust supervisor, and FUSE-free portable high-version Linux private runtime.
2. **[`CI-VeriCore`](../../components/CI-VeriCore)** (`dev` @ `5162946ec36b`, `v0.1.1`) — the Rust + C++20 `libslang` v12.2 incremental RTL Lint (68 rules), native LSP 3.17, hierarchy, Graph-RCA, `.vcw.toml` waiver, `.libdb`, `.vcilm`, VHDL-2008, and Tier-3 Auto-Formal engine (`vericore-cli` / `vericore-daemon`).

Keeping UI rendering (`Cordis` + `Dockview` TypeScript) decoupled from heavy data computation (Rust `vplatform-host` + `CI-VeriCore` daemon + `wellen` waveform engine) prevents V8 heap exhaustion on million-instance SoCs and GB-scale waveforms.

---

## 2. Zero-Port Process Topology

Every runtime link across the desktop shell, Rust host, `CI-VeriCore` daemon, waveform bridges, and external tools opens **0 listening TCP ports**:

```mermaid
sequenceDiagram
    participant User as Engineer / ./veda Launcher
    participant Shell as VPlatform Micro-Client (Electron / Tauri)
    participant Host as vplatform-host (Rust · PlatformBundledEnv)
    participant VC as CI-VeriCore Daemon (Unix Socket · LSP 3.17 / RPC)
    participant Pack as Enhancement Tools (Verible / Yosys / rIC3 / Z3)
    participant Clean as HostCleanEnv (git / svn / fsdb2vcd / VCS / Verdi)

    User->>Shell: Launch ./veda --workspace /proj/vplatform.toml
    Note over User,Shell: Snapshots clean host env into VP_ORIG_* BEFORE setting VP_RUNTIME_ROOT
    Shell->>Host: Anonymous OS pipes (stdin/stdout JSON-RPC + fd 3/4 binary LOD)
    Host->>VC: Spawn vericore-cli daemon --socket /tmp/vplatform-$UID/*.sock (0700)
    VC->>Pack: Subprocess pipes (verible-verilog-format / yosys + rIC3 / bitwuzla / z3)
    Host->>Clean: Scrubbed HostCleanEnv (VP_ORIG_* restored; zero runtime/lib leakage)
```

- Closing `vplatform-host`'s `stdin` (`EOF`) terminates all supervised daemons, waveform bridges, PTY terminals, and task process groups via `killpg` within `< 1s` and cleans up `0700` Unix Domain Sockets.
- Remote server compute mode connects via `ssh -T -o BatchMode=yes -o ClearAllForwardings=yes ... vplatform-host serve --stdio-mux` with zero open TCP ports.

---

## 3. Dual Execution Environments (`PlatformBundledEnv` vs `HostCleanEnv`)

VEDA runs one identical Linux x86_64 deliverable across legacy **CentOS 7.9 (`glibc 2.17`, `kernel 3.10`, no root, no FUSE)** VNC farms and modern Rocky 8/9 or Ubuntu 22.04/24.04 workstations:

| Execution Mode | Runtime Loader & Libraries | Consumers |
| :--- | :--- | :--- |
| **`PlatformBundledEnv`** | `$VP_RUNTIME_ROOT/ld-linux-x86-64.so.2 --library-path $VP_RUNTIME_ROOT/lib` (`glibc.pthread.rseq=0`) | `vplatform-host`, `CI-VeriCore` (`vericore-cli`), modern native enhancement tools (`verible-verilog-format`, `slang-format`, `yosys`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`) |
| **`HostCleanEnv`** | Restores `VP_ORIG_PATH`, `VP_ORIG_LD_LIBRARY_PATH`, `VP_ORIG_XDG_*` verbatim; clears `VP_RUNTIME_ROOT` and `VP_EXEC_*` | `plugin-terminal` PTY shells, host `git`/`svn`/`ssh`, `ghdl`, `surfer`, `tools/wrappers/veda-fsdb-bridge` invoking host `fsdb2vcd`, and commercial EDA suites (`vcs`, `verdi`, `spyglass`, `xrun`, `bsub`) |

---

## 4. Tool Discovery Order

Both `VPlatform` (`host/tool.resolve`) and `CI-VeriCore` (`formatter.rs`, `formal/discovery.rs`, `vhdl/discovery.rs`) resolve optional binaries in strict precedence:

1. **Explicit CLI / RPC path** (`--formatter`, `--yosys`, `config.binaryPath`)
2. **Bundled / co-located `<exe_dir>/bin/`** (inside assembled `dist/veda-*/plugins/vp-plugin-vericore/bin/`)
3. **Staged Tool Packs** (`tools/packs/{vp-plugin-vericore,permissive,surfer}/bin/`)
4. **Workspace Local Checkout** (`.vericore/tools/bin`, `tools/bin`)
5. **Host `PATH`**
6. **Environment Variables** (`VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER_DIR`, `VERICORE_YOSYS_DIR`, `VERICORE_YOSYS_SLANG`, `VERICORE_FORMAL_SOLVER_DIR`, `VERICORE_VHDL_WORKER`, `VERICORE_GHDL`, `VEDA_FSDB_BRIDGE_BIN`)

Missing optional tools report one concise line in `./bin/veda doctor` and degrade gracefully without affecting core RTL editing or L1–L3 static signoff.
