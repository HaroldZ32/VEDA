# 01 · 核心能力与全流程 RTL 研发闭环

> [**English**](../en/01-capabilities-and-workflows.md) | [**简体中文**](./01-capabilities-and-workflows.md)  
> **关联文档**：[00 · 系统架构](./00-architecture-overview.md) | [02 · 外部增强工具](./02-toolchain-catalog-and-mounting.md) | [03 · 快速上手与部署](./03-getting-started-and-deployment.md)

---

## 1. 硬件原生编辑与跨层次信号追踪（`VEdit`）

`VEdit` 随包内置离线 Monaco 编辑器与 Verilog / SystemVerilog TextMate + Oniguruma 语法引擎：
- **工程宏感知高亮**：自动依据当前工程宏及本文件定义灰化未生效的 `ifdef` / `ifndef` 条件编译代码块。
- **跨层驱动与负载追踪**：在任意信号上按 `Alt+Shift+D`（驱动源）或 `Alt+Shift+L`（负载端），即可沿引擎连通图追踪直接连接，自动展开多达 64 个实例并高亮定位源码。
- **多编码安全与双文件对比**：`Reopen as` 与 `Save as` 在写盘前校验无损转码以防文件损坏；右键任意文件标签即可进入双文件左右可视化对比（`Compare With...`）。
- **模块跟随 `Problems` 面板**：`Ctrl+Shift+M` 按严重性和规则分组展示诊断，默认自动跟随光标所在的 RTL 模块，也可切换至单文件或全工程视图。

---

## 2. 千级文件 SoC 增量 Lint、`.libdb`、`.vcilm` 与 SpyGlass 差分对拍（`CI-VeriCore`）

`CI-VeriCore` 结合纯 Rust 增量数据库（`vericore-db`）、C++20 `libslang` v12.2 与内置纯 Rust VHDL-2008 解析器：
- **四层增量分析架构**：Tier 0 单文件检查、Tier 1 模块内编辑复用、Tier 2 跨模块接口依赖传播、Tier 3 异步形式化任务。
- **68 条内置 L1–L4 规则**：覆盖代码风格、位宽匹配、意外锁存器、多驱动、跨层次组合环、时钟复位域检查、FSM 死锁与数组越界。
- **加密 IP 容错与热恢复**：与 SpyGlass 共用 `.f` / `-F` filelist 时，二进制或整文件加密 IP 自动报 `VC-L1-SOURCE-SKIPPED` 而不中断全芯片分析；一旦在编辑器保存同路径明文 Stub，守护进程立即重新展开父模块并清除失效告警。
- **工艺库、约束与层次化抽象**：
  - 使用 `vericore-cli libdb-compile` 将 Foundry `.lib` 一次预编译为高速 `.libdb`；
  - 支持 SGDC / SDC 时钟、复位、常量模式与黑盒约束；
  - 使用 `vericore-cli ilm-export` 导出 `.vcilm` 子系统抽象（含传递性穿透矩阵、逻辑深度、时钟复位角色与 Block 级 Waiver），顶层集成加载 `--vcilm-dir` 并自动产出晋升豁免（`--promoted-waivers-out`）；
  - 使用 `vericore-cli baseline-diff` 与现有 SpyGlass `moresimple.rpt`、SARIF 或 CSV 报告精准比对差异。

---

## 3. Graph-RCA 签核、对象级 Waiver、逻辑锥原理图与沙盒 AI 修复

- **`ChipInsight` + Graph-RCA**：百万级虚拟滚动违例表配合 Graph-RCA 根因聚类，自动收敛级联衍生告警；支持 `.vcw.toml` 对象级 Waiver 新增、失效审计、Block→Top 晋升以及 SARIF 2.1.0 导出。
- **按需 `Schematic` 逻辑锥**：基于 `elkjs` WebWorker + Canvas2D/`rbush` 空间索引，秒开模块框图与故障逻辑锥，并支持原理图与 RTL 源码双向点击定位。
- **沙盒闭环 `AI Fixer` 与内网 `FIM`**：将根因簇与逻辑锥上下文送入企业内网私有大模型（零 OpenSSL `ureq` + `rustls`），先经单模块亚毫秒沙盒验证补丁无新违例，再以可视化 Diff 交由工程师审批落盘。

---

## 4. Tier-3 自动形式化与三窗同步波形调试

- **有界形式化验证**：执行 `vericore-cli formal` 或工作台命令 `Run CI-VeriCore Auto-Formal`，自动开展断言检验、伪组合环证伪（`--refute-comb-loops`）并导出反例 `.vcd` 波形。
- **三窗实时值反标**：内置纯 Rust `wellen` 亚秒级索引 GB 级 VCD / FST / GHW 波形（`< 32 KB` 视口 LOD 二进制帧），一键锁定形式化失败周期。拖动波形游标时，**同步将当前拍的 `0/1/X/Z` 信号态实时反标至 RTL 源码（`VEdit`）与逻辑锥（`Schematic`）**；同时支持外部 **Surfer WCP** 联动与经 `tools/wrappers/veda-fsdb-bridge` 读取 **`.fsdb`** 波形。

---

## 5. 可视化 Git / SVN 三方合并与远程零端口 SSH 算力模式

- **Git + Subversion 三方合并**：在工作台查看工作副本差异或任意两个 SVN 历史版本对比（带对齐斜线与按块复制）；遇到文本冲突时进入三栏可视化合并界面（远端 | 结果 | 本机，支持 `From base`、`L+R` / `R+L`、`Keep edit`、`Save result`、`Mark resolved`），全程不触发误提交。
- **零端口远程算力（`ssh --stdio-mux`）**：在 64 核 Linux 计算服务器启动 `./veda serve --stdio-mux`，本地客户端经 OpenSSH 单管道直连（零监听 TCP 端口），同时内置 `xterm.js` 终端在纯净 `HostCleanEnv` 下无缝运行 `VCS`、`Verdi`、`SpyGlass`、`Xcelium` 与 `LSF`。
