# 01 · 四级开源协议隔离与合规架构

> [**English**](../en/01-license-isolation-and-compliance.md) | [**简体中文**](./01-license-isolation-and-compliance.md)  
> **门禁命令**：`bash scripts/gates.sh --job license-isolation`（`scripts/check-license-isolation.mjs`）

---

## 1. 为什么将 VEDA 定位为“集成器”可彻底避免开源协议传染

数字 IC 工具链天然混合了 MIT（`VPlatform`）、LGPL-2.1（`CI-VeriCore`）、ISC/Apache-2.0/MIT 形式化与格式化工具（`yosys`、`verible`、`rIC3`、`z3`）、MPL-2.0（`surfer`）、可选 GPL-2.0+ 工具（`ghdl`、宿主 `git`）以及商业闭源 EDA（`VCS`、`Verdi`、`SpyGlass`）。若将其编译链接为单一单体二进制，必将触发严重的开源协议冲突。

**VEDA 通过“纯进程隔离集成器（Mere Aggregation / 纯粹聚合）”架构从根源上消除协议传染风险**：

1. **跨协议零静态/动态链接**：
   - `VEDA` 自身不含任何与 `CI-VeriCore`、`ghdl`、`yosys` 或商业 SDK 链接的 Rust/C/C++ 代码。
   - `VPlatform` 内部由 `cargo-deny`（`deny.toml`）强制守卫 MIT 边界，并在私有 Linux 运行时装配脚本（`packaging/runtime/assemble-runtime.sh`）中明确拉黑 `libreadline`、`libbfd`、`libfftw3`、`libgmp`、`libmpfr` 等 Copyleft 动态库。
2. **严格限定为公开文档化的 OS 进程 IPC（`coupling_mode = "os-subprocess"`）**：
   - `VPlatform` 与 `CI-VeriCore` 仅通过 `0700` 私有 `Unix Domain Socket` 传输标准 **LSP 3.17 + `vericore/*` JSON-RPC 2.0** 报文。
   - `CI-VeriCore` 调用格式化工具（`verible-verilog-format` / `slang-format`）、形式化求解器（`yosys` / `sby` / `rIC3` / `btormc` / `bitwuzla` / `z3`）及可选 VHDL 工具（`vericore-vhdl-worker` / `ghdl`）全部走独立子进程（`stdin`/`stdout` 管道或临时 `.btor2`/`.smt2`/`.vcd` 文件）。
   - `VPlatform/crates/vp-wave` 与 `tools/wrappers/veda-fsdb-bridge` 通过零端口 `stdin`/`stdout` `Content-Length` JSON-RPC 2.0 通信，`veda-fsdb-bridge` 再在 `HostCleanEnv` 中作为独立子进程调用宿主 `fsdb2vcd`。
3. **完整保留 LGPL-2.1 用户自由替换权**：
   - GNU LGPL v2.1 要求用户始终有权修改并替换 LGPL 组件。
   - 由于 `vericore-cli` 作为独立可执行文件分发（绝不静态链接），且 `VPlatform` 支持通过 `VPLATFORM_VERICORE_BIN` 或直接覆盖 `plugins/vp-plugin-vericore/bin/vericore-cli` 替换，用户无需重新编译 `VPlatform` 或 `VEDA` 即可自由替换自建版 `CI-VeriCore`。
   - `assemble-veda.sh` 在装配包内同步附带 `CI-VeriCore` 的 `LICENSE-LGPL-2.1` 与 `MANIFEST.txt`（记录精确提交 SHA 与 `libslang` 版本）以及 `THIRD_PARTY_NOTICES-VEDA.md`。

---

## 2. 四级开源协议隔离环（Four-Tier Compliance Ring）

| 合规层级 | 清单枚举值 | 涵盖许可 | 默认发行包策略 | 运行环境 | 对应组件 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier A** | `tier-a-permissive` | MIT、Apache-2.0、BSD、ISC | 可附带声明打入 `tools/packs/` | `PlatformBundledEnv`（`svn`/`ssh` 走 `HostCleanEnv`） | `VPlatform`、`electron`、`libslang`、`verible-verilog-format`、`slang-format`、`yosys`、`yosys-slang`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`、宿主 `svn`/`ssh` |
| **Tier B** | `tier-b-weak-copyleft` | LGPL-2.1-only、MPL-2.0 | 独立可执行程序 + 独立许可声明 + 替换环境变量 | `PlatformBundledEnv` / `HostCleanEnv` | `CI-VeriCore`（`VPLATFORM_VERICORE_BIN`）、`surfer`（`VEDA_SURFER_BIN`） |
| **Tier C** | `tier-c-gpl-byot` | GPL-2.0+、GPL-3.0+ | **严禁进入默认发行包**（`redistribute_in_default_bundle = false`） | `HostCleanEnv` | `ghdl`（`VERICORE_GHDL` / `~/.veda/optin-gpl/bin`）、宿主 `git` |
| **Tier D** | `tier-d-commercial` | Proprietary（商业闭源） | **严禁入库与再分发**（`redistribute_in_default_bundle = false`） | **强制 `HostCleanEnv`** | `fsdb2vcd`、`verdi`、`spyglass`、`vcs`、`xrun`、`bsub` |

---

## 3. 代码级强制门禁与负控证伪测试

`VEDA` 的协议隔离并非停留在口头文档，而是由三道自动化防线强制守卫：

1. **`scripts/check-license-isolation.mjs`（`bash scripts/gates.sh --job license-isolation`）**：
   - 校验根目录 `LICENSE` 为 MIT，且 `[integrator].architecture == "process-isolated-aggregator"`。
   - 逐条审计 `manifests/components.toml` 的 2 个子模块与 16 项工具，核验 SPDX 标识、合规层级、强制 `coupling_mode = "os-subprocess"`、LGPL 组件的 `replaceable_env_var` 以及 `upstream_hook` 真实源码存在性。
   - 每次 CI 必跑 **4 项负控证伪自测**，证明违规配置必然红灯阻断：
     - **NC-1**：任意 `GPL`/`AGPL` 工具被标为 `redistribute_in_default_bundle = true`；
     - **NC-2**：任意商业工具被配置为 `env_mode = "platform-bundled"`；
     - **NC-3**：任意工具声明 `coupling_mode = "static-link"`；
     - **NC-4**：任意工具缺失 `spdx_license` 或使用非法 `isolation_tier`。
2. **`scripts/fetch-tools.sh`（`--ack-gpl-byot` 强拦截）**：
   - 未显式传入 `--ack-gpl-byot` 时拒绝执行 `--tier optin-gpl`，且仅将 `ghdl` 写入用户本地 `~/.veda/optin-gpl/bin`，绝不写入 `tools/packs/`。
   - 无条件拒绝 `--tier commercial` / `--tier proprietary`。
3. **`scripts/assemble-veda.sh`（发行包零 GPL 扫描）**：
   - 打包 `.tar.zst` 前自动扫描装配目录，一旦发现任何 GPL（`ghdl`）或商业二进制（`vcs`、`verdi`、`fsdb2vcd`、`spyglass`、`xrun`）立即中止构建。
