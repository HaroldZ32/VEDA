# 变更日志（Changelog）

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

本文件遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与语义化版本规范，记录 **`VEDA`** 的所有重要变更。

---

## [0.1.0] - 2026-12-15

### 新增
- **核心引擎子模块（正式发布版本）**：
  - 锁定 `components/VPlatform`（`v0.1.1` @ `fe6afa7b9cdbcc552af43ad0a18af26950c63ff8`，`main` 分支）—— 含 Monaco + TextMate `VEdit` 分屏编辑、外部保存冲突检测、信号驱动/负载追踪、统一插件与编辑偏好设置、SVN 选择性提交 / 版本历史 / 可视化三方合并、`ChipInsight` 多引擎规则审查与 Graph-RCA Waiver、`Schematic` 逻辑锥、`wellen` + WCP `Waveform`、`AI Fixer`、零端口 Rust 宿主与 CentOS 7.9+ 私有运行时。
  - 锁定 `components/CI-VeriCore`（`v0.1.2` @ `e66e3d179bbf31e0a980b11e2cdf091697cc29e1`，`main` 分支）—— 含 68 条增量 SV/Verilog/VHDL-2008 Lint 规则与可配置规则集（`LINT_RTL`、`LINT_RTL_ENHANCED`、`LINT_FUNCTIONAL_RTL`）、后台工程分析任务、带版本控制的增量 LSP 3.17 诊断、`.libdb`、SGDC/SDC、`.vcilm`、加密 IP 自动跳过与明文 Stub 热恢复、`baseline-diff` 及 Tier-3 Auto-Formal。
- **外部增强工具挂载与 FSDB 波形桥**：
  - 新增 `manifests/components.toml` 与 SHA-256 锁定 `manifests/versions.env`，覆盖全部 16 项支持的外部增强工具（`electron`、`libslang`、`verible-verilog-format`、`slang-format`、`yosys`、`yosys-slang`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`、`surfer`、`svn`/`ssh`、`ghdl`/`git` 与宿主商业 EDA 联动）。
  - 新增 `tools/wrappers/veda-fsdb-bridge`，实现 `VPlatform/crates/vp-wave` 零端口 `Content-Length` JSON-RPC 2.0 `SubprocessWaveBackend` 协议。
- **CLI、双包便携打包、品牌图标与自动化测试**：
  - 新增 `bin/veda`（`doctor`、`sync`、`env`、`fetch-tools`、`assemble`、`launch`、`gates`）、开源增强工具自动获取脚本（`scripts/fetch-tools.sh --download` + `scripts/extract-oss-cad-pack.py`）与 CentOS 7.9+ 原生 `.tar.gz` 双包便携装配（`veda-0.1.0-linux-x86_64.tar.gz` + `veda-0.1.0-tools-linux-x86_64.tar.gz` + `SHA256SUMS`，并支持 `--headless` 变体）。
  - 新增 `scripts/generate-brand-assets.py`（`assets/logo/*`）、`scripts/check-manifests.mjs`、`scripts/gates.sh`、`tests/integrator.test.mjs` 与 GitHub Actions CI / 正式发版工作流（`.github/workflows/ci.yml`、`.github/workflows/release.yml`）。
  - 新增完整中英双语 `README` 及 `docs/{en,zh-CN}/` 架构、全流程能力、增强工具配置、CentOS 7.9 部署、打包与发版指南。
