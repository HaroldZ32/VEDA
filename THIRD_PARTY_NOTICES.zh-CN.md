# 第三方组件与许可声明

> [**English**](./THIRD_PARTY_NOTICES.md) | [**简体中文**](./THIRD_PARTY_NOTICES.zh-CN.md)

`VEDA` 自身的脚本、清单、桥接适配器、图标与文档采用 **[MIT License](./LICENSE)**（Copyright © 2026 Harold Zhao）。套件集成的核心引擎与可选外部工具均作为独立操作系统进程运行，并各自保留原上游许可协议。

---

## 1. 核心子模块

| 组件 | 上游仓库 | 许可协议 | 说明 |
| :--- | :--- | :--- | :--- |
| **VPlatform**（`v0.1.1`） | `https://github.com/HaroldZ32/VPlatform` | `MIT` | Rust、TypeScript、Electron `v33.4.11` / Chromium 及 Linux 运行时系统库声明见 [`components/VPlatform/THIRD_PARTY_NOTICES.md`](./components/VPlatform/THIRD_PARTY_NOTICES.md) |
| **CI-VeriCore**（`v0.1.2`） | `https://github.com/HaroldZ32/CI-VeriCore` | `LGPL-2.1-only` | 独立可执行程序（`vericore-cli`），支持通过 `VPLATFORM_VERICORE_BIN` 指定或替换 |

---

## 2. 可选外部增强工具

| 工具 | 上游项目 | 许可协议（SPDX） | 调用方式 |
| :--- | :--- | :--- | :--- |
| `electron`（`v33.4.11`） | Electron / Chromium | `MIT`（附 Chromium 声明） | 便携桌面壳（`shell/electron/`） |
| `libslang`（`v12.2`） | MikePopoloski `slang` | `MIT` | 供 `CI-VeriCore` 内部编译链接（`vericore-slang-bridge`） |
| `verible-verilog-format` | ChipsAlliance Verible | `Apache-2.0` | 外部格式化子进程（`VERICORE_FORMATTER`） |
| `slang-format` | Slang Formatter | `MIT` | 外部格式化子进程（`VERICORE_FORMATTER`） |
| `yosys` / `yosys-smtbmc` | YosysHQ Yosys | `ISC` | 形式化综合与 SMT-BMC 子进程（`VERICORE_YOSYS`） |
| `yosys-slang`（`slang.so`） | `yosys-slang` | `MIT` | 可选 Yosys SV 插件（`VERICORE_YOSYS_SLANG`） |
| `sby` | YosysHQ SymbiYosys | `ISC` | 形式化编排子进程（`VERICORE_YOSYS`） |
| `rIC3` | `gipsyh/rIC3` | `Apache-2.0 OR MIT` | 形式化模型检验器子进程（`VERICORE_FORMAL_SOLVER`） |
| `btormc` | Boolector | `MIT` | 有界模型检验器子进程（`VERICORE_FORMAL_SOLVER`） |
| `bitwuzla` | Bitwuzla | `MIT` | SMT 求解器子进程（`VERICORE_FORMAL_SOLVER`） |
| `z3` | Microsoft Z3 | `MIT` | SMT2 证明器子进程（`VERICORE_FORMAL_SOLVER`） |
| `vericore-vhdl-worker` | 外部 JSON VHDL Worker | `MIT OR Apache-2.0` | 外部 JSON VHDL 子进程（`VERICORE_VHDL_WORKER`） |
| `surfer` | Surfer Project | `MPL-2.0` | 外部 WCP 波形查看器（`VEDA_SURFER_BIN`） |
| `svn` / `ssh` | Apache Subversion / OpenSSH | `Apache-2.0` / `BSD-2-Clause` | 宿主 OS 命令行（`HostCleanEnv`） |
| `ghdl` / `git` | GHDL / Git | `GPL-2.0-or-later` / `GPL-2.0-only` | `ghdl` 不进入轻量核心包，仅通过独立可选增强工具扩展包或本机 CLI 调用；`git` 在 `HostCleanEnv` 中调用宿主 CLI |
| 宿主商业 EDA | Synopsys / Cadence / Siemens / IBM | `Proprietary` | 在 `HostCleanEnv` 中调用本机商业工具（不包含或再分发） |
