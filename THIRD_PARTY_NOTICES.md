# Third-Party Notices

> [**English**](./THIRD_PARTY_NOTICES.md) | [**简体中文**](./THIRD_PARTY_NOTICES.zh-CN.md)

`VEDA` scripts, manifests, wrappers, brand icons, and documentation are licensed under the **[MIT License](./LICENSE)** (Copyright © 2026 Harold Zhao). Integrated components and optional external tools execute as separate OS processes and retain their respective upstream licenses.

---

## 1. Core Submodules

| Component | Upstream Repository | License | Notes |
| :--- | :--- | :--- | :--- |
| **VPlatform** (`v0.1.1`) | `https://github.com/HaroldZ32/VPlatform` | `MIT` | See [`components/VPlatform/THIRD_PARTY_NOTICES.md`](./components/VPlatform/THIRD_PARTY_NOTICES.md) for Rust, TypeScript, Electron `v33.4.11` / Chromium, and Linux runtime library notices |
| **CI-VeriCore** (`v0.1.2`) | `https://github.com/HaroldZ32/CI-VeriCore` | `LGPL-2.1-only` | Standalone executable (`vericore-cli`), replaceable via `VPLATFORM_VERICORE_BIN` |

---

## 2. Optional External Enhancement Tools

| Tool | Upstream Project | License (SPDX) | Integration Mode |
| :--- | :--- | :--- | :--- |
| `electron` (`v33.4.11`) | Electron / Chromium | `MIT` (+ Chromium notices) | Portable desktop shell (`shell/electron/`) |
| `libslang` (`v12.2`) | MikePopoloski `slang` | `MIT` | Used inside `CI-VeriCore` (`vericore-slang-bridge`) |
| `verible-verilog-format` | ChipsAlliance Verible | `Apache-2.0` | External formatter subprocess (`VERICORE_FORMATTER`) |
| `slang-format` | Slang Formatter | `MIT` | External formatter subprocess (`VERICORE_FORMATTER`) |
| `yosys` / `yosys-smtbmc` | YosysHQ Yosys | `ISC` | Formal synthesis & SMT-BMC subprocess (`VERICORE_YOSYS`) |
| `yosys-slang` (`slang.so`) | `yosys-slang` | `MIT` | Optional Yosys SV plugin (`VERICORE_YOSYS_SLANG`) |
| `sby` | YosysHQ SymbiYosys | `ISC` | Formal orchestrator subprocess (`VERICORE_YOSYS`) |
| `rIC3` | `gipsyh/rIC3` | `Apache-2.0 OR MIT` | Formal model checker subprocess (`VERICORE_FORMAL_SOLVER`) |
| `btormc` | Boolector | `MIT` | Bounded model checker subprocess (`VERICORE_FORMAL_SOLVER`) |
| `bitwuzla` | Bitwuzla | `MIT` | SMT solver subprocess (`VERICORE_FORMAL_SOLVER`) |
| `z3` | Microsoft Z3 | `MIT` | SMT2 prover subprocess (`VERICORE_FORMAL_SOLVER`) |
| `vericore-vhdl-worker` | External JSON VHDL worker | `MIT OR Apache-2.0` | External JSON VHDL subprocess (`VERICORE_VHDL_WORKER`) |
| `surfer` | Surfer Project | `MPL-2.0` | External WCP waveform viewer (`VEDA_SURFER_BIN`) |
| `svn` / `ssh` | Apache Subversion / OpenSSH | `Apache-2.0` / `BSD-2-Clause` | Host OS CLI invoked in `HostCleanEnv` |
| `ghdl` / `git` | GHDL / Git | `GPL-2.0-or-later` / `GPL-2.0-only` | `ghdl`: omitted from lightweight Core archive (optional Tools Overlay Pack or local CLI); `git`: host CLI in `HostCleanEnv` |
| Host Commercial EDA | Synopsys / Cadence / Siemens / IBM | `Proprietary` | Host-installed tools invoked in `HostCleanEnv` (not redistributed) |
