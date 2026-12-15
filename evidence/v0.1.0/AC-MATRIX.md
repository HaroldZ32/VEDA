# VEDA v0.1.0 Acceptance Criteria Matrix

Verified on `release/v0.1.0` candidate commit `a166939abcc0fcc28166ae82e691afac098b6517` (`2026-12-15T10:59:10Z`). See [verification.log](./verification.log) for observed command outputs and [README.md](./README.md) for environment metadata and release checksum notes.

| Gate / Check | Command | Status | Observed Result |
| :--- | :--- | :---: | :--- |
| **G1 Static Lint & Hygiene** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job static-lint` | PASS | `bash -n OK (4 scripts)`, Python `py_compile`, 5 brand assets verified, governance & secret guard clean, 13 Conventional Commits verified against `origin/main` |
| **G2 Submodule Pin & Cleanliness** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job submodules` | PASS | `VPlatform v0.1.1 (main @ fe6afa7b9cdb)` and `CI-VeriCore v0.1.2 (main @ e66e3d179bbf)` pinned and clean |
| **G3 Manifest & Boundary Audit** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job manifest-audit` | PASS | 2 submodules and 16 tools verified, 4/4 fail-closed negative-control self-tests passed |
| **G4 Bilingual Docs & Link Integrity** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job bilingual-docs` | PASS | 12 EN / `zh-CN` pairs verified with matching `##` section counts and 0 broken relative links |
| **G5 Integrator & E2E Tests** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job integrator-test` | PASS | 5/5 tests passed (upstream version/SHA-256/env-var contract parity, `veda-fsdb-bridge` JSON-RPC 2.0 E2E, `bin/veda` staging/dry-run, `--doctor-tools` fail-closed loader test, `extract-oss-cad-pack.py` surgical extraction) |
| **G6 Doctor & JSON Smoke** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job doctor-smoke` | PASS | 2/2 core submodules synced, 16 tools cataloged (`doctor --json verified OK`) |
| **Dual-Package Portable Assembly** | `./bin/veda assemble --full --package-mode dual --no-download` | PASS | Built `CI-VeriCore v0.1.2` (68 rules, LDD closure OK), `VPlatform v0.1.1` (119 system library notices from 98 packages, LDD closure OK), `veda-0.1.0-linux-x86_64.tar.gz` (144 MiB), `veda-0.1.0-tools-linux-x86_64.tar.gz` (249 MiB), and verified `dist/SHA256SUMS` |
| **Clean-Room Stage 1 (Core Only)** | Unpack `veda-0.1.0-linux-x86_64.tar.gz` in scrubbed `env -i` and run `--version`, `--selfcheck`, `--doctor-tools` | PASS | `VEDA 0.1.0 (VPlatform 0.1.1@fe6afa7 + CI-VeriCore 0.1.2@e66e3d1)`; `VP-SELFCHECK ok=1 version=0.1.1 tcp_listeners=0 plugins_active=1 plugins_skipped=0`; `vericore-cli` (68 rules) and `veda-fsdb-bridge` `[READY ]`; optional tools cleanly `[ABSENT]` (exit 0) |
| **Clean-Room Stage 2 (Core + Tools Overlay)** | Unpack `veda-0.1.0-tools-linux-x86_64.tar.gz` into Core dir and run `--doctor-tools --require-tools` in scrubbed `env -i` | PASS | All 14 checks `[READY ]` (`vericore-cli`, `veda-fsdb-bridge`, `verible-verilog-format`, `slang`, `yosys`, `yosys-slang`, `yosys-smtbmc`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `ghdl`, `surfer`), exit 0 |

## Published Release Verification

The official `v0.1.0` GitHub Release is rebuilt on `ubuntu-24.04` from the tagged `main` merge commit by `.github/workflows/release.yml`, which re-executes all gates, dual-package assembly, and two-stage clean-room verification before uploading `veda-0.1.0-linux-x86_64.tar.gz`, `veda-0.1.0-tools-linux-x86_64.tar.gz`, and `SHA256SUMS`.
