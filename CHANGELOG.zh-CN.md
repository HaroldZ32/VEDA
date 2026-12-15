# 变更日志（Changelog）

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

本文件遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与语义化版本规范，记录 **`VEDA`** 的所有重要变更。

---

## [未发布] — `dev` 初版基线（`v0.1.0-dev`）

### 新增
- **核心子模块集成（`dev` 基线）**：
  - 锁定 `components/VPlatform`（`dev` @ `b52c9422ed2610fd04aa138e532bfa2801adc4ec`，`v0.1.0`，MIT）。
  - 锁定 `components/CI-VeriCore`（`dev` @ `5162946ec36b2fd4e7237a26a021b29c5cfafd08`，`v0.1.1`，LGPL-2.1-only）。
- **四级开源协议隔离与 16 项真实工具挂载架构**：
  - 新增机器可读 `manifests/components.toml` 与 SHA-256 锁定 `manifests/versions.env`，登记 `VPlatform` 与 `CI-VeriCore` 实际调用的全部 16 项第三方增强工具。
  - 新增失败闭环协议审计门禁 `scripts/check-license-isolation.mjs`（含 4 项负控证伪自测）。
  - 新增净室 MIT 适配器 `tools/wrappers/veda-fsdb-bridge`，实现 `VPlatform/crates/vp-wave` `SubprocessWaveBackend` 零端口 `Content-Length` JSON-RPC 2.0 协议。
- **统一集成器 CLI 与装配流水线**：
  - 新增 `bin/veda`（支持 `doctor`、`sync`、`env`、`fetch-tools`、`assemble`、`launch`、`gates`）。
  - 新增 `scripts/toolchain-doctor.mjs`、`scripts/fetch-tools.sh`（强制 `--ack-gpl-byot` 隔离本地 GPL 挂载）、`scripts/assemble-veda.sh`（内置零 GPL 发行包审计）、`scripts/gates.sh` 与 GitHub Actions CI/Release 工作流。
- **工程品牌图标与 100% 中英双语文档体系**：
  - 新增可复现图标生成脚本 `scripts/generate-brand-assets.py`，产出 `assets/logo/{veda-icon.svg,veda-banner.svg,veda-icon-512.png,veda-icon-128.png,veda-icon.ico}`。
  - 新增 100% 1:1 中英双语文档（`README*.md`、`AGENT*.md`、`THIRD_PARTY_NOTICES*.md`、`CONTRIBUTING*.md`、`CHANGELOG*.md`、`tools/README*.md` 与 `docs/{en,zh-CN}/*`），由 `scripts/check-bilingual-docs.mjs` 强制校验对称性与链接完整性。
- **自动化验证**：
  - 新增 `tests/integrator.test.mjs`，与 `components/VPlatform` 及 `components/CI-VeriCore` 源码逐项核验清单契约、运行 `veda-fsdb-bridge` JSON-RPC 2.0 端到端测试及 `bin/veda` CLI 策略回归测试。
