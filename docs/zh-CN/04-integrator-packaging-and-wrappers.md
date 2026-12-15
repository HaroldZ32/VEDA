# 04 · 集成器发行包装配与净室桥接指南

> [**English**](../en/04-integrator-packaging-and-wrappers.md) | [**简体中文**](./04-integrator-packaging-and-wrappers.md)  
> **核心文件**：[`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. `scripts/assemble-veda.sh` 六阶段装配流水线

在不改动 `components/VPlatform` 与 `components/CI-VeriCore` 任何一行源码的前提下，`scripts/assemble-veda.sh` 按以下六阶段完成可复现装配：

1. **构建 `CI-VeriCore`（`vericore-cli`）**：调用 `components/CI-VeriCore/scripts/package-release.sh`（自动识别 `tools/packs/slang/` 离线缓存），编译兼容基线 x86-64 与最小动态链接闭包的 `vericore-cli` 与 `vericore-daemon`。
2. **构建 `VPlatform` 便携运行时**：调用 `components/VPlatform/packaging/runtime/build.sh`（支持 `--headless` 或本地 `tools/packs/electron/*.zip`），打包高版本私有 `glibc` 加载器、Electron 微端、Rust `vplatform-host` 与 MIT `vp-plugin-vericore` 适配层。
3. **拼装统一目录布局**：将 `VPlatform` 基础包解压至 `dist/veda-<ver>-linux-x86_64/`，并将 `vericore-cli` / `vericore-daemon` 放入 `plugins/vp-plugin-vericore/bin/`，同步附带 `licenses/ci-vericore/LICENSE-LGPL-2.1` 与 `MANIFEST.txt`。
4. **挂载 Tier A 宽松工具包与净室桥**：将已就绪的 `tools/packs/permissive/`、`tools/wrappers/veda-fsdb-bridge`、品牌图标及 `THIRD_PARTY_NOTICES-VEDA.md` 纳入装配目录。
5. **失败闭环零 GPL / 零商业污染扫描**：打包 `.tar.zst` 前全量扫描装配目录，若检测到 `ghdl`、`vcs`、`verdi`、`fsdb2vcd`、`spyglass` 或 `xrun` 立即中止构建。
6. **生成顶层 `./veda` 启动器与可复现 `.tar.zst` + `SHA256SUMS`**：生成 `./veda` 入口，在不覆盖用户显式环境变量的前提下自动接线 `VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER_DIR`、`VERICORE_YOSYS_DIR`、`VERICORE_FORMAL_SOLVER_DIR`、`VERICORE_YOSYS_SLANG` 与 `VEDA_FSDB_BRIDGE_BIN`，再 `exec` 移交 `./vplatform "$@"`。

---

## 2. 净室 `.fsdb` / `.vcd` 波形侧车协议（`tools/wrappers/veda-fsdb-bridge`）

`VPlatform/crates/vp-wave/src/external_backend.rs` 开放了基于 `stdin`/`stdout` `Content-Length: <bytes>\r\n\r\n<json>` JSON-RPC 2.0 帧的零端口 `SubprocessWaveBackend` 协议。`tools/wrappers/veda-fsdb-bridge` 以纯 Python 3 在 MIT 许可下净室实现该协议：

| JSON-RPC 方法 | 请求参数 | 返回数据结构 |
| :--- | :--- | :--- |
| `wave/open` | `{ "path": "<.fsdb 或 .vcd>" }` | `{ "format", "timescale", "timescale_fs", "min_time_ps", "max_time_ps", "scope_count", "signal_count" }` |
| `wave/listScopes` | `{ "parent_path": null \| "tb_top" }` | `{ "scopes": [{ "name", "full_path", "kind", "children_count", "signal_count" }] }` |
| `wave/listSignals` | `{ "scope_path", "filter", "offset", "limit" }` | `{ "total", "signals": [{ "handle_id", "name", "full_path", "width", "var_type" }] }` |
| `wave/queryValuesAtTime` | `{ "paths": [...], "time_ps": 10000, "format": "hex" }` | `{ "values": { "tb_top.dut.data": "0xA5" } }`（完整保留四态 `X`/`Z`） |
| `wave/queryTransitions` | `{ "paths": [...], "start_time_ps", "end_time_ps", "format" }` | `{ "tracks": [{ "handle_id", "path", "width", "initial_value", "transitions": [[t, v], ...] }] }` |
| `wave/close` | `{}` | `{ "closed": true }`（自动清理临时转换文件） |

在 `vplatform-host` 中以 `env_mode: "host-clean"` 通过 `host/wave.registerBackend` 注册后，即可在纯净宿主环境下安全调用本机 `fsdb2vcd`，实现零商业库链接与零许可污染。

---

## 3. 挂载未来外部插件（`$VPLATFORM_PLUGIN_PATH`）

待后续独立仓库开发并发布外部扩展插件（如未来基于 `VPlatform` 离线 SDK `vplatform-sdk-<ver>.tar.gz` 产出的 Scala HDL 或 Python `cocotb` 插件 `.vpext` 包）后，只需将其解压放入 `$VPLATFORM_PLUGIN_PATH` 或 `~/.vplatform/plugins/`，`VPlatform` 启动时即可自动发现加载，无需改动 `VEDA` 核心结构。
