# VEDA 本地工具挂载槽与波形桥接器（`tools/`）

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

本目录用于存放已被 Git 忽略的本地增强工具挂载槽（`tools/packs/`）以及内置 `.fsdb`/`.vcd` 波形桥接脚本（`tools/wrappers/`）。

---

## 1. `tools/packs/` — 本地增强工具与离线缓存目录（已被 Git 忽略）

可通过 `./bin/veda fetch-tools` 在本地挂载可选增强工具或离线缓存归档：

```text
tools/packs/
├── permissive/
│   ├── bin/                       # verible-verilog-format、slang-format、yosys、yosys-smtbmc、sby、rIC3、btormc、bitwuzla、z3、vericore-vhdl-worker
│   └── share/yosys/plugins/
│       └── slang.so               # 可选 yosys-slang SV 前端插件
├── electron/                      # 经 SHA-256 校验的 Electron v33.4.11 ZIP 或解压目录
├── slang/                         # 经 SHA-256 校验的 libslang v12.2 源码包（用于离线编译 CI-VeriCore）
├── vp-plugin-vericore/
│   └── bin/                       # vericore-cli / vericore-daemon（也可通过 VPLATFORM_VERICORE_BIN 指定）
└── surfer/
    └── bin/                       # 可选 surfer WCP 波形查看器
```

可选本地 `ghdl` 可通过 `./bin/veda fetch-tools --scope local-vhdl --from-dir <目录>` 放入 `~/.veda/local-tools/bin`，或直接从宿主 `PATH` / `VERICORE_GHDL` 自动发现。

---

## 2. `tools/wrappers/veda-fsdb-bridge` — `.fsdb` / `.vcd` JSON-RPC 波形侧车

`tools/wrappers/veda-fsdb-bridge` 实现 `VPlatform/crates/vp-wave/src/external_backend.rs` 的 `SubprocessWaveBackend` 协议（`stdin`/`stdout` `Content-Length` JSON-RPC 2.0，零监听端口）：
- 支持方法：`wave/open`、`wave/listScopes`、`wave/listSignals`、`wave/queryValuesAtTime`、`wave/queryTransitions`、`wave/close`。
- 打开 `.fsdb` 时在 `HostCleanEnv` 中调用本机 `fsdb2vcd`（或 `$VEDA_FSDB2VCD_BIN`），将精确四态（`0`/`1`/`X`/`Z`）信号值与跳变直接接入 `VPlatform` 的波形、原理图与源码反标；同时原生支持直接读取 `.vcd`。
