# 第三方许可声明与四级协议隔离清单

> [**English**](./THIRD_PARTY_NOTICES.md) | [**简体中文**](./THIRD_PARTY_NOTICES.zh-CN.md)

`VEDA` 本身（集成器 CLI、注册清单、净室适配器、品牌图标与双语文档）采用 **[MIT License](./LICENSE)**（Copyright © 2026 Harold Zhao）。

`VEDA` 严格定位为 **OS 进程隔离型集成器（“纯粹聚合 / Mere Aggregation”）**，对 LGPL、GPL 与闭源商业组件保持 **零静态/动态库链接**。所有集成组件各自保留其上游开源或商业许可协议，且仅通过公开文档化的进程间协议（`Unix Domain Socket` JSON-RPC 2.0、`stdin`/`stdout` `Content-Length` 管道、CLI 调用或标准文件工件）协同工作。

---

## 1. 核心集成子模块

| 组件 | 上游仓库 | 许可协议 | 隔离边界 | 用户自由替换钩子 |
| :--- | :--- | :--- | :--- | :--- |
| **VPlatform**（`v0.1.0`） | `https://github.com/HaroldZ32/VPlatform` | `MIT` | 核心微内核工作台与便携 Linux 运行时 | 不受限（宽松许可） |
| **CI-VeriCore**（`v0.1.1`） | `https://github.com/HaroldZ32/CI-VeriCore` | `LGPL-2.1-only` | 独立可执行进程（`vericore-cli`），走 `Unix Domain Socket` LSP/JSON-RPC 2.0 | `VPLATFORM_VERICORE_BIN` 或直接替换 `plugins/vp-plugin-vericore/bin/vericore-cli` |

`VPlatform` 自身的第三方依赖声明（含 Electron `v33.4.11` MIT 许可、Chromium 声明及构建宿主机系统库溯源清单）见 [`components/VPlatform/THIRD_PARTY_NOTICES.md`](./components/VPlatform/THIRD_PARTY_NOTICES.md)。

---

## 2. Tier A — 宽松开源增强工具（`MIT` / `Apache-2.0` / `ISC` / `BSD`）

| 工具 | 上游项目 | SPDX 许可 | 集成边界 |
| :--- | :--- | :--- | :--- |
| `electron`（`v33.4.11`） | Electron / Chromium | `MIT`（附 Chromium 声明） | 便携桌面微端壳（`shell/electron/`） |
| `libslang`（`v12.2`） | MikePopoloski `slang` | `MIT` | 仅链接在 `CI-VeriCore` 内部（`vericore-slang-bridge`） |
| `verible-verilog-format` | ChipsAlliance Verible | `Apache-2.0` | 管道安全格式化子进程（`VERICORE_FORMATTER`） |
| `slang-format` | Slang Formatter | `MIT` | 管道安全格式化子进程（`VERICORE_FORMATTER`） |
| `yosys` / `yosys-smtbmc` | YosysHQ Yosys | `ISC` | 形式化综合与 SMT-BMC 子进程（`VERICORE_YOSYS`） |
| `yosys-slang`（`slang.so`） | YosysHQ / Povik `yosys-slang` | `MIT` | 可选 Yosys SV 前端模块（`VERICORE_YOSYS_SLANG`） |
| `sby` | YosysHQ SymbiYosys | `ISC` | 形式化编排子进程（`VERICORE_YOSYS`） |
| `rIC3` | `gipsyh/rIC3` | `Apache-2.0 OR MIT` | 位级 IC3/PDR 形式化求解器子进程（`VERICORE_FORMAL_SOLVER`） |
| `btormc` | Boolector | `MIT` | BTOR2 有界模型检验器子进程（`VERICORE_FORMAL_SOLVER`） |
| `bitwuzla` | Bitwuzla SMT Solver | `MIT` | SMT 求解器子进程（`VERICORE_FORMAL_SOLVER`） |
| `z3` | Microsoft Z3 | `MIT` | SMT2 定理证明器子进程（`VERICORE_FORMAL_SOLVER`） |
| `vericore-vhdl-worker` | 外部 JSON VHDL Worker | `MIT OR Apache-2.0` | 可选 JSON 管道 VHDL 分析子进程（`VERICORE_VHDL_WORKER`） |
| `svn` / `ssh` | Apache Subversion / OpenSSH | `Apache-2.0` / `BSD-2-Clause` | 宿主 OS CLI，仅在 `HostCleanEnv` 中调用（不再分发） |

---

## 3. Tier B — 弱传染独立进程工具（`LGPL` / `MPL`）

| 工具 | 上游项目 | SPDX 许可 | 集成边界与替换自由 |
| :--- | :--- | :--- | :--- |
| `vericore-cli` | `CI-VeriCore` | `LGPL-2.1-only` | 经 `Unix Domain Socket` 通信的独立进程，可通过 `VPLATFORM_VERICORE_BIN` 随时自由替换 |
| `surfer` | Surfer Project | `MPL-2.0` | 经 WCP JSON 通信的外部波形查看器，可通过 `VEDA_SURFER_BIN` 随时自由替换 |

---

## 4. Tier C — 强传染 GPL 自带工具（`GPL-2.0+`，永不默认打包）

| 工具 | SPDX 许可 | 合规策略 |
| :--- | :--- | :--- |
| `ghdl` | `GPL-2.0-or-later` | **严禁打入默认 VEDA 发行包**（`redistribute_in_default_bundle = false`）。仅从用户宿主 `PATH`、`VERICORE_GHDL` 或用户显式确认的个人目录（`~/.veda/optin-gpl/bin`）按需调用。 |
| `git` | `GPL-2.0-only` | **严禁打包再分发**。仅由 `VPlatform/crates/vp-vcs` 在 `HostCleanEnv` 中调用宿主操作系统自带的 `git`。 |

---

## 5. Tier D — 企业商业闭源 EDA 工具（零再分发）

`VEDA` 仓库及发行包内 **绝不包含** 任何商业头文件、动态库、`.lib`/`.libdb`、`.fsdb` 波形或商业二进制（`fsdb2vcd`、`verdi`、`spyglass`、`vcs`、`xrun`、`bsub`）。所有企业商业工具联动均仅在拥有合法授权的用户工作站运行时，经净化还原的 `HostCleanEnv` 子进程完成（`tools/wrappers/veda-fsdb-bridge`、`vericore-cli baseline-diff` 与 `plugin-terminal`）。
