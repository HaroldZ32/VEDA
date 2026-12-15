# VEDA v0.1.0 Post-Review Acceptance Criteria Matrix

Re-verified on `release/v0.1.0` commit `b2d9c69b350dd0efd252e6cb8827ecdd31f34105` (`2026-12-15T11:11:25Z`) after addressing both Codex P2 review findings on PR #3. Initial candidate evidence remains immutable at [`evidence/v0.1.0/AC-MATRIX.md`](../v0.1.0/AC-MATRIX.md). See [verification.log](./verification.log) for observed outputs.

| Gate / Check | Command | Status | Observed Result |
| :--- | :--- | :---: | :--- |
| **G1 Static Lint & Hygiene** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job static-lint` | PASS | `bash -n OK (4 scripts)`, Python `py_compile` (including updated `veda-fsdb-bridge`), 5 brand assets verified, hygiene & secret guard clean, Conventional Commits verified against `origin/main` |
| **G2 Submodule Pin & Cleanliness** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job submodules` | PASS | `VPlatform v0.1.1 (main @ fe6afa7b9cdb)` and `CI-VeriCore v0.1.2 (main @ e66e3d179bbf)` pinned and clean |
| **G3 Manifest & Boundary Audit** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job manifest-audit` | PASS | 2 submodules and 16 tools verified, 4/4 fail-closed negative-control self-tests passed |
| **G4 Bilingual Docs & Link Integrity** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job bilingual-docs` | PASS | 12 EN / `zh-CN` pairs verified with matching `##` section counts and 0 broken relative links |
| **G5 Integrator & Regression Tests** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job integrator-test` | PASS | 5/5 tests passed, including new regression coverage for indexed/split VCD signals (`bus[0]`, `bus[1]`, `vec[7:4]`, `vec[3:0]`, `data[3:0]`) and explicit tool env-override preservation in `toolchain-doctor.mjs` |
| **G6 Doctor & JSON Smoke** | `GITHUB_BASE_REF=main bash scripts/gates.sh --job doctor-smoke` | PASS | 2/2 core submodules synced, 16 tools cataloged (`doctor --json verified OK`) |
| **Dual-Package Portable Assembly** | `./bin/veda assemble --full --package-mode dual --no-download` | PASS | Rebuilt Core bundle with updated `veda-fsdb-bridge` (`veda-0.1.0-linux-x86_64.tar.gz`, 144 MiB) + Tools Overlay (`veda-0.1.0-tools-linux-x86_64.tar.gz`, 249 MiB) and verified `dist/SHA256SUMS` |
| **Clean-Room Stage 1 (Core Only)** | Unpack Core archive in scrubbed `env -i` and run `--version`, `--selfcheck`, `--doctor-tools` | PASS | `VEDA 0.1.0 (VPlatform 0.1.1@fe6afa7 + CI-VeriCore 0.1.2@e66e3d1)`; `VP-SELFCHECK ok=1 version=0.1.1 tcp_listeners=0 plugins_active=1 plugins_skipped=0`; `vericore-cli` (68 rules) and `veda-fsdb-bridge` `[READY ]` (exit 0) |
| **Clean-Room Stage 2 (Core + Tools Overlay)** | Unpack Tools Overlay archive into Core dir and run `--doctor-tools --require-tools` in scrubbed `env -i` | PASS | All 14 checks `[READY ]`, exit 0 |
