# 04 · 便携发行包装配与 FSDB 波形桥接

> [**English**](../en/04-packaging-and-fsdb-bridge.md) | [**简体中文**](./04-packaging-and-fsdb-bridge.md)  
> **核心文件**：[`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. 双包便携发行包装配流水线（`scripts/assemble-veda.sh`）

`scripts/assemble-veda.sh` 默认以 `--package-mode dual` 产出面向 CentOS 7.9+（免 root、免 FUSE）的可复现双包 Linux x86_64 归档：

1. **自动拉取并校验开源增强工具（`scripts/fetch-tools.sh --download`）**：自动获取/构建并洁净冒烟验证 Electron v33.4.11、`libslang v12.2` + 独立 `slang` CLI、Verible 静态格式化器、经 `scripts/extract-oss-cad-pack.py` 精简提取的自包含 OSS CAD Suite 运行时（`yosys`、`yosys-abc`、`yosys-smtbmc`、`yosys-slang` `slang.so`、`sby`、`btormc`、`bitwuzla`、`z3`、`ghdl`、`surfer`）以及 `rIC3`。
2. **构建 `CI-VeriCore`（`vericore-cli`）**：调用 `components/CI-VeriCore/scripts/package-release.sh`（自动复用 `tools/packs/slang/` 缓存），编译基线 x86-64、最小动态链接闭包的 `vericore-cli` 与 `vericore-daemon`。
3. **构建 `VPlatform` 便携运行时**：自动补齐 `components/VPlatform` 的 `pnpm install --frozen-lockfile`，调用 `components/VPlatform/packaging/runtime/build.sh`（支持 `--headless` 或 `tools/packs/electron/*.zip`）组装私有 `glibc` 加载器、Electron 微端、Rust `vplatform-host` 与 `vp-plugin-vericore`。
4. **产出轻量核心便携包（`dist/veda-<ver>-linux-x86_64.tar.gz`）**：组合 `VPlatform`、`plugins/vp-plugin-vericore/bin/{vericore-cli,vericore-daemon}`、`tools/wrappers/veda-fsdb-bridge`、品牌图标、许可文件及 `./veda` 顶层启动器（支持 `./veda`、`./veda --selfcheck`、`./veda --doctor-tools`、`./veda vericore ...`），校验零商业宿主工具与零增强工具膨胀。
5. **产出独立外部增强工具扩展包（`dist/veda-<ver>-tools-linux-x86_64.tar.gz`）**：将 `tools/packs/{oss-cad,permissive,ghdl,surfer}` 与 `licenses/tools-pack/` 打包在同一顶层目录 `veda-<ver>-linux-x86_64/` 下，与核心包同目录 `tar -xzf` 解压即可自动覆盖挂载全部 11 项开源增强工具（任一工具缺失即 fail-closed 报错）。
6. **生成统一 `dist/SHA256SUMS`**：同时校验两份标准 `.tar.gz` 归档（CentOS 7.9 原生 `tar 1.26` 无需 `zstd` 即可直接解压），并在本地 `dist/veda-<ver>-linux-x86_64/` 保留合并就绪目录供 `./bin/veda launch` 直接启动（另支持 `--package-mode core`、`--package-mode all-in-one` 及可选 `--also-zstd`）。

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
