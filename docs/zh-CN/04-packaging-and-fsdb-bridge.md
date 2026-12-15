# 04 · 便携发行包装配与 FSDB 波形桥接

> [**English**](../en/04-packaging-and-fsdb-bridge.md) | [**简体中文**](./04-packaging-and-fsdb-bridge.md)  
> **核心文件**：[`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. 便携发行包装配流水线（`scripts/assemble-veda.sh`）

`scripts/assemble-veda.sh` 按六步产出面向 CentOS 7.9+（免 root、免 FUSE）的自包含可复现 Linux x86_64 归档：

1. **构建 `CI-VeriCore`（`vericore-cli`）**：调用 `components/CI-VeriCore/scripts/package-release.sh`（自动复用 `tools/packs/slang/` 离线缓存），编译基线 x86-64、最小动态链接闭包的 `vericore-cli` 与 `vericore-daemon`。
2. **构建 `VPlatform` 便携运行时**：调用 `components/VPlatform/packaging/runtime/build.sh`（支持 `--headless` 或本地 `tools/packs/electron/*.zip`），组装高版本私有 `glibc` 加载器、Electron 微端、Rust `vplatform-host` 与 `vp-plugin-vericore`。
3. **组装统一目录**：将 `VPlatform` 基础包解压至 `dist/veda-<ver>-linux-x86_64/`，并把 `vericore-cli` / `vericore-daemon` 直接安装到 `plugins/vp-plugin-vericore/bin/`。
4. **挂入工具包与 FSDB 桥**：复制已就绪的 `tools/packs/permissive/`、`tools/wrappers/veda-fsdb-bridge`、品牌图标及许可文件。
5. **校验归档内容**：确认无宿主专属二进制（`ghdl`、`vcs`、`verdi`、`fsdb2vcd`、`spyglass`、`xrun`）混入便携包。
6. **生成 `./veda` 启动器与 `.tar.zst` + `SHA256SUMS`**：生成顶层 `./veda` 入口，自动配置 `VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER_DIR`、`VERICORE_YOSYS_DIR`、`VERICORE_FORMAL_SOLVER_DIR`、`VERICORE_YOSYS_SLANG` 与 `VEDA_FSDB_BRIDGE_BIN`（始终尊重用户显式环境变量覆盖）后 `exec` 启动 `./vplatform "$@"`。

---

## 2. `.fsdb` / `.vcd` 波形桥接侧车（`tools/wrappers/veda-fsdb-bridge`）

`VPlatform/crates/vp-wave/src/external_backend.rs` 开放了基于 `stdin`/`stdout` `Content-Length: <bytes>\r\n\r\n<json>` JSON-RPC 2.0 的零端口 `SubprocessWaveBackend` 协议。`tools/wrappers/veda-fsdb-bridge` 以纯 Python 3 实现该协议：

| JSON-RPC 方法 | 请求参数 | 返回数据结构 |
| :--- | :--- | :--- |
| `wave/open` | `{ "path": "<.fsdb 或 .vcd>" }` | `{ "format", "timescale", "timescale_fs", "min_time_ps", "max_time_ps", "scope_count", "signal_count" }` |
| `wave/listScopes` | `{ "parent_path": null \| "tb_top" }` | `{ "scopes": [{ "name", "full_path", "kind", "children_count", "signal_count" }] }` |
| `wave/listSignals` | `{ "scope_path", "filter", "offset", "limit" }` | `{ "total", "signals": [{ "handle_id", "name", "full_path", "width", "var_type" }] }` |
| `wave/queryValuesAtTime` | `{ "paths": [...], "time_ps": 10000, "format": "hex" }` | `{ "values": { "tb_top.dut.data": "0xA5" } }`（完整保留四态 `X`/`Z`） |
| `wave/queryTransitions` | `{ "paths": [...], "start_time_ps", "end_time_ps", "format" }` | `{ "tracks": [{ "handle_id", "path", "width", "initial_value", "transitions": [[t, v], ...] }] }` |
| `wave/close` | `{}` | `{ "closed": true }`（自动清理临时转换文件） |

以 `env_mode: "host-clean"` 注册至 `vplatform-host`（`host/wave.registerBackend`）后，打开 `.fsdb` 时会自动调用宿主本机 `fsdb2vcd` 完成转换，并直接接入 `VPlatform` 的波形 / 原理图 / 源码三窗实时反标。

---

## 3. 扩展外部插件（`$VPLATFORM_PLUGIN_PATH`）

后续基于 `VPlatform` 离线插件 SDK（`vplatform-sdk-<ver>.tar.gz`）开发的独立 `.vpext` 外部插件，只需解压到 `$VPLATFORM_PLUGIN_PATH`（如团队共享只读 NFS 目录）或 `~/.vplatform/plugins/`，工作台启动时即自动发现加载，无需重编 `VEDA`。
