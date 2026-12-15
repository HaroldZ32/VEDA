# Contributing to VEDA

> [**English**](./CONTRIBUTING.md) | [**简体中文**](./CONTRIBUTING.zh-CN.md)

Thank you for contributing to **`VEDA`**! Please review [AGENT.md](./AGENT.md) and [docs/en/RELEASING.md](./docs/en/RELEASING.md) before opening a Pull Request.

---

## 1. Repository Ownership Rules

- **Workbench / `VEdit` / `ChipInsight` / `Schematic` / `Waveform` / `VCS` / runtime fixes** belong in upstream [`VPlatform`](https://github.com/HaroldZ32/VPlatform) first.
- **RTL Lint rules / LSP / Tier-3 Auto-Formal / `.libdb` / `.vcilm` fixes** belong in upstream [`CI-VeriCore`](https://github.com/HaroldZ32/CI-VeriCore) first.
- **VEDA** owns suite manifests (`manifests/`), packaging & CLI scripts (`bin/veda`, `scripts/`), waveform bridge (`tools/wrappers/`), profile configs (`configs/`), brand assets (`assets/logo/`), CI workflows, and suite documentation (`README*.md`, `docs/{en,zh-CN}/`).
- **Never edit files directly inside `components/VPlatform` or `components/CI-VeriCore`** inside a VEDA PR — promote upstream commits via a dedicated submodule SHA bump PR.

---

## 2. Branch & Pull Request Workflow

1. Branch off `dev` (never commit directly to `main` or `dev`):
   ```bash
   git switch dev && git pull --ff-only
   git switch -c feat/my-change
   ```
2. Follow Conventional Commits (`feat(...)`, `fix(...)`, `docs(...)`, `chore(...)`, `ci(...)`, `test(...)`).
3. Stage explicit paths only (`git add <paths>`); never use `git add -A` or `git commit -a`.
4. Keep English and Simplified Chinese doc pairs synchronized when editing documentation.
5. Run the local gate suite before pushing:
   ```bash
   bash scripts/gates.sh --job all
   ```
6. Open a PR targeting `dev`. Published history is never rewritten (`no amend / rebase / force-push` on shared branches).

---

## 3. Clean-Room Hygiene Checklist

- Never commit proprietary vendor RTL, `.lib`/`.libdb`, `.fsdb`, secrets, or commercial EDA headers/binaries into Git.
- Every tool added to `manifests/components.toml` must reference a real `upstream_hook` file inside `components/VPlatform` or `components/CI-VeriCore`.
