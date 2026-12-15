# 02 · 外部增强工具配置手册

> [**English**](../en/02-toolchain-catalog-and-mounting.md) | [**简体中文**](./02-toolchain-catalog-and-mounting.md)  
> **注册清单**：[`manifests/components.toml`](../../manifests/components.toml) 与 [`manifests/versions.env`](../../manifests/versions.env)

---

## 1. 核心引擎接线（在 `VPlatform` 中挂载 `CI-VeriCore`）

`VPlatform` 的 `vp-plugin-vericore` 适配层通过中立 RPC `host/tool.resolve` 自动查找 `vericore-cli`：
- **环境变量指定**：`VPLATFORM_VERICORE_BIN`
- **随包 / 本地工具包路径**：`plugins/vp-plugin-vericore/bin/vericore-cli` 或 `tools/packs/vp-plugin-vericore/bin/vericore-cli`
- **拉起命令**：在 `PlatformBundledEnv` 中执行 `vericore-cli daemon --socket ${VP_SOCKET}`

源码环境下运行 `eval "$(./bin/veda env)"` 会自动检测 `tools/packs/vp-plugin-vericore/bin/` 或 `components/CI-VeriCore/target/{release,debug}/` 并导出 `VPLATFORM_VERICORE_BIN`。

---

## 2. 离线运行时与编译器前端缓存

| 工具 ID | 锁定版本与 SHA-256 | 挂载目录 | 环境变量 | 上游调用位置 |
| :--- | :--- | :--- | :--- | :--- |
| `electron-runtime` | `v33.4.11`（`212d431c...cee8a9`） | `tools/packs/electron/` | `VPLATFORM_ELECTRON_BIN`、`VPLATFORM_ELECTRON_DIR` | `components/VPlatform/packaging/runtime/stage-electron.sh` |
| `libslang-source` | `v12.2`（`29c8dee8...61b6ab`） | `tools/packs/slang/` | `VERICORE_SLANG_PREFIX`、`VERICORE_SLANG_TARBALL`、`VERICORE_SLANG_CACHE_DIR` | `components/CI-VeriCore/scripts/fetch-slang.sh` |

联网自动拉取、构建并校验全套开源增强工具（Electron、`libslang` + `slang` CLI、Verible、OSS CAD Suite 形式化/综合/`ghdl`/`surfer` 精简闭包及 `rIC3`），或离线校验挂载：
```bash
./bin/veda fetch-tools --download
# 离线内网校验并挂载：
./bin/veda fetch-tools --scope pack --offline-cache /path/to/offline-cache
```

---

## 3. SystemVerilog 代码格式化工具（`CI-VeriCore` LSP & `VEdit`）

`components/CI-VeriCore/crates/vericore-lsp/src/formatter.rs` 按顺序探测 `["verible-verilog-format", "slang-format"]`：
- **`verible-format`**：经 stdin/stdout 管道调用 `verible-verilog-format -`，内置超时强杀与断管保护。
- **`slang-format`**：备选 IEEE 1800-2023 SystemVerilog 格式化器。
- **挂载目录**：`tools/packs/permissive/bin/`（由 `./bin/veda env` 与 `./veda` 自动导出 `VERICORE_FORMATTER_DIR`）。

---

## 4. Tier-3 自动形式化综合前端与求解器

`components/CI-VeriCore/crates/vericore-formal/src/discovery.rs` 自动发现综合前端（`["yosys", "sby"]` 及 `slang.so`）与求解器（`["rIC3", "ric3", "btormc", "bitwuzla", "yosys-smtbmc", "z3"]`）：

| 工具 ID | 可执行文件 | 能力说明 | 环境变量 |
| :--- | :--- | :--- | :--- |
| `yosys` | `yosys`、`yosys-smtbmc` | RTL 综合至 BTOR2/SMT2 及 SMT-BMC 驱动 | `VERICORE_YOSYS`、`VERICORE_YOSYS_DIR` |
| `yosys-slang` | `slang.so` | Yosys 完整 SV-2017/2023 `read_slang` 前端插件 | `VERICORE_YOSYS_SLANG` |
| `symbiyosys` | `sby` | 独立形式化编排前端 | `VERICORE_YOSYS`、`VERICORE_YOSYS_DIR` |
| `ric3` | `rIC3`、`ric3` | 首选 Rust 位级 IC3/PDR 硬件模型检验器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `boolector` | `btormc` | 字级 BTOR2 有界模型检验器（产出 VCD 反例） | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `bitwuzla` | `bitwuzla` | 位向量与数组 SMT 求解器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |
| `z3` | `z3` | 通用 SMT2 定理证明器 | `VERICORE_FORMAL_SOLVER`、`VERICORE_FORMAL_SOLVER_DIR` |

联网一键提取并验证，或从本地目录挂载：
```bash
./bin/veda fetch-tools --download
# 或离线从本地目录挂载：
./bin/veda fetch-tools --scope pack --from-dir /opt/oss-cad-suite/bin
```

---

## 5. 混合语言 VHDL 增强工具

`CI-VeriCore` 默认始终启用内置纯 Rust VHDL-2008 解析器，并可选挂接以下增强检查：
- **`vericore-vhdl-worker`**（`vericore-vhdl-worker` / `rust_hdl_worker`）：外部 JSON Worker，放于 `tools/packs/permissive/bin/`（`VERICORE_VHDL_WORKER`）。
- **`ghdl`**：通过 `./bin/veda fetch-tools --download` 已直接打入独立外部增强工具扩展包（`tools/packs/ghdl/bin/ghdl`，内含 `tools/packs/oss-cad/lib/ghdl` 预编译 IEEE VHDL-93/08 标准库），同时也支持通过 `VERICORE_GHDL`、`~/.veda/local-tools/bin` 或宿主 `PATH` 覆盖：
  ```bash
  ./bin/veda fetch-tools --scope local-vhdl --from-dir /opt/ghdl/bin
  ```

---

## 6. 版本控制、远程 SSH、波形与商业宿主工具

- **Git & Subversion（`git`、`svn`）**：由 `VPlatform/crates/vp-vcs` 在 `HostCleanEnv` 中调用，支撑工作区状态、历史记录、差异对比与三栏可视化 SVN 冲突合并。
- **OpenSSH（`ssh`）**：支撑零端口远程算力连接（`vplatform-host serve --stdio-mux`）。
- **Surfer（`surfer`）**：可选外部 WCP 波形查看器，与 `plugin-waveform` 游标/层次联动（`VEDA_SURFER_BIN` / `tools/packs/surfer/bin`）。
- **宿主商业 EDA（`fsdb2vcd`、`verdi`、`spyglass`、`vcs`、`xrun`、`bsub`）**：
  - 经 `tools/wrappers/veda-fsdb-bridge` 在 `HostCleanEnv` 中调用宿主 `fsdb2vcd` 打开 **`.fsdb`** 波形；
  - 使用 `vericore-cli baseline-diff` 与 **SpyGlass** `moresimple.rpt` 报告逐条比对；
  - 在内置 `plugin-terminal` 终端中完整还原宿主 `VP_ORIG_*` 环境直接运行 **VCS / Verdi / Xcelium / LSF**。
