# 02 · 16 项真实第三方增强工具挂载与发现手册

> [**English**](../en/02-toolchain-catalog-and-mounting.md) | [**简体中文**](./02-toolchain-catalog-and-mounting.md)  
> **单一事实来源**：[`manifests/components.toml`](../../manifests/components.toml) 与 [`manifests/versions.env`](../../manifests/versions.env)

---

## 1. 核心分析引擎挂载（在 `VPlatform` 中挂载 `CI-VeriCore`）

`VPlatform` 的 MIT 适配插件 `components/VPlatform/plugins/vp-plugin-vericore/src/index.ts` 通过中立 RPC `host/tool.resolve` 自动查找 `vericore-cli`：
- **环境变量覆盖**：`VPLATFORM_VERICORE_BIN`
- **随包 / 工具包相对路径**：`plugins/vp-plugin-vericore/bin/vericore-cli` 或 `tools/packs/vp-plugin-vericore/bin/vericore-cli`
- **拉起方式**：在 `PlatformBundledEnv` 中执行 `vericore-cli daemon --socket ${VP_SOCKET}`

开发环境下执行 `eval "$(./bin/veda env)"` 即可自动探测 `tools/packs/vp-plugin-vericore/bin/` 或 `components/CI-VeriCore/target/{release,debug}/` 并导出 `VPLATFORM_VERICORE_BIN`。

---

## 2. 构建与桌面运行时离线缓存（Tier A）

| 工具 ID | 锁定版本与 SHA-256 | 挂载槽 | 环境变量 | 上游源码钩子 |
| :--- | :--- | :--- | :--- | :--- |
| `electron-runtime` | `v33.4.11`（`212d431c...cee8a9`） | `tools/packs/electron/` | `VPLATFORM_ELECTRON_BIN`、`VPLATFORM_ELECTRON_DIR` | `components/VPlatform/packaging/runtime/stage-electron.sh` |
| `libslang-source` | `v12.2`（`29c8dee8...61b6ab`） | `tools/packs/slang/` | `VERICORE_SLANG_PREFIX`、`VERICORE_SLANG_TARBALL`、`VERICORE_SLANG_CACHE_DIR` | `components/CI-VeriCore/scripts/fetch-slang.sh` |

使用 SHA-256 强制校验离线挂载：
```bash
./bin/veda fetch-tools --tier permissive --offline-cache /path/to/offline-cache
```

---

## 3. SystemVerilog 代码格式化工具（Tier A — `CI-VeriCore` LSP）

`components/CI-VeriCore/crates/vericore-lsp/src/formatter.rs` 按严格优先级（`explicit > <exe_dir>/bin > local checkout > PATH > VERICORE_FORMATTER / VERICORE_FORMATTER_DIR`）探测 `["verible-verilog-format", "slang-format"]`：
- **`verible-format`**（`Apache-2.0`）：通过 `verible-verilog-format -` 经 stdin/stdout 管道安全格式化，内置超时强杀与 `EPIPE` 容错。
- **`slang-format`**（`MIT`）：同一发现链下的备选 IEEE 1800-2023 格式化工具。
- **挂载槽**：`tools/packs/permissive/bin/`（由 `bin/veda env` 与装配后的 `./veda` 启动器自动导出 `VERICORE_FORMATTER_DIR`）。

---

## 4. Tier-3 Auto-Formal 综合前端与求解器（Tier A — `CI-VeriCore` 形式化）

`components/CI-VeriCore/crates/vericore-formal/src/discovery.rs` 自动发现综合前端（`["yosys", "sby"]` 及 `slang.so`）与求解器（`["rIC3", "ric3", "btormc", "bitwuzla", "yosys-smtbmc", "z3"]`）：

| 工具 ID | 可执行文件 | 核心作用 | 环境变量 |
| :--- | :--- | :--- | :--- |
| `yosys` | `yosys`、`yosys-smtbmc` | RTL 综合为 BTOR2/SMT2 与 SMT-BMC 驱动 | `VERICORE_YOSYS`、`VERICORE_YOSYS_DIR` |
| `yosys-slang` | `slang.so` | Yosys 完整 SV-2017/2023 `read_slang` 前端插件 | `VERICORE_YOSYS_SLANG` |
| `symbiyosys` | `sby` | 独立形式化任务编排前端 | `VERICORE_YOSYS`、`VERICORE_YOSYS_DIR` |
| `ric3` | `rIC3`、`ric3` | 第一优先级 Rust 位级 IC3/PDR 硬件模型检验器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `boolector` | `btormc` | 字级 BTOR2 有界模型检验器（导出 VCD 反例） | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `bitwuzla` | `bitwuzla` | 位向量与数组 SMT 求解器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `z3` | `z3` | 通用 SMT2 定理证明器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |

从本地 OSS CAD Suite 或自建求解器目录一键挂载：
```bash
./bin/veda fetch-tools --tier permissive --from-dir /opt/oss-cad-suite/bin
```

---

## 5. 混合语言 VHDL 增强工具（Tier A 宽松 + Tier C GPL 自带）

`components/CI-VeriCore/crates/vericore-vhdl/src/discovery.rs` 始终默认启用内置纯 Rust VHDL-2008 接口解析器，并支持以下两种可选增强：
- **`vericore-vhdl-worker`**（`MIT OR Apache-2.0`，Tier A）：挂载在 `tools/packs/permissive/bin/` 的外部 JSON Worker（`vericore-vhdl-worker` / `rust_hdl_worker`，`VERICORE_VHDL_WORKER`）。
- **`ghdl`**（`GPL-2.0-or-later`，**Tier C BYOT**）：可选 `ghdl -a` 语法/语义检查器，仅在 `HostCleanEnv` 下通过 `VERICORE_GHDL` 或宿主 `PATH` 调用，绝不打入默认发行包；本机显式挂载命令：
  ```bash
  ./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot --from-dir /opt/ghdl/bin
  ```

---

## 6. 版本控制、远程 SSH、波形与商业 EDA 桥接

- **`subversion-and-ssh`**（`Apache-2.0` / `BSD-2-Clause`，Tier A `HostCleanEnv`）：由 `VPlatform/crates/vp-vcs` 在剥离 `LD_LIBRARY_PATH` 后调用的宿主 `svn`，以及 `shells/{micro-client,tauri}` 远程零端口 `--stdio-mux` 会话调用的宿主 `ssh`。
- **`ghdl-and-host-git`**（宿主 `git` 为 `GPL-2.0-only`，Tier C `HostCleanEnv`）：由 `VPlatform/crates/vp-vcs` 直接调用宿主操作系统自带的 `git`，绝不打包再分发。
- **`surfer-wcp`**（`MPL-2.0`，Tier B `HostCleanEnv`）：与 `VPlatform/packages/plugin-waveform/src/wcpBridge.ts` 通过 WCP JSON 协议联动的外部波形查看器（`VEDA_SURFER_BIN` / `tools/packs/weak-copyleft/bin`）。
- **`commercial-eda-host`**（`Proprietary`，Tier D `HostCleanEnv`）：
  - **`.fsdb` 波形**：通过 `VPlatform` 的 `host/wave.registerBackend` 注册 `tools/wrappers/veda-fsdb-bridge`，在 `HostCleanEnv` 中安全调用宿主 `fsdb2vcd`。
  - **SpyGlass 基线对拍**：直接通过 `vericore-cli baseline-diff --vericore-json ... --baseline moresimple.rpt` 比对差异。
  - **VCS / Verdi / Xcelium / LSF**：在 `VPlatform` 内置 `plugin-terminal` 终端中运行，完整还原宿主 `VP_ORIG_*` 环境与 License 设置。
