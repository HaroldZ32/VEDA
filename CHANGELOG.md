# Changelog

> [**English**](./CHANGELOG.md) | [**简体中文**](./CHANGELOG.zh-CN.md)

All notable changes to **`VEDA`** are documented in this file following [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

---

## [Unreleased] — `dev` Baseline (`v0.1.0-dev`)

### Added
- **Core Submodule Integration (`dev` baseline)**:
  - Pinned `components/VPlatform` (`dev` @ `dc363fe453f80adc7b20657eb4983498d4265cfd`, `v0.1.0`, MIT).
  - Pinned `components/CI-VeriCore` (`dev` @ `5162946ec36b2fd4e7237a26a021b29c5cfafd08`, `v0.1.1`, LGPL-2.1-only).
- **Four-Tier License Isolation & 16-Tool Mounting Architecture**:
  - Added machine-readable `manifests/components.toml` and SHA-256-pinned `manifests/versions.env` registering all 16 real third-party enhancement tools invoked by `VPlatform` and `CI-VeriCore`.
  - Added fail-closed `scripts/check-license-isolation.mjs` gate with 4 negative-control falsification tests.
  - Added clean-room MIT `tools/wrappers/veda-fsdb-bridge` speaking `VPlatform/crates/vp-wave` `SubprocessWaveBackend` zero-port `Content-Length` JSON-RPC 2.0.
- **Unified Integrator CLI & Packaging Pipeline**:
  - Added `bin/veda` (`doctor`, `sync`, `env`, `fetch-tools`, `assemble`, `launch`, `gates`).
  - Added `scripts/toolchain-doctor.mjs`, `scripts/fetch-tools.sh` (with `--ack-gpl-byot` user-local GPL guard), `scripts/assemble-veda.sh` (with zero-GPL bundle guard), `scripts/gates.sh`, and GitHub Actions CI/Release workflows.
- **Brand Assets & Full Bilingual Documentation**:
  - Added deterministic `scripts/generate-brand-assets.py` generating `assets/logo/{veda-icon.svg,veda-banner.svg,veda-icon-512.png,veda-icon-128.png,veda-icon.ico}`.
  - Added 100% 1:1 English and Simplified Chinese documentation (`README*.md`, `AGENT*.md`, `THIRD_PARTY_NOTICES*.md`, `CONTRIBUTING*.md`, `CHANGELOG*.md`, `tools/README*.md`, and `docs/{en,zh-CN}/*`) guarded by `scripts/check-bilingual-docs.mjs`.
- **Verification**:
  - Added `tests/integrator.test.mjs` cross-checking `manifests/` verbatim against `components/VPlatform` and `components/CI-VeriCore` source code, running `veda-fsdb-bridge` JSON-RPC 2.0 E2E tests, and verifying `bin/veda` CLI policies.
