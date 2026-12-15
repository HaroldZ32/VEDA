# VEDA 本地工具挂载槽与波形桥接器（`tools/`）

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

本目录用于存放已被 Git 忽略的本地增强工具挂载槽（`tools/packs/`）以及内置 `.fsdb`/`.vcd` 波形桥接脚本（`tools/wrappers/`）。

---

## 1. `tools/packs/` — 本地增强工具与离线缓存目录（已被 Git 忽略）

可通过 `./bin/veda fetch-tools --download` 自动下载构建并冒烟验证全套开源增强工具（离线内网也可使用 `--from-dir` / `--offline-cache`）：

```text
tools/packs/
├── oss-cad/                       # 精简提取的自包含 YosysHQ OSS CAD Suite 运行时（含 ld-linux、lib、py3bin、share/yosys、lib/ghdl）
├── permissive/
│   ├── bin/                       # verible-verilog-format、slang、yosys、yosys-abc、yosys-smtbmc、sby、rIC3、ric3、btormc、bitwuzla、z3
│   ├── libexec/ & lib/            # 经私有加载器封装的可执行载荷（slang、rIC3）
│   └── share/yosys/plugins/
│       └── slang.so               # yosys-slang SV-2017/2023 前端插件
├── ghdl/
│   └── bin/                       # ghdl（含 oss-cad/lib/ghdl 预编译 IEEE VHDL-2008 标准库）
├── surfer/
│   └── bin/                       # surfer WCP 波形查看器（CentOS 7.9+ 私有加载器封装）
├── electron/                      # 经 SHA-256 校验的 Electron v33.4.11 ZIP
├── slang/                         # 经 SHA-256 校验的 libslang v12.2 源码包（用于离线编译 CI-VeriCore）
└── licenses/                      # 上游许可声明（打包进 licenses/tools-pack/）
```

运行默认双包模式的 `./bin/veda assemble --full` 时，上述工具会自动打包进独立扩展覆盖包 `dist/veda-<ver>-tools-linux-x86_64.tar.gz`（CentOS 7.9 原生 `tar -xzf` 解压）；本机也可继续通过 `~/.veda/local-tools/bin`、宿主 `PATH` 或 `VERICORE_GHDL` 显式覆盖 `ghdl`。

---

## 2. `tools/wrappers/veda-fsdb-bridge` — `.fsdb` / `.vcd` JSON-RPC 波形侧车

`tools/wrappers/veda-fsdb-bridge` 实现 `VPlatform/crates/vp-wave/src/external_backend.rs` 的 `SubprocessWaveBackend` 协议（`stdin`/`stdout` `Content-Length` JSON-RPC 2.0，零监听端口）：
- 支持方法：`wave/open`、`wave/listScopes`、`wave/listSignals`、`wave/queryValuesAtTime`、`wave/queryTransitions`、`wave/close`。
- 打开 `.fsdb` 时在 `HostCleanEnv` 中调用本机 `fsdb2vcd`（或 `$VEDA_FSDB2VCD_BIN`），将精确四态（`0`/`1`/`X`/`Z`）信号值与跳变直接接入 `VPlatform` 的波形、原理图与源码反标；同时原生支持直接读取 `.vcd`。
