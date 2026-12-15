# VEDA 工具挂载槽与净室适配器说明（`tools/`）

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

本目录严格区分 **已被 Git 忽略的第三方工具本地挂载槽（`tools/packs/`）** 与 **MIT 许可的净室集成桥接脚本（`tools/wrappers/`）**。

---

## 1. `tools/packs/` — 离线增强工具挂载槽（已被 Git 忽略）

严禁将下载或编译好的第三方二进制提交入库；请通过 `./bin/veda fetch-tools` 在本地挂载：

```text
tools/packs/
├── permissive/
│   ├── bin/                       # Tier A：verible-verilog-format、slang-format、yosys、yosys-smtbmc、sby、rIC3、btormc、bitwuzla、z3、vericore-vhdl-worker
│   └── share/yosys/plugins/
│       └── slang.so               # Tier A：可选 yosys-slang SV 前端插件
├── electron/                      # Tier A：经 SHA-256 校验的 Electron v33.4.11 ZIP 或解压目录
├── slang/                         # Tier A：经 SHA-256 校验的 libslang v12.2 源码归档（用于 CI-VeriCore 离线编译）
├── vp-plugin-vericore/
│   └── bin/                       # Tier B：独立 LGPL-2.1 进程 vericore-cli / vericore-daemon（支持 VPLATFORM_VERICORE_BIN 替换）
└── weak-copyleft/
    └── bin/                       # Tier B：可选 MPL-2.0 surfer WCP 波形查看器
```

> **GPL 强隔离提示**：Tier C 强传染 GPL 工具（`ghdl`）**严禁**放入 `tools/packs/`，仅允许从宿主 `PATH`、`VERICORE_GHDL` 或用户显式确认的个人目录 `~/.veda/optin-gpl/bin`（`./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot`）按需调用。

---

## 2. `tools/wrappers/veda-fsdb-bridge` — 净室 `.fsdb` / `.vcd` JSON-RPC 侧车

`tools/wrappers/veda-fsdb-bridge` 是纯 Python 3 编写的 MIT 净室可执行程序，完整实现 `VPlatform/crates/vp-wave/src/external_backend.rs` 的 `SubprocessWaveBackend` 协议（基于 `stdin`/`stdout` 的 `Content-Length` JSON-RPC 2.0，零监听 TCP 端口）：
- 支持全部 6 个协议方法：`wave/open`、`wave/listScopes`、`wave/listSignals`、`wave/queryValuesAtTime`、`wave/queryTransitions`、`wave/close`。
- 在 `HostCleanEnv` 打开 `.fsdb` 文件时，调用用户本机已安装的 `fsdb2vcd`（或 `$VEDA_FSDB2VCD_BIN`）转换为临时 VCD，并向 `vplatform-host` 返回精确的四态（`0`/`1`/`X`/`Z`）查值与跳变流，全程零商业动态库链接。
- 同时原生支持直接读取 `.vcd`，便于自动化净室端到端回归测试。
