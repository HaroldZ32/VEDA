# Changelog

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

All notable changes to **`VEDA`** are documented in this file following [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

---

## [0.1.0] - 2026-12-15

### Added
- **Core Suite Submodules (Official Releases)**:
  - Pinned `components/VPlatform` (`v0.1.1` @ `fe6afa7b9cdbcc552af43ad0a18af26950c63ff8` on `main`) — Monaco + TextMate `VEdit` with split panes, external modification conflict detection, signal driver/load tracing, centralized plugin & editor preferences, SVN selective commit / revision history / visual 3-way merge, `ChipInsight` multi-engine rule review & Graph-RCA waivers, `Schematic`, `wellen` + WCP `Waveform`, `AI Fixer`, zero-port Rust host, and CentOS 7.9+ private runtime.
  - Pinned `components/CI-VeriCore` (`v0.1.2` @ `e66e3d179bbf31e0a980b11e2cdf091697cc29e1` on `main`) — 68-rule incremental SV/Verilog/VHDL-2008 Lint with configurable rule profiles (`LINT_RTL`, `LINT_RTL_ENHANCED`, `LINT_FUNCTIONAL_RTL`), background workspace analysis jobs, versioned incremental LSP 3.17 diagnostics, `.libdb`, SGDC/SDC, `.vcilm`, opaque IP skip & stub recovery, `baseline-diff`, and Tier-3 Auto-Formal.
- **External Enhancement Tool Mounts & FSDB Waveform Bridge**:
  - Added `manifests/components.toml` and SHA-256-pinned `manifests/versions.env` covering all 16 supported external tools (`electron`, `libslang`, `verible-verilog-format`, `slang-format`, `yosys`, `yosys-slang`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`, `surfer`, `svn`/`ssh`, `ghdl`/`git`, and host commercial EDA interop).
  - Added `tools/wrappers/veda-fsdb-bridge` implementing `VPlatform/crates/vp-wave` zero-port `Content-Length` JSON-RPC 2.0 `SubprocessWaveBackend`.
- **CLI, Dual-Archive Portable Packaging, Brand Icons & Verification**:
  - Added `bin/veda` (`doctor`, `sync`, `env`, `fetch-tools`, `assemble`, `launch`, `gates`), automated open-source tool fetcher (`scripts/fetch-tools.sh --download` + `scripts/extract-oss-cad-pack.py`), and CentOS 7.9+ native `.tar.gz` dual-package portable assembly (`veda-0.1.0-linux-x86_64.tar.gz` + `veda-0.1.0-tools-linux-x86_64.tar.gz` + `SHA256SUMS`, plus `--headless` variant).
  - Added `scripts/generate-brand-assets.py` (`assets/logo/*`), `scripts/check-manifests.mjs`, `scripts/gates.sh`, `tests/integrator.test.mjs`, and automated GitHub Actions CI & Release workflows (`.github/workflows/ci.yml`, `.github/workflows/release.yml`).
  - Added complete bilingual `README` and `docs/{en,zh-CN}/` guides covering architecture, RTL workflows, enhancement tools, CentOS 7.9 deployment, packaging, and releasing.
