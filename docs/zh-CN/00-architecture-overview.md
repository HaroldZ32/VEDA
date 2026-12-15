# 00 · VEDA 总体系统集成架构

> [**English**](../en/00-architecture-overview.md) | [**简体中文**](./00-architecture-overview.md)  
> **关联文档**：[01 · 四级协议隔离与合规](./01-license-isolation-and-compliance.md) | [02 · 16 项工具挂载手册](./02-toolchain-catalog-and-mounting.md) | [03 · 快速上手与部署](./03-getting-started-and-deployment.md) | [04 · 装配与净室适配器](./04-integrator-packaging-and-wrappers.md)

---

## 1. 工程定位与核心职责

**VEDA** 是采用 **MIT 许可的开箱即用 EDA 集成器与发行版编排工程（Turnkey Integrator）**，负责将以下三层有机聚合：
1. **[`VPlatform`](../../components/VPlatform)**（`MIT`，`dev` @ `b52c9422ed26`，`v0.1.0`）—— 引擎中立 `Cordis` + `Dockview` 微内核工作台、零端口 `vplatform-host` Rust 宿主、10 个内置 UI/数据插件、MIT `vp-plugin-vericore` 适配层以及免 FUSE 高版本 Linux 私有运行时；
2. **[`CI-VeriCore`](../../components/CI-VeriCore)**（`LGPL-2.1-only`，`dev` @ `5162946ec36b`，`v0.1.1`）—— 无头增量 SystemVerilog / Verilog / VHDL-2008 RTL Lint（68 条规则）、原生 LSP 3.17、层次树、Graph-RCA、`.vcw.toml` Waiver、`.libdb`、`.vcilm` 与 Tier-3 Auto-Formal 引擎（`vericore-cli` / `vericore-daemon`）；
3. **全部 16 项真实第三方增强工具与运行时** —— 覆盖 `VPlatform` 与 `CI-VeriCore` 当前源码中已经真实实现调用接口的所有格式化工具、形式化前端与求解器、VHDL Worker、桌面运行时、版本控制/SSH、波形联动及商业宿主桥接。

`VEDA` 绝不侵入修改两个上游子模块，也不生造尚未落地的占位插件；它通过 Git 子模块精确锁定两者的最新 `dev` 提交，并将全部第三方工具挂载至上游既有的发现槽位，配合自动化装配与合规门禁实现开箱即用。

---

## 2. 零端口跨进程拓扑

`VPlatform`、`CI-VeriCore`、`veda-fsdb-bridge` 与所有可选第三方工具之间的全链路通信保持 **0 个监听 TCP 端口**：

```mermaid
sequenceDiagram
    participant User as 工程师 / ./veda 启动器
    participant Shell as VPlatform 微端（Electron / Tauri）
    participant Host as vplatform-host（Rust · PlatformBundledEnv）
    participant VC as CI-VeriCore 守护进程（LGPL-2.1 · Unix Socket）
    participant Pack as Tier A 工具包（Verible / Yosys / rIC3 / Z3）
    participant Clean as HostCleanEnv（git / svn / fsdb2vcd / VCS / Verdi）

    User->>Shell: 启动 ./veda --workspace /proj/vplatform.toml
    Note over User,Shell: 在设置 VP_RUNTIME_ROOT 前先将宿主干净环境快照至 VP_ORIG_*
    Shell->>Host: 匿名 OS 管道（stdin/stdout JSON-RPC + fd 3/4 二进制 LOD 流）
    Host->>VC: 拉起 vericore-cli daemon --socket /tmp/vplatform-$UID/*.sock（0700）
    VC->>Pack: 管道子进程（verible-verilog-format / yosys + rIC3 / bitwuzla / z3）
    Host->>Clean: 净化还原 HostCleanEnv（恢复 VP_ORIG_*，零 runtime/lib 泄漏）
```

- 关闭 `vplatform-host` 的 `stdin`（`EOF`）会在 `< 1s` 内向全部受管守护进程、波形桥接器、PTY 终端与任务进程组级联发送 `killpg`，并彻底清理 `0700` 私有 Unix Domain Socket 文件。
- 远程算力模式复用 `ssh -T -o BatchMode=yes -o ClearAllForwardings=yes ... vplatform-host serve --stdio-mux`，在共享计算集群上依然保持零开放端口。

---

## 3. 双执行环境隔离（`PlatformBundledEnv` vs `HostCleanEnv`）

芯片企业服务器集群往往同时存在老旧 **CentOS 7.9 x86_64（`glibc 2.17`、`kernel 3.10`、无 root、无 FUSE）** 与现代 Rocky 8/9、Ubuntu 22.04/24.04 节点。VEDA 完整继承 `VPlatform` 的双执行环境机制：

| 执行环境模式 | 动态链接器与库路径 | 适用对象 |
| :--- | :--- | :--- |
| **`PlatformBundledEnv`** | `$VP_RUNTIME_ROOT/ld-linux-x86-64.so.2 --library-path $VP_RUNTIME_ROOT/lib`（启用 `glibc.pthread.rseq=0`） | `vplatform-host`、`CI-VeriCore`（`vericore-cli`）、Tier A 现代原生增强工具（`verible-verilog-format`、`slang-format`、`yosys`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`） |
| **`HostCleanEnv`** | 原样恢复 `VP_ORIG_PATH`、`VP_ORIG_LD_LIBRARY_PATH`、`VP_ORIG_XDG_*`，彻底清除 `VP_RUNTIME_ROOT` 与 `VP_EXEC_*` | `plugin-terminal` 交互终端、宿主 `git`/`svn`/`ssh`、`ghdl`、`surfer`、调用宿主 `fsdb2vcd` 的 `tools/wrappers/veda-fsdb-bridge`，以及商业 EDA 工具链（`vcs`、`verdi`、`spyglass`、`xrun`、`bsub`） |

---

## 4. 统一工具发现优先级与挂载布局

`VPlatform`（`host/tool.resolve`）与 `CI-VeriCore`（`formatter.rs`、`formal/discovery.rs`、`vhdl/discovery.rs`）共同遵循严格的确定性解析优先级：

1. **显式 CLI / RPC 路径**（如 `--formatter`、`--yosys`、`config.binaryPath`）
2. **平台内置 / 同级 `<exe_dir>/bin/`**（在装配好的 `dist/veda-*/plugins/vp-plugin-vericore/bin/` 中）
3. **集成器 / 插件工具包槽**（`tools/packs/{vp-plugin-vericore,permissive,weak-copyleft}/bin/`）
4. **工程本地目录**（`.vericore/tools/bin`、`tools/bin`）
5. **宿主 `PATH`**
6. **环境变量兜底**（`VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER_DIR`、`VERICORE_YOSYS_DIR`、`VERICORE_YOSYS_SLANG`、`VERICORE_FORMAL_SOLVER_DIR`、`VERICORE_VHDL_WORKER`、`VERICORE_GHDL`、`VEDA_FSDB_BRIDGE_BIN`）

任何可选增强工具缺失时，仅在 `./bin/veda doctor` 汇报一行清晰状态并平稳降级，绝不影响核心 RTL 编辑与 L1–L3 静态签核。
