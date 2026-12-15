# VEDA Release Acceptance Evidence (`v0.1.0`)

- **Release Version**: `v0.1.0`
- **Candidate Branch / Commit SHA**: `release/v0.1.0` @ `a166939abcc0fcc28166ae82e691afac098b6517` (`a166939`)
- **Verified (UTC)**: `2026-12-15T10:59:10Z`
- **Pinned `VPlatform`**: `v0.1.1` (`main` @ `fe6afa7b9cdbcc552af43ad0a18af26950c63ff8`)
- **Pinned `CI-VeriCore`**: `v0.1.2` (`main` @ `e66e3d179bbf31e0a980b11e2cdf091697cc29e1`)
- **Pinned Runtime / Compiler Archives**:
  - Electron `v33.4.11` (SHA-256: `212d431c7c916292311c797cd91f84467c5abd6e6983cf24b162efff64cee8a9`)
  - `libslang` `v12.2` (SHA-256: `29c8dee801e489e10f84ebc8a65b641bbcee18614fd183223b35e85c2461b6ab`)
- **Local Verification Host**: Ubuntu 26.04.1 LTS (`Linux 7.0.0-48-generic x86_64`), `rustc 1.99.0 (b940084d7 2026-09-28)`, `node v24.21.0`, `pnpm 12.16.1`

## Candidate Dual-Package Archives

> **Important checksum note**: The SHA-256 digests below identify the local release candidate built from `a166939` on Ubuntu 26.04.1 LTS. The official GitHub Release (`v0.1.0`) is rebuilt from the tagged `main` merge commit on Ubuntu 24.04 by `.github/workflows/release.yml`. Always verify downloaded GitHub Release archives against the `SHA256SUMS` file attached to the GitHub Release itself.

| Archive | Size | Candidate SHA-256 |
| :--- | :---: | :--- |
| `veda-0.1.0-linux-x86_64.tar.gz` | 144 MiB | `730ee59fead251d1cd194275be77953da49cc4e9319259b1ffacdb926054173e` |
| `veda-0.1.0-tools-linux-x86_64.tar.gz` | 249 MiB | `14bf9ea5822a9615e2b2145fbf103af6473fd9090844f1b4d8b42fb30b4830b4` |

## Evidence Files

- [Acceptance Matrix (`AC-MATRIX.md`)](./AC-MATRIX.md)
- [Verification Log (`verification.log`)](./verification.log)
