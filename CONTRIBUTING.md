# Contributing to VEDA

> [**English**](./CONTRIBUTING.md) | [**简体中文**](./CONTRIBUTING.zh-CN.md)

Thank you for contributing to **`VEDA`**! Because VEDA integrates [`VPlatform`](./components/VPlatform) and [`CI-VeriCore`](./components/CI-VeriCore) under strict open-source license boundaries, please read [AGENT.md](./AGENT.md) and [docs/en/RELEASING.md](./docs/en/RELEASING.md) before opening a Pull Request.

---

## 1. Repository Ownership Rules

- **Workbench / micro-kernel / UI / runtime fixes** belong in upstream [`VPlatform`](https://github.com/HaroldZ32/VPlatform) first.
- **RTL Lint rules / LSP / formal / `.libdb` / `.vcilm` fixes** belong in upstream [`CI-VeriCore`](https://github.com/HaroldZ32/CI-VeriCore) first.
- **VEDA** owns integrator manifests (`manifests/`), orchestrator scripts (`bin/veda`, `scripts/`), clean-room MIT wrappers (`tools/wrappers/`), profile configs (`configs/`), branding (`assets/logo/`), CI/release automation, and bilingual integrator documentation (`README*.md`, `docs/{en,zh-CN}/`).
- **Never edit files directly inside `components/VPlatform` or `components/CI-VeriCore`** inside a VEDA PR — promote upstream commits via a clean submodule SHA bump PR instead.

---

## 2. Branch & Pull Request Workflow

1. Branch off `dev` (never commit directly to `main` or `dev`):
   ```bash
   git switch dev && git pull --ff-only
   git switch -c feat/my-change
   ```
2. Follow Conventional Commits (`feat(...)`, `fix(...)`, `docs(...)`, `chore(...)`, `ci(...)`, `test(...)`).
3. Stage explicit paths only (`git add <paths>`); never use `git add -A` or `git commit -a`.
4. Keep English and Simplified Chinese docs strictly 1:1 synchronized whenever editing documentation.
5. Run the full local gate suite before pushing:
   ```bash
   bash scripts/gates.sh --job all
   ```
6. Open a PR targeting `dev`. Published history is never rewritten (`no amend / rebase / force-push` on shared branches).

---

## 3. Clean-Room & License Compliance Checklist

- No proprietary vendor RTL, `.lib`/`.libdb`, `.fsdb`, or commercial headers/binaries in Git.
- No GPL/AGPL binaries marked `redistribute_in_default_bundle = true`.
- Every newly mounted third-party tool in `manifests/components.toml` must point to a real `upstream_hook` file inside `components/VPlatform` or `components/CI-VeriCore` and declare `coupling_mode = "os-subprocess"`.
