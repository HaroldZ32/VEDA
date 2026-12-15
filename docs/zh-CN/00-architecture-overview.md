# 00 · VEDA 系统架构与双环境运行时

> [**English**](../en/00-architecture-overview.md) | [**简体中文**](./00-architecture-overview.md)  
> **关联文档**：[01 · 核心能力与研发闭环](./01-capabilities-and-workflows.md) | [02 · 外部增强工具](./02-toolchain-catalog-and-mounting.md) | [03 · 快速上手与部署](./03-getting-started-and-deployment.md) | [04 · 便携打包与 FSDB 桥接](./04-packaging-and-fsdb-bridge.md)

---

## 1. 套件总体架构

**VEDA** 将两套高度互补的核心工程软件与配套增强工具链打包为开箱即用的完整套件：
1. **[`VPlatform`](../../components/VPlatform)**（`dev` @ `b52c9422ed26`，`v0.1.0`）—— 基于 `Cordis` + `Dockview` 的微内核工作台（Monaco `VEdit`、`ChipInsight`、`Schematic`、`Waveform`、Git/SVN 三方合并、RE2 `Search`、`xterm.js` `Terminal`、`AI Fixer`、`FIM`）、零端口 `vplatform-host` Rust 宿主监管器与免 FUSE 高版本 Linux 私有运行时。
2. **[`CI-VeriCore`](../../components/CI-VeriCore)**（`dev` @ `5162946ec36b`，`v0.1.1`）—— Rust + C++20 `libslang` v12.2 增量 RTL Lint（68 条规则）、原生 LSP 3.17、层次树、Graph-RCA、`.vcw.toml` Waiver、`.libdb`、`.vcilm`、VHDL-2008 与 Tier-3 Auto-Formal 引擎（`vericore-cli` / `vericore-daemon`）。

通过 UI 编排平面（TypeScript）与数据计算平面（纯 Rust 宿主 + `CI-VeriCore` 守护进程 + `wellen` 波形数据面）的物理分离，在千万门级 SoC 与数十 GB 波形场景下杜绝 V8 内存膨胀与界面卡顿。

---

## 2. 零端口跨进程拓扑

桌面微端、Rust 宿主、`CI-VeriCore` 守护进程、波形桥接器与外部工具之间保持 **0 个监听 TCP 端口**：

```mermaid
sequenceDiagram
    participant User as 工程师 / ./veda 启动器
    participant Shell as VPlatform 微端（Electron / Tauri）
    participant Host as vplatform-host（Rust · PlatformBundledEnv）
    participant VC as CI-VeriCore 守护进程（Unix Socket · LSP 3.17 / RPC）
    participant Pack as 外部增强工具（Verible / Yosys / rIC3 / Z3）
    participant Clean as HostCleanEnv（git / svn / fsdb2vcd / VCS / Verdi）

    User->>Shell: 启动 ./veda --workspace /proj/vplatform.toml
    Note over User,Shell: 在设置 VP_RUNTIME_ROOT 前先将宿主环境快照至 VP_ORIG_*
    Shell->>Host: 匿名 OS 管道（stdin/stdout JSON-RPC + fd 3/4 二进制 LOD 帧）
    Host->>VC: 拉起 vericore-cli daemon --socket /tmp/vplatform-$UID/*.sock（0700）
    VC->>Pack: 管道子进程（verible-verilog-format / yosys + rIC3 / bitwuzla / z3）
    Host->>Clean: 净化还原 HostCleanEnv（恢复 VP_ORIG_*，零动态库污染）
```

- 关闭 `vplatform-host` 的 `stdin`（`EOF`）会在 `< 1s` 内向全部受管守护进程、波形桥、PTY 终端与任务进程组级联发送 `killpg`，并清理 `0700` Unix Domain Socket 文件。
- 远程算力模式复用 `ssh -T -o BatchMode=yes -o ClearAllForwardings=yes ... vplatform-host serve --stdio-mux`，在共享计算集群上依然保持零开放端口。

---

## 3. 双执行环境设计（`PlatformBundledEnv` vs `HostCleanEnv`）

VEDA 使用同一份 Linux x86_64 交付物兼容老旧 **CentOS 7.9（`glibc 2.17`、`kernel 3.10`、免 root、免 FUSE）** VNC 集群以及现代 Rocky 8/9、Ubuntu 22.04/24.04 工作站：

| 执行环境模式 | 加载器与库路径 | 适用对象 |
| :--- | :--- | :--- |
| **`PlatformBundledEnv`** | `$VP_RUNTIME_ROOT/ld-linux-x86-64.so.2 --library-path $VP_RUNTIME_ROOT/lib`（`glibc.pthread.rseq=0`） | `vplatform-host`、`CI-VeriCore`（`vericore-cli`）、现代原生增强工具（`verible-verilog-format`、`slang-format`、`yosys`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`） |
| **`HostCleanEnv`** | 原样恢复 `VP_ORIG_PATH`、`VP_ORIG_LD_LIBRARY_PATH`、`VP_ORIG_XDG_*`，清除 `VP_RUNTIME_ROOT` 与 `VP_EXEC_*` | `plugin-terminal` 终端、宿主 `git`/`svn`/`ssh`、`ghdl`、`surfer`、调用宿主 `fsdb2vcd` 的 `tools/wrappers/veda-fsdb-bridge`，以及商业 EDA 工具链（`vcs`、`verdi`、`spyglass`、`xrun`、`bsub`） |

---

## 4. 工具发现优先级

`VPlatform`（`host/tool.resolve`）与 `CI-VeriCore`（`formatter.rs`、`formal/discovery.rs`、`vhdl/discovery.rs`）共同遵循严格的确定性发现顺序：

1. **显式 CLI / RPC 路径**（`--formatter`、`--yosys`、`config.binaryPath`）
2. **随包 / 同级 `<exe_dir>/bin/`**（已装配的 `dist/veda-*/plugins/vp-plugin-vericore/bin/`）
3. **本地工具包目录**（`tools/packs/{vp-plugin-vericore,permissive,surfer}/bin/`）
4. **工程本地工具目录**（`.vericore/tools/bin`、`tools/bin`）
5. **宿主 `PATH`**
6. **环境变量兜底**（`VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER_DIR`、`VERICORE_YOSYS_DIR`、`VERICORE_YOSYS_SLANG`、`VERICORE_FORMAL_SOLVER_DIR`、`VERICORE_VHDL_WORKER`、`VERICORE_GHDL`、`VEDA_FSDB_BRIDGE_BIN`）

任何可选增强工具缺失时仅在 `./bin/veda doctor` 汇报一行清晰状态并平稳降级，不影响核心 RTL 编码与 L1–L3 静态签核。
