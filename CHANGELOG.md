# Changelog

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

All notable changes to **`VEDA`** are documented in this file following [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

---

## [Unreleased] — `dev` Baseline (`v0.1.0-dev`)

### Added
- **Core Suite Submodules (`dev` baseline)**:
  - Pinned `components/VPlatform` (`dev` @ `b52c9422ed2610fd04aa138e532bfa2801adc4ec`, `v0.1.0`) — Monaco + TextMate `VEdit`, signal driver/load tracing, visual 3-way SVN merge, `ChipInsight` Graph-RCA & waivers, `Schematic`, `wellen` + WCP `Waveform`, `AI Fixer`, zero-port Rust host, and CentOS 7.9+ runtime.
  - Pinned `components/CI-VeriCore` (`dev` @ `5162946ec36b2fd4e7237a26a021b29c5cfafd08`, `v0.1.1`) — 68-rule incremental SV/Verilog/VHDL-2008 Lint, native LSP 3.17, `.libdb`, SGDC/SDC, `.vcilm`, opaque IP skip & stub recovery, `baseline-diff`, and Tier-3 Auto-Formal.
- **External Enhancement Tool Mounts & FSDB Waveform Bridge**:
  - Added `manifests/components.toml` and SHA-256-pinned `manifests/versions.env` covering all 16 supported external tools (`electron`, `libslang`, `verible-verilog-format`, `slang-format`, `yosys`, `yosys-slang`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`, `surfer`, `svn`/`ssh`, `ghdl`/`git`, and host commercial EDA interop).
  - Added `tools/wrappers/veda-fsdb-bridge` implementing `VPlatform/crates/vp-wave` zero-port `Content-Length` JSON-RPC 2.0 `SubprocessWaveBackend`.
- **CLI, Packaging, Brand Icons & Verification**:
  - Added `bin/veda` (`doctor`, `sync`, `env`, `fetch-tools`, `assemble`, `launch`, `gates`), `scripts/generate-brand-assets.py` (`assets/logo/*`), `scripts/check-manifests.mjs`, `scripts/gates.sh`, `tests/integrator.test.mjs`, and GitHub Actions CI/Release workflows.
  - Added complete `README` and `docs/{en,zh-CN}/` guides covering architecture, RTL workflows, enhancement tools, CentOS 7.9 deployment, packaging, and releasing.
