# Third-Party Notices & Four-Tier License Isolation Inventory

> [**English**](./THIRD_PARTY_NOTICES.md) | [**简体中文**](./THIRD_PARTY_NOTICES.zh-CN.md)

`VEDA` itself (its integrator CLI, manifests, clean-room wrappers, brand assets, and bilingual documentation) is licensed under the **[MIT License](./LICENSE)** (Copyright © 2026 Harold Zhao).

`VEDA` is strictly an **OS-process-isolated integrator ("mere aggregation")**. It contains **zero** static or dynamic library linkage into LGPL, GPL, or commercial binaries. Every integrated component retains its own upstream license and communicates strictly over documented IPC protocols (`Unix Domain Socket` JSON-RPC 2.0, `stdin`/`stdout` `Content-Length` pipes, CLI invocations, or standard file artifacts).

---

## 1. Core Integrated Submodules

| Component | Repository | License | Isolation Boundary | User Replacement Hook |
| :--- | :--- | :--- | :--- | :--- |
| **VPlatform** (`v0.1.0`) | `https://github.com/HaroldZ32/VPlatform` | `MIT` | Core workbench & portable Linux runtime | N/A (permissive) |
| **CI-VeriCore** (`v0.1.1`) | `https://github.com/HaroldZ32/CI-VeriCore` | `LGPL-2.1-only` | Standalone executable (`vericore-cli`) over `Unix Domain Socket` LSP/JSON-RPC 2.0 | `VPLATFORM_VERICORE_BIN` or replace `plugins/vp-plugin-vericore/bin/vericore-cli` |

Upstream dependency notices for `VPlatform` (including Electron `v33.4.11` MIT + Chromium notices and build-host Linux system library provenance) live in [`components/VPlatform/THIRD_PARTY_NOTICES.md`](./components/VPlatform/THIRD_PARTY_NOTICES.md).

---

## 2. Tier A — Permissive Enhancement Tools (`MIT` / `Apache-2.0` / `ISC` / `BSD`)

| Tool | Upstream Project | SPDX License | Integration Boundary |
| :--- | :--- | :--- | :--- |
| `electron` (`v33.4.11`) | Electron / Chromium | `MIT` (+ Chromium notices) | Portable desktop Micro-Client shell (`shell/electron/`) |
| `libslang` (`v12.2`) | MikePopoloski `slang` | `MIT` | Linked only inside `CI-VeriCore` (`vericore-slang-bridge`) |
| `verible-verilog-format` | ChipsAlliance Verible | `Apache-2.0` | Pipe-safe formatter subprocess (`VERICORE_FORMATTER`) |
| `slang-format` | Slang Formatter | `MIT` | Pipe-safe formatter subprocess (`VERICORE_FORMATTER`) |
| `yosys` / `yosys-smtbmc` | YosysHQ Yosys | `ISC` | Formal synthesis & SMT-BMC subprocess (`VERICORE_YOSYS`) |
| `yosys-slang` (`slang.so`) | YosysHQ / Povik `yosys-slang` | `MIT` | Optional Yosys SV frontend module (`VERICORE_YOSYS_SLANG`) |
| `sby` | YosysHQ SymbiYosys | `ISC` | Formal orchestrator subprocess (`VERICORE_YOSYS`) |
| `rIC3` | `gipsyh/rIC3` | `Apache-2.0 OR MIT` | Bit-level IC3/PDR formal solver subprocess (`VERICORE_FORMAL_SOLVER`) |
| `btormc` | Boolector | `MIT` | BTOR2 bounded model checker subprocess (`VERICORE_FORMAL_SOLVER`) |
| `bitwuzla` | Bitwuzla SMT Solver | `MIT` | SMT solver subprocess (`VERICORE_FORMAL_SOLVER`) |
| `z3` | Microsoft Z3 | `MIT` | SMT2 theorem prover subprocess (`VERICORE_FORMAL_SOLVER`) |
| `vericore-vhdl-worker` | External JSON VHDL worker | `MIT OR Apache-2.0` | Optional JSON stdin/stdout VHDL worker (`VERICORE_VHDL_WORKER`) |
| `svn` / `ssh` | Apache Subversion / OpenSSH | `Apache-2.0` / `BSD-2-Clause` | Host OS CLI invoked in `HostCleanEnv` (not redistributed) |

---

## 3. Tier B — Weak-Copyleft Process-Isolated Tools (`LGPL` / `MPL`)

| Tool | Upstream Project | SPDX License | Integration Boundary & Swap Freedom |
| :--- | :--- | :--- | :--- |
| `vericore-cli` | `CI-VeriCore` | `LGPL-2.1-only` | Standalone executable over `Unix Domain Socket`; freely replaceable via `VPLATFORM_VERICORE_BIN` |
| `surfer` | Surfer Project | `MPL-2.0` | External WCP waveform viewer over WCP JSON; freely replaceable via `VEDA_SURFER_BIN` |

---

## 4. Tier C — Strong-Copyleft BYOT Tools (`GPL-2.0+`, Never Bundled)

| Tool | SPDX License | Policy |
| :--- | :--- | :--- |
| `ghdl` | `GPL-2.0-or-later` | **Never bundled** in default VEDA archives (`redistribute_in_default_bundle = false`). Discovered from user host `PATH`, `VERICORE_GHDL`, or explicit user-local opt-in (`~/.veda/optin-gpl/bin`). |
| `git` | `GPL-2.0-only` | **Never bundled**. Invoked strictly from user host OS `PATH` in `HostCleanEnv` by `VPlatform/crates/vp-vcs`. |

---

## 5. Tier D — Proprietary / Commercial Enterprise EDA Tools (Zero Redistribution)

`VEDA` contains **zero** commercial headers, libraries, `.lib`/`.libdb` files, `.fsdb` traces, or vendor binaries (`fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub`). Interoperability happens exclusively at runtime on licensed user workstations via scrubbed `HostCleanEnv` subprocesses (`tools/wrappers/veda-fsdb-bridge`, `vericore-cli baseline-diff`, and `plugin-terminal`).
