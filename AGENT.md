# AGENT.md

> [**English**](./AGENT.md) | [**简体中文**](./AGENT.zh-CN.md)

Operating instructions for any AI agent or contributor working in **`VEDA`**.

> **Repository boundary**: `VEDA` packages [`VPlatform`](./components/VPlatform) (micro-kernel EDA workbench, Monaco `VEdit`, `ChipInsight`, `Schematic`, `Waveform`, Git/SVN 3-way merge, RE2 `Search`, `Terminal`, `AI Fixer`, zero-port Rust host, and CentOS 7.9+ private runtime), [`CI-VeriCore`](./components/CI-VeriCore) (incremental 68-rule RTL Lint / native LSP 3.17 / Tier-3 Auto-Formal engine), `tools/wrappers/veda-fsdb-bridge`, and 16 supported external enhancement tool mounts into one turnkey suite. All engines and external tools communicate strictly across OS process boundaries without direct static/FFI linkage into `VEDA`. Do not fabricate placeholder plugins inside `VEDA`.

---

## 1. Read first

- At the start of every session, read this file, then inspect `package.json`, `.gitmodules`, `manifests/versions.env`, `manifests/components.toml`, `docs/en/00-architecture-overview.md`, `docs/en/01-capabilities-and-workflows.md`, `docs/en/RELEASING.md`, `.github/workflows/`, and `scripts/gates.sh`.
- Prefer this repository's own scripts, manifests, and tests over assumptions. When a document and the code disagree, report the conflict explicitly instead of silently picking one.
- Never guess unimplemented commands, paths, plugins, or versions; inspect `components/VPlatform` and `components/CI-VeriCore` read-only whenever verifying upstream contracts.

---

## 2. Plan before acting

- State the goal in one sentence, then list the steps you will take.
- Keep a live checklist for any task with two or more steps, and update it as steps finish.
- Surface open questions, submodule SHA bumps, tool-mounting changes, and packaging impacts before making a large change.

---

## 3. Small diffs & manifest ownership

- Make the smallest change that satisfies the request; no drive-by refactors and no reformatting of untouched files.
- Match the style, naming, and EN / `zh-CN` documentation pairing already in the tree.
- Root manifests (`LICENSE`, `package.json`, `.gitmodules`, `manifests/versions.env`, `manifests/components.toml`) are workspace-level governance files: do not modify them unless the task explicitly owns component pinning, tool mounting, or release version updates.
- **Never edit files directly inside `components/VPlatform` or `components/CI-VeriCore`** from a `VEDA` task — upstream changes must land in their respective upstream repositories first and then be promoted into `VEDA` via an explicit submodule SHA bump PR.

---

## 4. Architecture invariants & canonical commands

### 4.1 Hard architectural invariants

- **Manifest & Subprocess Boundary (`scripts/check-manifests.mjs`)**:
  - `VEDA` root scripts and `tools/wrappers/*` remain MIT-licensed with zero static/FFI linkage to external engines or vendor libraries.
  - Every tool in `manifests/components.toml` must declare valid `mount_scope`, `coupling_mode = "os-subprocess"`, `ipc_contract`, `env_mode`, `bundle_by_default`, `spdx_license`, and an existing `upstream_hook` inside `components/VPlatform` or `components/CI-VeriCore`.
  - Host-only and local-only tools (`ghdl`, `git`, `svn`, `ssh`, commercial EDA tools) must keep `bundle_by_default = false`; commercial host tools must always declare `env_mode = "host-clean"`.
- **Upstream Contract Fidelity (`tests/integrator.test.mjs`)**:
  - Every pinned SHA-256 digest (`VPLATFORM_ELECTRON_LINUX_X64_SHA256`, `SLANG_SHA256`), environment variable (`VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER`, `VERICORE_YOSYS`, `VERICORE_YOSYS_SLANG`, `VERICORE_FORMAL_SOLVER`, `VERICORE_VHDL_WORKER`, `VERICORE_GHDL`), and binary candidate name in `manifests/` must match real upstream code in `components/VPlatform` and `components/CI-VeriCore`.
  - Future external plugins belong in separate repositories and load via `$VPLATFORM_PLUGIN_PATH` — never fabricate placeholder plugins inside `VEDA`.
- **Zero-Port IPC & Dual Execution Environments**:
  - All supervised daemons and sidecars (`vericore-cli`, `veda-fsdb-bridge`) open **0 listening TCP ports** (`Unix Domain Sockets` or `stdin`/`stdout` `Content-Length` JSON-RPC 2.0).
  - Modern standalone tools run in `PlatformBundledEnv`; host VCS (`git`/`svn`), `ssh`, `fsdb2vcd` / `veda-fsdb-bridge`, `ghdl`, and commercial EDA tools (`vcs`, `verdi`, `spyglass`, `xrun`, `bsub`) run strictly in scrubbed `HostCleanEnv`.
- **Optional Tools & Graceful Degradation**:
  - Resolution precedence: **`explicit > platform-bundled > tool-pack > local-checkout > host-PATH > env`**.
  - Missing optional enhancement tools are normal — report one concise status row in `./bin/veda doctor` and degrade gracefully.
- **Documentation Pairing (`scripts/check-bilingual-docs.mjs`)**:
  - Keep every English Markdown doc paired with its Simplified Chinese counterpart (`*.zh-CN.md` / `docs/zh-CN/*.md`) with matching top-level sections and zero broken relative links.

### 4.2 Canonical build, gate & CLI commands (GitHub Actions + local parity)

- Unified local & CI gate runner: `bash scripts/gates.sh --job all`
- Individual gates:
  - Static lint, bash syntax, hygiene, secrets & Conventional Commits: `bash scripts/gates.sh --job static-lint`
  - Submodule `dev` SHA pin & clean-tree audit: `bash scripts/gates.sh --job submodules`
  - Component manifest & negative-control self-test check: `bash scripts/gates.sh --job manifest-audit`
  - EN/zh-CN doc pair & relative link integrity check: `bash scripts/gates.sh --job bilingual-docs`
  - Upstream contract parity, `veda-fsdb-bridge` JSON-RPC E2E & CLI tests: `bash scripts/gates.sh --job integrator-test`
  - Live `./bin/veda doctor` & JSON output smoke check: `bash scripts/gates.sh --job doctor-smoke`
- Unified CLI (`bin/veda`):
  - Toolchain check: `./bin/veda doctor [--json]`
  - Submodule pin check / sync: `./bin/veda sync --check`
  - Export wired runtime environment: `eval "$(./bin/veda env)"`
  - Stage local tool packs / caches: `./bin/veda fetch-tools --scope pack --dry-run`
  - Assemble portable VEDA bundle: `./bin/veda assemble --dry-run` (or `--full` / `--headless`)
  - Launch workbench: `./bin/veda launch [args...]`

---

## 5. Verification

- Re-run every gate covering your change and quote the observed command and output.
- Never edit, weaken, or skip a test, fixture, negative-control check, or CI gate to make a change pass; fix the root cause or report the defect.
- Every new invariant added to `scripts/check-manifests.mjs` must include a negative-control self-test proving it fails closed on violation.
- Never cite stale logs as proof of current tree health; re-run on the final committed tree.

---

## 6. Git discipline

Full workflow and release checklist live in [docs/en/RELEASING.md](./docs/en/RELEASING.md) ([简体中文](./docs/zh-CN/RELEASING.md)). Hard rules (aligned with `VPlatform` and `CI-VeriCore`):

- Work lands through pull requests; **never commit directly to `main` or `dev`**.
  - `dev` is the permanent integration line; `main` is the release line (`main` moves only when `release/v<ver>` promotes `dev`).
  - Short-lived working branches (`feat/<slug>`, `fix/<slug>`, `chore/<slug>`, `docs/<slug>`) branch off `dev` and merge into `dev` via PR (`--no-ff` merge commit allowed).
  - Published history is **never rewritten** (no `amend`, `rebase`, or `force-push` on shared branches).
- Stage **only** your task's declared write scope using explicit paths; **never** run `git add -A` and **never** run `git commit -a`. If `.git/index.lock` contends, retry instead of deleting the lock.
- Use Conventional Commits: `<type>(<scope>): <summary>` (e.g., `chore(submodules): bump VPlatform dev pin to b52c942`), with explicit author/role identity when delegating (`-c user.name="..." -c user.email="..."`).

---

## 7. Delegation and evidence

- Split large work into bounded tasks with a written contract and an independent review.
- Keep requirement/contract, implementation, and review as separate records.
- Record verification evidence (command, observed result, timestamp, tree SHA, artifact path) on disk; a claim without evidence is incomplete.
- Public release acceptance records live in immutable per-batch directories under `evidence/<batch-id>/` (`README.md`, raw logs, `AC-MATRIX.md`). Local unreviewed scratch logs (`evidence/local-*/`) and private planning docs (`.internal/`) are gitignored. Never overwrite an older batch's evidence.

---

## 8. Security & clean-room hygiene

- Never commit or echo secrets, tokens, API keys, license server addresses (`LM_LICENSE_FILE`, `SNPSLMD_LICENSE_FILE`), or credentials.
- Never commit `.internal/` planning docs, proprietary customer RTL, vendor `.lib`/`.libdb` files, `.fsdb` waveforms, or commercial EDA binaries/headers/logs into Git; test fixtures must use clean-room synthetic inputs only.
- Keep all generated logs and evidence directories free of secret or proprietary material.
