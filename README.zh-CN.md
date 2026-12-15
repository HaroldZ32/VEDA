<div align="center">

<a href="./assets/logo/veda-icon.svg">
  <img src="./assets/logo/veda-banner.svg" alt="VEDA — 开箱即用的数字前端 RTL 研发、增量签核、形式化与波形联调套件" width="920"/>
</a>

<h3>开箱即用的数字前端 RTL 研发、增量签核、自动形式化与波形联调套件</h3>

<p>
  <strong>由 <a href="https://github.com/HaroldZ32/VPlatform">VPlatform</a> 与 <a href="https://github.com/HaroldZ32/CI-VeriCore">CI-VeriCore</a> 驱动的完整版 EDA 工作台 —— 面向千级文件 SoC / FPGA 研发，一套交付物通吃 CentOS 7.9+ 与现代 Linux。</strong>
</p>

<p>
  <a href="./README.md"><strong>English</strong></a> ·
  <a href="./README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-38BDF8?style=flat-square" alt="License: MIT"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/VPlatform-v0.1.1_(fe6afa7)-0284C7?style=flat-square" alt="VPlatform v0.1.1"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/CI--VeriCore-v0.1.2_(e66e3d1)-059669?style=flat-square" alt="CI-VeriCore v0.1.2"/></a>
  <a href="./docs/zh-CN/01-capabilities-and-workflows.md"><img src="https://img.shields.io/badge/RTL_Analysis-68_Rules_%2B_Auto--Formal-F59E0B?style=flat-square" alt="68 条规则 + Auto-Formal"/></a>
  <a href="./docs/zh-CN/00-architecture-overview.md"><img src="https://img.shields.io/badge/IPC-Zero_TCP_Ports-8B5CF6?style=flat-square" alt="零端口 IPC"/></a>
  <a href="./docs/zh-CN/03-getting-started-and-deployment.md"><img src="https://img.shields.io/badge/Linux-CentOS_7.9%2B_x86__64-475569?style=flat-square" alt="Linux x86_64"/></a>
</p>

<p>
  <a href="#核心优势与工具亮点">核心优势</a> •
  <a href="#系统架构与全流程数据流">系统架构</a> •
  <a href="#工作台与分析引擎模块">核心模块</a> •
  <a href="#支持的外部增强工具">增强工具</a> •
  <a href="#快速开始">快速开始</a> •
  <a href="#文档导航">文档导航</a>
</p>

</div>

---

<details>
<summary><strong>目录导航（Table of Contents）</strong></summary>

1. [核心优势与工具亮点](#核心优势与工具亮点)
2. [系统架构与全流程数据流](#系统架构与全流程数据流)
3. [工作台与分析引擎模块](#工作台与分析引擎模块)
4. [支持的外部增强工具](#支持的外部增强工具)
5. [快速开始](#快速开始)
6. [工程配置与 VEdit 常用快捷键](#工程配置与-vedit-常用快捷键)
7. [命令行参考（`bin/veda`）](#命令行参考binveda)
8. [目录结构](#目录结构)
9. [文档导航](#文档导航)
10. [参与贡献](#参与贡献)
11. [许可协议](#许可协议)

</details>

---

## 核心优势与工具亮点

**VEDA** 是面向数字 IC / FPGA 工程师的开箱即用完整版套件，将 **`VPlatform`** 现代微内核工作台与 **`CI-VeriCore`** 高性能增量分析引擎打通为统一界面，覆盖 RTL 编码、实时 Lint 签核、信号与逻辑锥追踪、自动形式化验证、三窗波形反标与团队版本协作全链路。

### 1. 硬件原生 `VEdit` 编辑器（Monaco + 跨层信号追踪 + 多编码保护）
- **离线 Monaco + TextMate / Oniguruma 语法高亮**：随包内嵌完整 Verilog / SystemVerilog 语法规则，支持结合当前工程宏与本地定义自动灰化未生效条件编译分支（`ifdef` / `ifndef`）。
- **一键追踪信号驱动与负载**：快捷键 `Alt+Shift+D` / `Alt+Shift+L`（或右键标识符）直接沿引擎连通图追踪信号驱动源与负载端（自动跨例化展开最多 64 个实例并高亮定位）。
- **面向芯片工程师的极致手感**：支持编辑器分屏、统一插件与 `VEdit` 偏好设置、列块选择（`Shift+Alt+拖动`）、多行行尾光标（`Shift+Alt+I`）、带全量预览的缓冲区查找替换、自定义快捷键、任意双文件可视对比（`Compare With...`）、跟随光标所在模块的 `Problems` 面板（`Ctrl+Shift+M`）、中英文混排 UTF-8/UTF-16 零偏移双坐标，以及带外部修改冲突检测的多编码无损读写（`Reopen as` / `Save as`）。

### 2. 亚秒级增量 RTL Lint 与原生 LSP 3.17（`CI-VeriCore`）
- **Rust + C++20 `libslang` v12.2 混合内核**：支持 IEEE 1800-2023 SystemVerilog / Verilog 与内置纯 Rust VHDL-2008 解析，内置 **68 条 L1–L4 规则**（代码风格、位宽匹配、锁存器、多驱动、跨层次组合环、时钟复位域、FSM 死锁与越界检查）。
- **四层增量分析引擎（Tier 0–3）与可配置规则集**：Tier 0 单文件秒检、Tier 1 模块内增量复用、Tier 2 依赖 DAG 接口传播、Tier 3 异步形式化任务，并支持 `LINT_RTL` / `LINT_RTL_ENHANCED` / `LINT_FUNCTIONAL_RTL` 可配置规则集与后台工程分析任务，在千级文件 SoC 工程下依然保持流畅 IDE 响应。
- **真正贴合大规模 SoC 与商业流程实战**：
  - **直接共用 SpyGlass `.f` / `-F` filelist**：遇到二进制、非法 UTF-8 或加密 IP 源码自动触发 `VC-L1-SOURCE-SKIPPED` 告警并继续分析全芯片其余 RTL；在编辑器保存同路径明文 Stub 后**自动重新展开父模块并清除失效告警**。
  - **工艺库、约束与层次化签核**：支持将 Foundry Liberty `.lib` 预编译为高性能二进制 `.libdb`；解析 SGDC / SDC 时钟、复位、常量模式与黑盒声明；支持 `.vcilm` 子系统抽象导出与顶层集成（保留位级穿透矩阵并自动晋升 Block → Top Waiver）；支持 `vericore-cli baseline-diff` 与 SpyGlass `moresimple.rpt`、SARIF 或 CSV 报告差分对拍。

### 3. Graph-RCA 根因聚类、对象级 Waiver 与按需逻辑锥原理图
- **`ChipInsight` 签核看板**：百万级虚拟滚动违例表流畅浏览，**Graph-RCA 根因聚类**将级联告警折叠为可定位根因，支持 `.vcw.toml` 对象级 Waiver 审批/失效审计/晋升、SARIF 2.1.0 导出及按指定 Top 过滤的可达层次树。
- **按需 `Schematic` 逻辑锥原理图**：`elkjs` WebWorker 自动布局 + Canvas2D / `rbush` 空间索引，即时绘制模块框图与故障逻辑锥，并与 RTL 源码双向点击跳转。
- **沙盒闭环 `AI Fixer` 与内网 `FIM`**：消费根因簇与逻辑锥生成修复补丁，先经单模块亚毫秒沙盒校验再呈现可视化 Diff 审批；底层基于零 OpenSSL 的 `ureq` + `rustls`，原生适配企业内网私有大模型接口。

### 4. Tier-3 自动形式化与三窗同步波形调试
- **一键自动形式化与反例定格**：按需驱动 `yosys`（`yosys-slang` / `sby`）+ `rIC3` / `btormc` / `bitwuzla` / `z3` 执行 L4 有界检查、排除伪组合环并自动导出 VCD 反例，一键定格至触发失败的仿真拍。
- **极速 `wellen` 波形引擎 + 三窗信号值反标**：内置纯 Rust `wellen` 亚秒级索引 GB 级 VCD / FST / GHW 波形，通过零端口二进制通道流式传输 `< 32 KB` 视口 LOD 帧。拖动波形游标时，**同步将当前拍的 `0/1/X/Z` 真实信号值实时反标到 RTL 源码（`VEdit`）与原理图（`Schematic`）**；同时兼容外部 **Surfer WCP** 联动，并内置 `veda-fsdb-bridge` 无缝对接宿主 **`.fsdb`** 波形。

### 5. 内置 Git + 可视化 SVN 三方合并与线性时间 RE2 搜索
- **工业级 Git & Subversion（`VCS`）**：读写分离白名单闸门保护的异步 Git / SVN 面板，支持选择性提交与版本历史浏览、历史版本对比、对齐斜线视觉 Diff、按块双向复制编辑，以及 **三栏可视化 SVN 冲突合并**（远端 | 结果 | 本机，支持 `From base`、`L+R` / `R+L`、`Keep edit`、`Save result`、`Mark resolved`），无编辑器时自动降级保留补丁视图。
- **多 Target 工程与 RE2 全局搜索**：在 `vplatform.toml` 统一管理 `lint`、`sim` 等多套 Target、共享/专属 `.f` 与库搜索路径（主题/字号/VNC Crisp 随个人工作台自动持久化）；内置线性复杂度 RE2 全工程搜索与校验原子替换。

### 6. 零端口高兼容 Linux 便携运行时（免 root / 免 FUSE 直跑 CentOS 7.9+）
- **一套交付物通吃新老集群**：内建高版本私有 `glibc` 动态加载器（`ld-linux-x86-64.so.2` + 运行时库闭包），免 root、免 FUSE 直接运行在 **CentOS 7.9（`glibc 2.17`、`kernel 3.10`）** VNC 服务器、Rocky 8/9 及 Ubuntu 22.04/24.04；全链路 **0 监听 TCP 端口**（本地匿名管道 + `0700` Unix Socket + 远程 `ssh --stdio-mux` 算力模式）。
- **双环境精准切换（`PlatformBundledEnv` vs `HostCleanEnv`）**：现代工作台引擎运行在私有高版本运行时中，而内置 `xterm.js` PTY 终端与宿主商业 EDA 工具（`VCS`、`Verdi`、`SpyGlass`、`Xcelium`、`LSF`）在完整还原 `VP_ORIG_*` 的纯净宿主环境中运行，零动态库冲突。
- **微内核插件生态**：基于 `Cordis` + `Dockview`，支持 LIFO `ctx.effect()` 零泄漏热卸载、多显示器弹窗（Popout）、离线 `.vpext` 插件 SDK 以及企业只读共享 NFS `$VPLATFORM_PLUGIN_PATH` 团队级零配置投递。

---

## 系统架构与全流程数据流

```mermaid
flowchart TB
    subgraph UI["VPlatform 微内核工作台（Cordis + Dockview · 0 监听端口）"]
      VEDIT["VEdit（Monaco + TextMate）<br/>信号驱动负载追踪 · 多编码 · 双文件对比"]
      CI["ChipInsight & 层次树<br/>Graph-RCA · .vcw.toml Waiver · SARIF"]
      SCH["Schematic（elkjs + Canvas2D）<br/>模块框图 · 故障逻辑锥"]
      WAVE["Waveform（wellen + WCP）<br/>VCD/FST/GHW · 三窗实时值反标"]
      VCS["Git / SVN 三方合并 · RE2 搜索<br/>AI Fixer 沙盒 · xterm.js 终端"]
    end

    subgraph HOST["vplatform-host（纯 Rust 宿主监管器 · 双执行环境）"]
      SUP["进程组监管 · .f/-F 工程解析 · vp-wave · vp-vcs · vp-search"]
    end

    subgraph ENGINE["CI-VeriCore 引擎（Rust + libslang v12.2 · Unix Socket LSP 3.17 / JSON-RPC）"]
      DB["vericore-db 增量 Tier 0–3<br/>68 条 L1–L4 规则 · .libdb · SGDC · .vcilm · VHDL-2008"]
    end

    subgraph ENH["外部可选增强工具挂载"]
      FMT["代码格式化<br/>verible-verilog-format · slang-format"]
      FORMAL["Tier-3 自动形式化<br/>yosys · yosys-slang · sby · rIC3 · btormc · bitwuzla · z3"]
      WAVEX["波形与 VHDL 扩展<br/>surfer WCP · veda-fsdb-bridge · vericore-vhdl-worker · ghdl"]
      HOSTEDA["HostCleanEnv 宿主工具<br/>git · svn · ssh · fsdb2vcd · Verdi · SpyGlass · VCS · Xcelium · LSF"]
    end

    UI -- "匿名管道（JSON-RPC + 二进制 LOD 帧）" --> HOST
    HOST -- "Unix Domain Socket（0700）" --> ENGINE
    ENGINE --> FMT
    ENGINE --> FORMAL
    ENGINE --> WAVEX
    HOST -- "SubprocessWaveBackend / WCP" --> WAVEX
    HOST -- "HostCleanEnv（完整还原 VP_ORIG_*）" --> HOSTEDA
```

---

## 工作台与分析引擎模块

| 模块 | 底层支撑 | 核心工程能力 |
| :--- | :--- | :--- |
| **`VEdit`** | `VPlatform`（`plugin-vedit`） | 离线 Monaco + TextMate SV/Verilog 编辑、`ifdef` 灰化、多编码读写、双文件 `Compare With...`、信号驱动/负载追踪（`Alt+Shift+D/L`）、模块级 `Problems` |
| **`CI-VeriCore`** | `CI-VeriCore`（`vericore-cli`） | 68 条增量 Lint 规则、原生 LSP 3.17、`.libdb`、SGDC/SDC、`.vcilm`、加密 IP 跳过与明文 Stub 热恢复、`baseline-diff`、内置 VHDL-2008 解析与 Tier-3 Auto-Formal |
| **`ChipInsight`** | `VPlatform`（`plugin-chipinsight`） | 百万级虚拟违例看板、Graph-RCA 根因聚类、`.vcw.toml` Waiver 治理与晋升、SARIF 2.1.0 导出、按 Top 过滤的可达层次树 |
| **`Schematic`** | `VPlatform`（`plugin-schematic`） | `elkjs` WebWorker + Canvas2D/`rbush` 模块框图与逻辑锥原理图，支持游标值反标与双向源码跳转 |
| **`Waveform`** | `VPlatform`（`vp-wave` + `plugin-waveform`） | 纯 Rust `wellen` VCD/FST/GHW 引擎（`< 32 KB` LOD 帧）、Surfer WCP 桥、`.fsdb` 桥（`veda-fsdb-bridge`）、Formal 反例定格与三窗值反标 |
| **`VCS`** | `VPlatform`（`vp-vcs` + `plugin-vcs`） | 异步 Git + SVN 状态/日志/差异对比、历史版本比较、三栏可视化 SVN 冲突合并（远端 \| 结果 \| 本机） |
| **`Workspace` & `Search`** | `VPlatform`（`vp-workspace` + `vp-search`） | 多 Target `vplatform.toml`、`-f`/`-F`/`$VAR` 工程展开、单元库解析、线性时间 RE2 全工程搜索与校验原子替换 |
| **`Terminal` & `AI Fixer`** | `VPlatform`（`portable-pty`、`vp-fim`、`plugin-ai-fixer`） | 纯净 `HostCleanEnv` `xterm.js` 终端运行商业 EDA 工具 + 零 OpenSSL 内网 FIM 补全与沙盒验证 AI 修复 |

---

## 支持的外部增强工具

`VPlatform` 与 `CI-VeriCore` 支持调用的全部 **16 项外部增强工具与运行时** 均已登记在 [manifests/components.toml](./manifests/components.toml)，并可通过 `./bin/veda doctor` 一键检查：

| 序号 | 工具名称 | 可执行文件 / 工件 | 调用方 | 解锁的增强能力 | 运行环境 | 环境变量 / 挂载目录 |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Electron 运行时** | `electron`（`v33.4.11`） | VPlatform | 零端口便携 Linux 桌面图形壳 | `PlatformBundledEnv` | `tools/packs/electron` · `VPLATFORM_ELECTRON_BIN` |
| 2 | **libslang 前端** | `slang`（`v12.2`） | CI-VeriCore | SHA-256 锁定离线 SV2023 编译器源码缓存与独立 `slang` CLI | `PlatformBundledEnv` | `tools/packs/slang` 与 `tools/packs/permissive/bin` · `VERICORE_SLANG_TARBALL` |
| 3 | **Verible 格式化器** | `verible-verilog-format` | CI-VeriCore | LSP 与 VEdit 管道安全 SV/Verilog 自动排版 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 4 | **Slang 格式化器** | `slang-format` | CI-VeriCore | 备选 IEEE 1800-2023 SystemVerilog 格式化器 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 5 | **Yosys & SMT-BMC** | `yosys`, `yosys-smtbmc` | CI-VeriCore | RTL 综合至 BTOR2/SMT2 驱动 Tier-3 Auto-Formal | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 6 | **Yosys-Slang 插件** | `slang.so`（`read_slang`） | CI-VeriCore | 为 Yosys 形式化流程提供完整 SV-2017/2023 前端 | `PlatformBundledEnv` | `tools/packs/permissive/share/yosys/plugins` · `VERICORE_YOSYS_SLANG` |
| 7 | **SymbiYosys** | `sby` | CI-VeriCore | 独立形式化任务编排前端 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 8 | **rIC3** | `rIC3`, `ric3` | CI-VeriCore | 主力 Rust 位级 IC3/PDR 硬件模型检验器 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 9 | **BtorMC** | `btormc` | CI-VeriCore | 字级 BTOR2 有界模型检验器，导出 VCD 反例 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 10 | **Bitwuzla** | `bitwuzla` | CI-VeriCore | 位向量与数组 SMT 求解器 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 11 | **Z3** | `z3` | CI-VeriCore | 通用 SMT2 定理证明器（配合 `yosys-smtbmc`） | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 12 | **外部 VHDL Worker** | `vericore-vhdl-worker`, `rust_hdl_worker` | CI-VeriCore | 在内置 VHDL-2008 解析器之外补充外部 JSON 分析 | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_VHDL_WORKER` |
| 13 | **SVN & OpenSSH** | `svn`, `ssh` | VPlatform | 可视化 SVN Diff / 三方合并及零端口 `--stdio-mux` 远程连接 | `HostCleanEnv` | 宿主 `PATH` |
| 14 | **Surfer WCP** | `surfer` | VPlatform | 与工作台游标/层次同步的外部 WCP 波形查看器 | `HostCleanEnv` | `tools/packs/surfer/bin` · `VEDA_SURFER_BIN` |
| 15 | **GHDL & 宿主 Git** | `ghdl`, `git` | CI-VeriCore / VPlatform | `ghdl -a` VHDL-2008 语义检查（已内置于工具扩展包）与宿主 Git 版本控制 | `HostCleanEnv` | `tools/packs/ghdl/bin` · `VERICORE_GHDL` / 宿主 `PATH` |
| 16 | **宿主商业 EDA** | `fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub` | VPlatform / CI-VeriCore | 经 `veda-fsdb-bridge` 打开 `.fsdb`、SpyGlass `baseline-diff` 与纯净终端运行 | `HostCleanEnv` | `tools/wrappers/veda-fsdb-bridge` · `VERDI_HOME` / `PATH` |

> 所有可选外部工具缺失时均平稳降级、绝不报错刷屏——核心 RTL 编码、68 条 Lint、层次树、Graph-RCA、Waiver、原理图、内置 `wellen`（VCD/FST/GHW）波形与内置 VHDL-2008 解析开箱即可使用。

---

## 快速开始

### 方式一：运行预构建双包便携发行版（Linux x86_64 · CentOS 7.9+ / Ubuntu / Rocky）

VEDA 默认采用标准 `.tar.gz` 双包输出，由统一 `SHA256SUMS` 校验——CentOS 7.9 原生 `tar -xzf` 直接解压，无需额外安装 `zstd` 或 root 权限：
- **轻量核心便携包（`veda-0.1.0-linux-x86_64.tar.gz`）**：内置 `VPlatform` 工作台 + Electron 桌面壳 + CentOS 7.9+ 私有 `glibc` 运行时 + `CI-VeriCore`（静态编译 `libslang v12.2`，68 条 Lint 规则）+ `veda-fsdb-bridge`。
- **独立外部增强工具扩展包（`veda-0.1.0-tools-linux-x86_64.tar.gz`）**：同目录直接解压覆盖进 `veda-0.1.0-linux-x86_64/` 即刻启用全套开源增强工具（`verible-verilog-format`、`slang` CLI、`yosys` + `yosys-slang` `slang.so` + `yosys-smtbmc`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`ghdl` VHDL-2008、`surfer`），零手工配置。

```bash
sha256sum --check SHA256SUMS

# 1. 解压轻量核心便携包（CentOS 7.9 原生 tar 1.26 开箱直解）
tar -xzf veda-0.1.0-linux-x86_64.tar.gz

# 2. 按需（推荐）：同目录覆盖解压外部增强工具扩展包，全量工具即刻生效
tar -xzf veda-0.1.0-tools-linux-x86_64.tar.gz

cd veda-0.1.0-linux-x86_64
./veda --selfcheck
./veda --doctor-tools
./veda --workspace /path/to/rtl-project/vplatform.toml
# 也可直接经私有 glibc 运行时调用内置 CI-VeriCore 批量签核命令：
./veda vericore rule-list --format json
```

### 方式二：从源码一键拉取工具并装配双包便携发行版

```bash
# 1. 克隆仓库及锁定 dev 子模块（VPlatform + CI-VeriCore）
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA

# 2. 检查子模块状态与本机可用增强工具
./bin/veda sync --check
./bin/veda doctor

# 3. 自动下载/构建并冒烟验证全部开源增强工具（含 GHDL 与 Surfer）
./bin/veda fetch-tools --download

# 4. 在 dist/ 生成轻量核心包 + 增强工具扩展包双包归档与 SHA256SUMS
./bin/veda assemble --full
```

---

## 工程配置与 VEdit 常用快捷键

在 RTL 工程根目录放置 `vplatform.toml`（完整模板见 [configs/veda.example.toml](./configs/veda.example.toml)）：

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

常用 `VEdit` 快捷键：
- `F12` / `Shift+F12` / `Alt+←` / `Alt+→` —— 跳转定义、查找引用、返回/前进
- `Alt+Shift+D` / `Alt+Shift+L` —— 跨层次追踪信号驱动源 / 负载端
- `Ctrl+Shift+M` / `F8` / `Shift+F8` —— 打开跟随当前模块的 `Problems` 面板，跳转下一条/上一条诊断
- `Shift+Alt+拖动` / `Shift+Alt+I` —— 矩形列选 / 在多行末尾同时插入光标
- `Ctrl+F` / `Ctrl+H` / `Ctrl+Shift+U` —— 缓冲区查找、带预览替换、打开底部只读日志

---

## 命令行参考（`bin/veda`）

| 命令 | 说明 |
| :--- | :--- |
| `./bin/veda doctor [--json]` | 检查 `VPlatform`、`CI-VeriCore` 子模块、`vericore-cli`、`veda-fsdb-bridge` 及全部 16 项工具状态 |
| `./bin/veda sync [--check]` | 核验或同步 `VPlatform` 与 `CI-VeriCore` 子模块至锁定版本 |
| `eval "$(./bin/veda env)"` | 输出 `VPLATFORM_VERICORE_BIN`、`VERICORE_*_DIR`、`VEDA_FSDB_BRIDGE_BIN` 等环境变量 |
| `./bin/veda fetch-tools [参数]` | 自动下载构建全套开源增强工具（`--download`）或挂载本地离线缓存（`--scope`、`--from-dir`、`--offline-cache`） |
| `./bin/veda assemble [--dry-run\|--full\|--package-mode dual\|core\|all-in-one\|--headless]` | 构建面向 CentOS 7.9+ 的轻量核心包 + 独立增强工具扩展包双包归档、`./veda` 启动器与 `SHA256SUMS` |
| `./bin/veda launch [参数...]` | 自动接线环境并启动已构建的 VEDA 工作台 |
| `./bin/veda gates [--job <名称>]` | 运行本地校验门禁套件（`scripts/gates.sh`） |

---

## 目录结构

```text
VEDA/
├── assets/logo/                 # VEDA 矢量 SVG、PNG 与 ICO 图标
├── bin/veda                     # 统一命令行入口
├── components/
│   ├── VPlatform/               # Git 子模块：VPlatform v0.1.1（fe6afa7）
│   └── CI-VeriCore/             # Git 子模块：CI-VeriCore v0.1.2（e66e3d1）
├── configs/
│   ├── veda.example.toml        # 多 Target 工程配置示例
│   └── profiles/                # 工作台场景配置（rtl-dev、lint-signoff、sim-debug、headless-host）
├── docs/
│   ├── en/                      # 英文文档
│   └── zh-CN/                   # 简体中文文档
├── manifests/
│   ├── versions.env             # 子模块版本、SHA-256 校验值与工具版本清单
│   └── components.toml          # 核心引擎与 16 项外部增强工具注册表
├── scripts/                     # 图标生成、doctor 探测、工具挂载、打包脚本与 CI 门禁
├── tests/                       # 上游契约核验、FSDB 桥 JSON-RPC 端到端与 CLI 测试
└── tools/
    ├── packs/                   # 可选本地增强工具挂载目录（已被 Git 忽略）
    └── wrappers/
        └── veda-fsdb-bridge     # 零端口 JSON-RPC 2.0 `.fsdb` / `.vcd` 波形桥接器
```

---

## 文档导航

| 文档 | English | 简体中文 |
| :--- | :--- | :--- |
| **系统架构与双环境运行时** | [docs/en/00-architecture-overview.md](./docs/en/00-architecture-overview.md) | [docs/zh-CN/00-architecture-overview.md](./docs/zh-CN/00-architecture-overview.md) |
| **核心能力与全流程 RTL 研发闭环** | [docs/en/01-capabilities-and-workflows.md](./docs/en/01-capabilities-and-workflows.md) | [docs/zh-CN/01-capabilities-and-workflows.md](./docs/zh-CN/01-capabilities-and-workflows.md) |
| **外部增强工具配置手册** | [docs/en/02-toolchain-catalog-and-mounting.md](./docs/en/02-toolchain-catalog-and-mounting.md) | [docs/zh-CN/02-toolchain-catalog-and-mounting.md](./docs/zh-CN/02-toolchain-catalog-and-mounting.md) |
| **快速上手与 CentOS 7.9 部署** | [docs/en/03-getting-started-and-deployment.md](./docs/en/03-getting-started-and-deployment.md) | [docs/zh-CN/03-getting-started-and-deployment.md](./docs/zh-CN/03-getting-started-and-deployment.md) |
| **便携打包与 FSDB 波形桥接** | [docs/en/04-packaging-and-fsdb-bridge.md](./docs/en/04-packaging-and-fsdb-bridge.md) | [docs/zh-CN/04-packaging-and-fsdb-bridge.md](./docs/zh-CN/04-packaging-and-fsdb-bridge.md) |
| **分支治理与发版指南** | [docs/en/RELEASING.md](./docs/en/RELEASING.md) | [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md) |
| **协作规范与贡献指南** | [AGENT.md](./AGENT.md) · [CONTRIBUTING.md](./CONTRIBUTING.md) | [AGENT.zh-CN.md](./AGENT.zh-CN.md) · [CONTRIBUTING.zh-CN.md](./CONTRIBUTING.zh-CN.md) |

---

## 参与贡献

VEDA 沿用 `VPlatform` / `CI-VeriCore` 的 PR 分支规范（`main` 发布线、`dev` 集成线、`feat/*`/`fix/*`/`chore/*`/`docs/*` 工作分支、Conventional Commits 与 `bash scripts/gates.sh --job all`）。详见 [CONTRIBUTING.zh-CN.md](./CONTRIBUTING.zh-CN.md) 与 [CHANGELOG.zh-CN.md](./CHANGELOG.zh-CN.md)。

---

## 许可协议

`VEDA` 自身代码采用 **[MIT License](./LICENSE)**（Copyright © 2026 Harold Zhao）。随套件集成的核心组件（`VPlatform`、`CI-VeriCore`）及外部工具作为独立进程运行并各自保留原许可协议，详见 [THIRD_PARTY_NOTICES.zh-CN.md](./THIRD_PARTY_NOTICES.zh-CN.md)。
