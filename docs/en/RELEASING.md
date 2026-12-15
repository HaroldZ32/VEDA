# Branching, Submodule Promotion & Releasing Guide

> [**English**](./RELEASING.md) | [**简体中文**](../zh-CN/RELEASING.md)  
> **Aligned with**: [`VPlatform/docs/RELEASING.md`](../../components/VPlatform/docs/RELEASING.md) & `CI-VeriCore/AGENT.md`

---

## 1. Branch Model

VEDA mirrors `VPlatform`'s dual-line PR workflow:
- **`main`**: Protected release line. Moves **only** when a `release/v<ver>` freeze branch promotes `dev` via Pull Request.
- **`dev`**: Permanent integration line tracking the latest vetted `dev` commits of `components/VPlatform` and `components/CI-VeriCore`.
- **Working branches**: Short-lived `feat/<slug>`, `fix/<slug>`, `chore/<slug>`, `docs/<slug>` branches created off `dev` and merged back into `dev` via PR (`--no-ff` merge commit allowed).
- **Never commit directly to `main` or `dev`**, and **never rewrite published history** (`no amend`, `no rebase`, `no force-push` on shared branches).

---

## 2. Commit Conventions

Every non-merge commit must match Conventional Commits (`scripts/gates.sh --job static-lint`):

```text
<type>(<scope>): <summary>
```

Allowed types: `feat`, `fix`, `perf`, `refactor`, `test`, `docs`, `build`, `ci`, `chore`. Stage explicit paths only (`git add <paths>`); never run `git add -A` or `git commit -a`.

---

## 3. Promoting Upstream `VPlatform` / `CI-VeriCore` Commits & Releases

1. Create a branch off `dev`: `git switch -c chore/bump-submodules dev`.
2. Update the target submodule commit cleanly (never edit inside submodules directly; official `release/v<ver>` promotions pin official upstream release tag commits on `main`):
   ```bash
   git -C components/VPlatform fetch origin --tags main
   git -C components/VPlatform checkout --detach <tag-or-commit-sha>
   ```
3. Update the matching branch, commit SHA, version, and any upstream SHA-256 digests in `.gitmodules`, `manifests/versions.env`, and `manifests/components.toml`.
4. Run `bash scripts/gates.sh --job all` — `tests/integrator.test.mjs` verifies exact upstream version, contract, and SHA-256 parity.
5. Commit explicit paths and open a PR into `dev`.

---

## 4. Pre-Release Checklist (`release/v<ver>`)

1. `git switch dev && git pull --ff-only`, verify clean tree and clean submodules.
2. Cut freeze branch: `git switch -c release/v<ver>` (version sync, gates, evidence & assembly only — no new features).
3. Ensure `package.json`, `manifests/versions.env` (`VEDA_VERSION`), and `manifests/components.toml` (`[suite].version`) match `<ver>`.
4. Run `bash scripts/gates.sh --job all` until 100% green and rehearse `./bin/veda assemble --dry-run` (or `./bin/veda assemble --full` producing `dist/veda-<ver>-linux-x86_64.tar.gz`, `dist/veda-<ver>-tools-linux-x86_64.tar.gz`, and `dist/SHA256SUMS`).
5. Record immutable release verification evidence under `evidence/v<ver>/AC-MATRIX.md` (with timestamp and commit SHA; never overwrite an earlier batch).
6. Merge `release/v<ver>` into `main` via PR (merge commit), tag `main` with an annotated tag, and push the tag to trigger `.github/workflows/release.yml` (which builds, clean-room verifies, and attaches `veda-<ver>-linux-x86_64.tar.gz`, `veda-<ver>-tools-linux-x86_64.tar.gz`, and `SHA256SUMS` to the GitHub Release):
   ```bash
   git switch main && git pull --ff-only
   git tag -a v0.1.0 -m "VEDA 0.1.0 — Turnkey VPlatform + CI-VeriCore EDA suite"
   git push origin v0.1.0
   ```
7. Merge `main` back into `dev` if needed to keep both lines synchronized.
