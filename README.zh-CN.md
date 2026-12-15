<div align="center">

<a href="./assets/logo/veda-icon.svg">
  <img src="./assets/logo/veda-banner.svg" alt="VEDA — 微内核 EDA 统一工作台与多工具协议隔离集成发行版" width="920"/>
</a>

<h3>微内核 EDA 统一工作台与进程隔离多工具链集成发行版</h3>

<p>
  <strong>以纯集成器架构整合 <a href="https://github.com/HaroldZ32/VPlatform">VPlatform</a>（MIT 微内核工作台）+ <a href="https://github.com/HaroldZ32/CI-VeriCore">CI-VeriCore</a>（LGPL-2.1 RTL Lint / LSP / Auto-Formal 引擎）+ 全部 16 项真实第三方增强工具，依托四级开源协议隔离环彻底规避许可传染。</strong>
</p>

<p>
  <a href="./README.md"><strong>English</strong></a> ·
  <a href="./README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT_(Integrator)-38BDF8?style=flat-square" alt="License: MIT"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/VPlatform-dev%40b52c942_(v0.1.0)-0284C7?style=flat-square" alt="VPlatform dev"/></a>
  <a href="./manifests/versions.env"><img src="https://img.shields.io/badge/CI--VeriCore-dev%405162946_(v0.1.1)-059669?style=flat-square" alt="CI-VeriCore dev"/></a>
  <a href="./docs/zh-CN/01-license-isolation-and-compliance.md"><img src="https://img.shields.io/badge/Isolation-4--Tier_OS_Process-F59E0B?style=flat-square" alt="四级协议隔离"/></a>
  <a href="./docs/zh-CN/00-architecture-overview.md"><img src="https://img.shields.io/badge/IPC-Zero_TCP_Ports-8B5CF6?style=flat-square" alt="零端口 IPC"/></a>
  <a href="./docs/zh-CN/03-getting-started-and-deployment.md"><img src="https://img.shields.io/badge/Linux-CentOS_7.9%2B_x86__64-475569?style=flat-square" alt="Linux x86_64"/></a>
</p>

<p>
  <a href="#为什么需要-veda">项目定位</a> •
  <a href="#系统架构与开源协议隔离">协议隔离架构</a> •
  <a href="#已挂载的-16-项真实第三方增强工具">16 项工具矩阵</a> •
  <a href="#快速开始">快速开始</a> •
  <a href="#完整双语文档导航">双语文档</a> •
  <a href="#贡献指南与-git-工作流">协作规范</a>
</p>

</div>

---

<details>
<summary><strong>目录导航（Table of Contents）</strong></summary>

1. [为什么需要 VEDA](#为什么需要-veda)
2. [系统架构与开源协议隔离](#系统架构与开源协议隔离)
3. [核心集成组件（dev 基线）](#核心集成组件dev-基线)
4. [已挂载的 16 项真实第三方增强工具](#已挂载的-16-项真实第三方增强工具)
5. [快速开始](#快速开始)
6. [集成器 CLI 命令参考（`bin/veda`）](#集成器-cli-命令参考binveda)
7. [工程目录结构](#工程目录结构)
8. [完整双语文档导航](#完整双语文档导航)
9. [演进路线与外部插件扩展槽](#演进路线与外部插件扩展槽)
10. [贡献指南与 Git 工作流](#贡献指南与-git-工作流)
11. [开源许可与第三方声明](#开源许可与第三方声明)

</details>

---

## 为什么需要 VEDA

数字 IC / FPGA 研发团队迫切需要一套开箱即用的一体化工作台，将 **实时增量 RTL 编码与静态 Lint**、**层次与逻辑锥原理图**、**波形联调反标**、**对象级 Waiver 签核治理** 以及 **Tier-3 自动形式化验证** 融为一体，并能无 root、免 FUSE 地在 **企业老旧 CentOS 7.9（`glibc 2.17`）** 与现代 Linux 发行版上运行同一份交付物。

然而，EDA 生态工具链天然跨越多种互不兼容的开源与商业许可边界：
- **`VPlatform`** 严格采用 **MIT 许可**且保持 100% 引擎中立（不能在核心仓硬绑 Copyleft 引擎）；
- **`CI-VeriCore`** 采用 **GNU LGPL v2.1-only**（将外部 Formatter、形式化求解器及可选 GPL VHDL 工具保持松耦合）；
- **周边增强工具** 同时涵盖 **MIT / Apache-2.0 / ISC / BSD**、**LGPL / MPL**、**GPL-2.0+** 及 **商业闭源 EDA**（`VCS`、`Verdi`、`fsdb2vcd`、`SpyGlass`、`Xcelium`、`LSF`）。

**`VEDA`** 明确自身定位为 **MIT 许可的纯集成器与进程隔离发行版编排工程（Turnkey Integrator）**，彻底解决上述难题：
- 通过 Git 子模块精确锁定 **`VPlatform`**（`dev` @ `b52c942`）与 **`CI-VeriCore`**（`dev` @ `5162946`）最新 `dev` 基线；
- 将 `VPlatform` 与 `CI-VeriCore` 当前源码中**真正支持调用的全部 16 项第三方增强工具与运行时**统一挂载打通，**绝不生造不存在的占位插件**；
- 通过 **OS 进程边界** + **双执行环境隔离（`PlatformBundledEnv` vs `HostCleanEnv`）** + **自动化四级协议隔离门禁**，在“纯粹聚合（Mere Aggregation）”法律与工程边界内实现零协议传染。

---

## 系统架构与开源协议隔离

> **为什么将 VEDA 架构为“集成器”即可规避开源协议传染问题**：
> `VEDA` 对 LGPL、GPL 与商业闭源组件保持 **零静态/动态库链接**。每一个计算引擎与第三方工具均以**独立操作系统可执行进程**运行，仅通过公开文档化的进程间协议（`Unix Domain Socket` LSP 3.17 / JSON-RPC 2.0、`stdin`/`stdout` `Content-Length` 管道或标准工件文件 `.vcd`/`.fst`/`.sarif`/`.vcilm`）交换数据。依据版权法与 FSF 关于 GPL/LGPL 的“纯粹聚合（Mere Aggregation）”边界，经标准 IPC 通信的独立可执行进程构成聚合分发而非衍生合并作品，从而彻底避免协议传染。

```mermaid
flowchart TB
    subgraph VEDA["VEDA 纯集成器编排层（MIT · 零 Copyleft 链接）"]
      CLI["bin/veda 统一编排器<br/>doctor · sync · env · fetch-tools · assemble"]
      VP["components/VPlatform（MIT · dev@b52c942）<br/>Cordis 微内核 · 10 个内置插件 · vp-plugin-vericore<br/>零端口 vplatform-host · 高版本 Linux 私有运行时"]
      FSDB["tools/wrappers/veda-fsdb-bridge（MIT）<br/>净室 SubprocessWaveBackend JSON-RPC 桥"]
    end

    subgraph TIERB["Tier B · 弱传染独立进程引擎"]
      VC["components/CI-VeriCore（LGPL-2.1 · dev@5162946）<br/>vericore-cli / vericore-daemon<br/>支持 VPLATFORM_VERICORE_BIN 随时替换"]
      SURFER["Surfer 波形查看器（MPL-2.0）<br/>WCP JSON 联动"]
    end

    subgraph TIERA["Tier A · 宽松开源增强工具包（MIT / Apache-2.0 / ISC / BSD）"]
      FMT["verible-verilog-format · slang-format"]
      FORMAL["yosys · yosys-slang · sby<br/>rIC3 · btormc · bitwuzla · z3"]
      VHDL["vericore-vhdl-worker · libslang · Electron"]
    end

    subgraph TIERC["Tier C · 强传染 GPL 自带工具（绝不默认打包）"]
      GPL["ghdl（VERICORE_GHDL）· 宿主 git<br/>~/.veda/optin-gpl/bin 或宿主 PATH"]
    end

    subgraph TIERD["Tier D · 企业商业 EDA（HostCleanEnv 净化调用）"]
      COMM["fsdb2vcd · Verdi · SpyGlass · VCS · Xcelium · LSF<br/>完整还原 VP_ORIG_* · 零再分发"]
    end

    CLI --> VP
    VP -- "Unix Socket JSON-RPC 2.0（0 监听端口）" --> VC
    VP -- "WCP JSON" --> SURFER
    VP -- "stdin/stdout Content-Length JSON-RPC" --> FSDB
    FSDB -- "HostCleanEnv 独立子进程" --> COMM
    VP -- "HostCleanEnv 终端 / vp-vcs / SSH" --> COMM
    VP -- "HostCleanEnv vp-vcs" --> GPL
    VC -- "PlatformBundledEnv 管道子进程" --> FMT
    VC -- "PlatformBundledEnv BTOR2/SMT2/VCD" --> FORMAL
    VC -- "PlatformBundledEnv JSON / 构建缓存" --> VHDL
    VC -- "HostCleanEnv 可选外部子进程" --> GPL
```

### 四级开源协议隔离环（Four-Tier Compliance Ring）

| 合规隔离层级 | 覆盖协议 | 耦合边界 | 默认发行包策略 | 运行环境 | 用户替换 / 启用方式 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier A · 宽松开源** | `MIT`、`Apache-2.0`、`BSD`、`ISC` | OS 子进程 / 构建缓存 | 可附带声明打入 `tools/packs/` | `PlatformBundledEnv`（`svn`/`ssh` 走 `HostCleanEnv`） | 环境变量（`VERICORE_*`、`VPLATFORM_*`） |
| **Tier B · 弱传染协议** | `LGPL-2.1-only`、`MPL-2.0` | 独立 OS 进程（`Unix Socket` / `WCP`） | 独立可执行程序 + 独立 `LICENSE` | `PlatformBundledEnv` / `HostCleanEnv` | 永久支持 `VPLATFORM_VERICORE_BIN` / `VEDA_SURFER_BIN` 自由替换 |
| **Tier C · 强传染 GPL（BYOT）** | `GPL-2.0+`、`GPL-3.0+` | 仅独立 OS 子进程 | **严禁默认打包**（`redistribute_in_default_bundle = false`） | `HostCleanEnv` | 宿主 `PATH` 或显式确认 `veda fetch-tools --tier optin-gpl --ack-gpl-byot` -> `~/.veda/optin-gpl/bin` |
| **Tier D · 商业闭源 EDA** | `Proprietary` | 独立 OS 子进程 / 净室桥接脚本 | **严禁打包与再分发**（`redistribute_in_default_bundle = false`） | 强制 `HostCleanEnv`（净化 `VP_ORIG_*`） | 宿主 `PATH` / `VERDI_HOME` / `VCS_HOME` / `SPYGLASS_HOME` |

完整法务与工程边界说明请见 [docs/zh-CN/01-license-isolation-and-compliance.md](./docs/zh-CN/01-license-isolation-and-compliance.md)。

---

## 核心集成组件（`dev` 基线）

| 核心组件 | 子模块路径 | 分支与锁定提交 | 版本 | 许可协议 | 在 VEDA 中的角色 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **[VPlatform](./components/VPlatform)** | `components/VPlatform` | `dev` @ `b52c9422ed26` | `0.1.0` | `MIT` | 引擎中立 Cordis + Dockview 工作台、10 个内置插件（`workspace`、`vedit`、`chipinsight`、`schematic`、`waveform`、`vcs`、`search`、`terminal`、`ai-fixer`、`fim`）、`vp-plugin-vericore` 适配层、零端口 `vplatform-host` 与高版本 Linux 私有运行时 |
| **[CI-VeriCore](./components/CI-VeriCore)** | `components/CI-VeriCore` | `dev` @ `5162946ec36b` | `0.1.1` | `LGPL-2.1-only` | 增量 RTL Lint（68 条 L1–L4 规则）、原生 LSP 3.17、层次树、Graph-RCA、`.vcw.toml` Waiver、`.libdb`、`.vcilm`、内置纯 Rust VHDL-2008 解析器与 Tier-3 Auto-Formal 引擎（`vericore-cli` / `vericore-daemon`） |
| **[veda-fsdb-bridge](./tools/wrappers/veda-fsdb-bridge)** | `tools/wrappers/veda-fsdb-bridge` | 内置脚本 | `0.1.0` | `MIT` | 净室 `SubprocessWaveBackend` JSON-RPC 2.0 桥接器，在 `HostCleanEnv` 中连接 `VPlatform/crates/vp-wave` 与宿主 `fsdb2vcd`（并原生支持 `.vcd` 回归） |

---

## 已挂载的 16 项真实第三方增强工具

`VPlatform`（`dev`）与 `CI-VeriCore`（`dev`）源码中**已真实实现调用接口的全部 16 项第三方增强工具与运行时**均统一声明在 [manifests/components.toml](./manifests/components.toml)，由 `tests/integrator.test.mjs` 与上游源码自动逐项核验，并由 `./bin/veda doctor` 实时体检：

| 序号 | 工具 ID | 可执行文件 / 工件 | 调用方 | 许可协议（SPDX） | 合规层级 | 运行环境 | 挂载槽 / 环境变量钩子 |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `electron-runtime` | `electron`（`v33.4.11`） | VPlatform | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/electron` · `VPLATFORM_ELECTRON_BIN` |
| 2 | `libslang-source` | `slang`（`v12.2`） | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/slang` · `VERICORE_SLANG_TARBALL` |
| 3 | `verible-format` | `verible-verilog-format` | CI-VeriCore | `Apache-2.0` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 4 | `slang-format` | `slang-format` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMATTER` |
| 5 | `yosys` | `yosys`, `yosys-smtbmc` | CI-VeriCore | `ISC` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 6 | `yosys-slang` | `slang.so`（`read_slang`） | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/share/yosys/plugins` · `VERICORE_YOSYS_SLANG` |
| 7 | `symbiyosys` | `sby` | CI-VeriCore | `ISC` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_YOSYS` |
| 8 | `ric3` | `rIC3`, `ric3` | CI-VeriCore | `Apache-2.0 OR MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 9 | `boolector` | `btormc` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 10 | `bitwuzla` | `bitwuzla` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 11 | `z3` | `z3` | CI-VeriCore | `MIT` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_FORMAL_SOLVER` |
| 12 | `vericore-vhdl-worker` | `vericore-vhdl-worker`, `rust_hdl_worker` | CI-VeriCore | `MIT OR Apache-2.0` | Tier A | `PlatformBundledEnv` | `tools/packs/permissive/bin` · `VERICORE_VHDL_WORKER` |
| 13 | `subversion-and-ssh` | `svn`, `ssh` | VPlatform | `Apache-2.0 AND BSD-2-Clause` | Tier A | `HostCleanEnv` | 宿主 `PATH`（`crates/vp-vcs` 与 `ssh_transport`） |
| 14 | `surfer-wcp` | `surfer` | VPlatform | `MPL-2.0` | Tier B | `HostCleanEnv` | `tools/packs/weak-copyleft/bin` · `VEDA_SURFER_BIN` |
| 15 | `ghdl-and-host-git` | `ghdl`, `git` | CI-VeriCore / VPlatform | `GPL-2.0-or-later AND GPL-2.0-only` | **Tier C（自带）** | `HostCleanEnv` | `~/.veda/optin-gpl/bin` · `VERICORE_GHDL` / 宿主 `PATH`（永不默认打包） |
| 16 | `commercial-eda-host` | `fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub` | VPlatform / CI-VeriCore | `Proprietary` | **Tier D（宿主）** | `HostCleanEnv` | `tools/wrappers/veda-fsdb-bridge` · `VERDI_HOME` / `PATH`（永不再分发） |

> **优雅降级保障**：上述所有可选增强工具在缺失时均平稳降级——核心 RTL 编码、68 条增量 Lint 规则、层次浏览、Graph-RCA、Waiver 治理、原理图、内置 `wellen`（VCD/FST/GHW）波形以及内置纯 Rust VHDL-2008 解析功能完全不受影响。

---

## 快速开始

### 1. 克隆仓库并拉取锁定 `dev` 子模块

```bash
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA
```

### 2. 检查子模块版本与工具链协议隔离状态

```bash
./bin/veda sync --check
./bin/veda doctor
```

### 3. 挂载本地离线第三方增强工具（内网友好）

```bash
# 挂载 Tier A 宽松开源工具（如本地编译或下载的 OSS CAD Suite / Verible / rIC3 目录）
./bin/veda fetch-tools --tier permissive --from-dir /opt/eda/oss-tools/bin

# 校验并挂载离线缓存中的 Electron v33.4.11 ZIP 与 libslang v12.2 源码包（强制 SHA-256 校验）
./bin/veda fetch-tools --tier permissive --offline-cache /opt/eda/offline-cache

# 可选：显式确认本地挂载 Tier C GPL 自带工具（仅装入个人 ~/.veda/optin-gpl/bin，绝不进入发行包）
./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot --from-dir /opt/eda/ghdl/bin
```

### 4. 导出环境或一键装配完整便携发行包

```bash
# 将全部已挂载引擎与工具环境变量注入当前 Shell
eval "$(./bin/veda env)"

# 运行全套合规隔离、双语文档、上游契约核验与 FSDB 桥端到端门禁
bash scripts/gates.sh --job all

# 装配面向 CentOS 7.9+ 的完整可重定位便携包（dist/veda-0.1.0-linux-x86_64.tar.zst）
./bin/veda assemble --full
```

---

## 集成器 CLI 命令参考（`bin/veda`）

| 命令 | 功能说明 |
| :--- | :--- |
| `./bin/veda doctor [--json]` | 体检双子模块 `dev` 锁定状态、`vericore-cli`、`veda-fsdb-bridge` 及全部 16 项工具的四级隔离状态 |
| `./bin/veda sync [--check]` | 校验或初始化 `components/VPlatform` 与 `components/CI-VeriCore` 至 `manifests/versions.env` 锁定提交 |
| `eval "$(./bin/veda env)"` | 输出 `VPLATFORM_VERICORE_BIN`、`VERICORE_*_DIR`、`VEDA_FSDB_BRIDGE_BIN` 等集成环境变量 |
| `./bin/veda fetch-tools [参数]` | 按四级协议策略挂载 Tier A 宽松工具、Tier B 弱传染工具或需显式确认的 Tier C GPL 工具（`--ack-gpl-byot`） |
| `./bin/veda assemble [--dry-run\|--full\|--headless]` | 构建并装配 `VPlatform` + `CI-VeriCore` + Tier A 工具包 + `./veda` 启动器 + `SHA256SUMS`（含零 GPL 强门禁） |
| `./bin/veda launch [参数...]` | 自动装配集成环境变量并启动已构建的 VEDA 工作台 |
| `./bin/veda gates [--job <名称>]` | 运行与 GitHub Actions 完全对齐的本地门禁套件（`scripts/gates.sh`） |

---

## 工程目录结构

```text
VEDA/
├── assets/logo/                 # 矢量图标（veda-icon.svg、veda-banner.svg）与 4 倍超采样 PNG/ICO 图标
├── bin/veda                     # VEDA 统一集成器 CLI 入口
├── components/
│   ├── VPlatform/               # Git 子模块：锁定 VPlatform dev（v0.1.0，MIT）
│   └── CI-VeriCore/             # Git 子模块：锁定 CI-VeriCore dev（v0.1.1，LGPL-2.1-only）
├── configs/
│   ├── veda.example.toml        # 多 Target SoC 工程配置示例
│   └── profiles/                # VPlatform 四套标准运行 Profile（rtl-dev、lint-signoff、sim-debug、headless-host）
├── docs/
│   ├── en/                      # 完整英文架构、协议隔离、工具挂载与发版手册
│   └── zh-CN/                   # 1:1 对称完整简体中文文档
├── manifests/
│   ├── versions.env             # 失败闭环锁定的 dev 提交 SHA、SHA-256 校验值与上游工具版本
│   └── components.toml          # 2 个核心子模块 + 16 项真实增强工具的机器可读注册清单
├── scripts/
│   ├── generate-brand-assets.py # 可复现 SVG + 4 倍超采样 Pillow PNG/ICO 图标生成脚本
│   ├── toolchain-doctor.mjs     # 支撑 `bin/veda doctor|env` 的实时探测与环境导出引擎
│   ├── fetch-tools.sh           # 四级协议隔离工具挂载与离线 SHA-256 校验脚本
│   ├── assemble-veda.sh         # 含零 GPL 污染拦截的完整发行包装配脚本
│   ├── check-license-isolation.mjs # 失败闭环四级协议门禁 + 4 项负控证伪自测
│   ├── check-bilingual-docs.mjs # 1:1 中英双语文档对称性与相对链接完整性门禁
│   └── gates.sh                 # 本地与 GitHub Actions 统一门禁入口
├── tests/
│   └── integrator.test.mjs      # 上游源码契约核验、FSDB 桥 JSON-RPC 端到端与 CLI 策略测试
└── tools/
    ├── packs/                   # Git 忽略的 Tier A/B 离线工具包挂载目录
    └── wrappers/
        └── veda-fsdb-bridge     # 净室 MIT SubprocessWaveBackend JSON-RPC 2.0 适配器
```

---

## 完整双语文档导航

VEDA 全部文档均维持严格的 **1:1 中英双语对称**（由 `scripts/check-bilingual-docs.mjs` 强门禁校验）：

| 文档主题 | English | 简体中文 |
| :--- | :--- | :--- |
| **总体系统集成架构** | [docs/en/00-architecture-overview.md](./docs/en/00-architecture-overview.md) | [docs/zh-CN/00-architecture-overview.md](./docs/zh-CN/00-architecture-overview.md) |
| **四级开源协议隔离与合规架构** | [docs/en/01-license-isolation-and-compliance.md](./docs/en/01-license-isolation-and-compliance.md) | [docs/zh-CN/01-license-isolation-and-compliance.md](./docs/zh-CN/01-license-isolation-and-compliance.md) |
| **16 项第三方工具挂载与发现手册** | [docs/en/02-toolchain-catalog-and-mounting.md](./docs/en/02-toolchain-catalog-and-mounting.md) | [docs/zh-CN/02-toolchain-catalog-and-mounting.md](./docs/zh-CN/02-toolchain-catalog-and-mounting.md) |
| **快速上手与 CentOS 7.9 离线部署** | [docs/en/03-getting-started-and-deployment.md](./docs/en/03-getting-started-and-deployment.md) | [docs/zh-CN/03-getting-started-and-deployment.md](./docs/zh-CN/03-getting-started-and-deployment.md) |
| **发行包装配与净室 FSDB 桥接指南** | [docs/en/04-integrator-packaging-and-wrappers.md](./docs/en/04-integrator-packaging-and-wrappers.md) | [docs/zh-CN/04-integrator-packaging-and-wrappers.md](./docs/zh-CN/04-integrator-packaging-and-wrappers.md) |
| **分支治理、子模块推进与发版规范** | [docs/en/RELEASING.md](./docs/en/RELEASING.md) | [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md) |
| **AI 智能体与贡献者操作规范** | [AGENT.md](./AGENT.md) | [AGENT.zh-CN.md](./AGENT.zh-CN.md) |
| **第三方许可声明与工具挂载槽说明** | [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) · [tools/README.md](./tools/README.md) | [THIRD_PARTY_NOTICES.zh-CN.md](./THIRD_PARTY_NOTICES.zh-CN.md) · [tools/README.zh-CN.md](./tools/README.zh-CN.md) |

---

## 演进路线与外部插件扩展槽

- **`dev` v0.1.0（当前初版）**：锁定集成 `VPlatform` `dev@b52c942` + `CI-VeriCore` `dev@5162946` + 全部 16 项真实第三方增强工具挂载 + 净室 `veda-fsdb-bridge` + 四级协议隔离与双语文档门禁。
- **后续独立外部扩展插件生态（按需演进）**：`VPlatform` 已具备三级离线插件发现能力（`$VP_ROOT/plugins/`、企业只读共享 NFS `$VPLATFORM_PLUGIN_PATH`、`~/.vplatform/plugins/`），待后续独立仓库完成 Scala HDL 或 Python `cocotb` 等外挂插件后即可零重编直接放入扩展槽挂载，本工程不提前生造未落地插件。

---

## 贡献指南与 Git 工作流

VEDA 的 Git 分支模型与提交规范完全对齐 `VPlatform` 与 `CI-VeriCore`：
- `dev` 为永久集成分支，`main` 为正式发版分支；
- 严禁直接向 `main` 或 `dev` 提交文件改动——请从 `dev` 切出 `feat/*`、`fix/*`、`chore/*`、`docs/*` 分支，遵守 Conventional Commits，本地跑通 `bash scripts/gates.sh --job all` 后通过 PR 合入；
- 凡涉及 `VPlatform` 或 `CI-VeriCore` 自身源码改动，请先在对应上游仓库合入，再在 `VEDA` 发起子模块 SHA 升级 PR。

详见 [CONTRIBUTING.zh-CN.md](./CONTRIBUTING.zh-CN.md)（[English](./CONTRIBUTING.md)）与 [CHANGELOG.zh-CN.md](./CHANGELOG.zh-CN.md)（[English](./CHANGELOG.md)）。

---

## 开源许可与第三方声明

- `VEDA` 集成器脚本、清单、净室适配器、品牌图标与文档均采用 **[MIT License](./LICENSE)**（Copyright © 2026 Harold Zhao）。
- 各集成子模块（`VPlatform` MIT、`CI-VeriCore` LGPL-2.1-only）及可选外部第三方工具各自保留其原许可协议，并通过操作系统进程边界严格隔离。完整归属与条款清单见 [THIRD_PARTY_NOTICES.zh-CN.md](./THIRD_PARTY_NOTICES.zh-CN.md)（[English](./THIRD_PARTY_NOTICES.md)）。
