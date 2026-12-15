# VEDA Post-Review Release Acceptance Evidence (`v0.1.0-review`)

- **Release Version**: `v0.1.0`
- **Candidate Branch / Commit SHA**: `release/v0.1.0` @ `b2d9c69b350dd0efd252e6cb8827ecdd31f34105` (`b2d9c69`)
- **Verified (UTC)**: `2026-12-15T11:11:25Z`
- **Previous Batch (immutable)**: [`evidence/v0.1.0/README.md`](../v0.1.0/README.md) (`a166939`)
- **Pinned `VPlatform`**: `v0.1.1` (`main` @ `fe6afa7b9cdbcc552af43ad0a18af26950c63ff8`)
- **Pinned `CI-VeriCore`**: `v0.1.2` (`main` @ `e66e3d179bbf31e0a980b11e2cdf091697cc29e1`)
- **Local Verification Host**: Ubuntu 26.04.1 LTS (`Linux 7.0.0-48-generic x86_64`), `rustc 1.99.0 (b940084d7 2026-09-28)`, `node v24.21.0`, `pnpm 12.16.1`

## PR #3 Review Fixes Included in `b2d9c69`

1. **`tools/wrappers/veda-fsdb-bridge`**: Preserved VCD bit/array indices (`bus[0]`, `bus[1]`) and split vector ranges (`vec[7:4]`, `vec[3:0]`) during `$var` finalization without overwriting colliding base names, exposed `index_range` on whole vectors, and added bit-slice query resolution (`data[3:0]`).
2. **`scripts/toolchain-doctor.mjs`**: Preserved explicit caller-provided environment overrides (`VERICORE_GHDL`, `VEDA_SURFER_BIN`, `VPLATFORM_ELECTRON_BIN`, `VERICORE_FORMATTER_DIR`, `VERICORE_YOSYS_SLANG`, etc.) in `buildReport().exports` even when staged tool packs exist.
3. **`tests/integrator.test.mjs`**: Added regression coverage for both review findings.

## Post-Review Candidate Dual-Package Archives

> **Important checksum note**: The SHA-256 digests below identify the local post-review release candidate built from `b2d9c69` on Ubuntu 26.04.1 LTS. The official GitHub Release (`v0.1.0`) is rebuilt from the tagged `main` merge commit on Ubuntu 24.04 by `.github/workflows/release.yml`. Always verify downloaded GitHub Release archives against the `SHA256SUMS` file attached to the GitHub Release itself.

| Archive | Size | Candidate SHA-256 |
| :--- | :---: | :--- |
| `veda-0.1.0-linux-x86_64.tar.gz` | 144 MiB | `8dc9a4788e0e5f5ee6c286db9dffb62c687318cb0f493816406e1e3274bcc3e2` |
| `veda-0.1.0-tools-linux-x86_64.tar.gz` | 249 MiB | `a898146b869db4f95a79764bc8a0cef75bc69b8abd99ebaf2f3ffc0589f343db` |

## Evidence Files

- [Acceptance Matrix (`AC-MATRIX.md`)](./AC-MATRIX.md)
- [Verification Log (`verification.log`)](./verification.log)
