# 变更日志（Changelog）

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

本文件遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与语义化版本规范，记录 **`VEDA`** 的所有重要变更。

---

## [未发布] — `dev` 初版基线（`v0.1.0-dev`）

### 新增
- **核心引擎子模块（`dev` 基线）**：
  - 锁定 `components/VPlatform`（`dev` @ `b52c9422ed2610fd04aa138e532bfa2801adc4ec`，`v0.1.0`）—— 含 Monaco + TextMate `VEdit`、信号驱动/负载追踪、可视化 SVN 三方合并、`ChipInsight` Graph-RCA 与 Waiver、`Schematic` 逻辑锥、`wellen` + WCP `Waveform`、`AI Fixer`、零端口 Rust 宿主与 CentOS 7.9+ 便携运行时。
  - 锁定 `components/CI-VeriCore`（`dev` @ `5162946ec36b2fd4e7237a26a021b29c5cfafd08`，`v0.1.1`）—— 含 68 条增量 SV/Verilog/VHDL-2008 Lint 规则、原生 LSP 3.17、`.libdb`、SGDC/SDC、`.vcilm`、加密 IP 自动跳过与明文 Stub 热恢复、`baseline-diff` 及 Tier-3 Auto-Formal。
- **外部增强工具挂载与 FSDB 波形桥**：
  - 新增 `manifests/components.toml` 与 SHA-256 锁定 `manifests/versions.env`，覆盖全部 16 项支持的外部增强工具（`electron`、`libslang`、`verible-verilog-format`、`slang-format`、`yosys`、`yosys-slang`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`、`surfer`、`svn`/`ssh`、`ghdl`/`git` 与宿主商业 EDA 联动）。
  - 新增 `tools/wrappers/veda-fsdb-bridge`，实现 `VPlatform/crates/vp-wave` 零端口 `Content-Length` JSON-RPC 2.0 `SubprocessWaveBackend` 协议。
- **CLI、打包、品牌图标与自动化测试**：
  - 新增 `bin/veda`（`doctor`、`sync`、`env`、`fetch-tools`、`assemble`、`launch`、`gates`）、`scripts/generate-brand-assets.py`（`assets/logo/*`）、`scripts/check-manifests.mjs`、`scripts/gates.sh`、`tests/integrator.test.mjs` 与 GitHub Actions CI/Release 工作流。
  - 新增 `README` 及 `docs/{en,zh-CN}/` 架构、全流程能力、增强工具配置、CentOS 7.9 部署、打包与发版指南。
