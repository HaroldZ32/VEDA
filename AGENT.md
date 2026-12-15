# AGENT.md

> [**English**](./AGENT.md) | [**简体中文**](./AGENT.zh-CN.md)

Operating instructions for any AI agent or contributor working in **`VEDA`**.

> **Repository boundary**: `VEDA` is the **MIT-licensed Turnkey EDA Distribution & Process-Isolated Toolchain Integrator** that orchestrates [`VPlatform`](./components/VPlatform) (MIT micro-kernel EDA plugin workbench, 10 built-in plugins, `vp-plugin-vericore` adapter, and high-version Linux private runtime), [`CI-VeriCore`](./components/CI-VeriCore) (LGPL-2.1-only headless RTL Lint / native LSP 3.17 / Tier-3 Auto-Formal engine), our clean-room `.fsdb` `SubprocessWaveBackend` wrapper (`tools/wrappers/veda-fsdb-bridge`), and the **16 real third-party enhancement tools & runtimes** invoked by `VPlatform` and `CI-VeriCore` strictly across **OS process boundaries** (`Unix Domain Socket`, `stdio` JSON-RPC 2.0, CLI pipes, and file artifact exchange). `VEDA` contains **zero** static or dynamic FFI links to LGPL, GPL, or proprietary libraries and does **not** fabricate unreleased external plugins — preserving clean license isolation ("mere aggregation") at all times.

---

## 1. Read first

- At the start of every session, read this file, then inspect `package.json`, `.gitmodules`, `manifests/versions.env`, `manifests/components.toml`, `docs/en/00-architecture-overview.md`, `docs/en/01-license-isolation-and-compliance.md`, `docs/en/RELEASING.md`, `.github/workflows/`, and `scripts/gates.sh`.
- Prefer this repository's own scripts, manifests, and tests over assumptions. When a document and the code disagree, report the conflict explicitly instead of silently picking one.
- Never guess unimplemented commands, paths, plugins, or versions; inspect `components/VPlatform` and `components/CI-VeriCore` read-only whenever verifying upstream hooks or discovery rules.

---

## 2. Plan before acting

- State the goal in one sentence, then list the steps you will take.
- Keep a live checklist for any task with two or more steps, and update it as steps finish.
- Surface open questions, submodule SHA bumps, tool-mounting changes, and licensing/redistribution impacts before making a large change.

---

## 3. Small diffs & manifest ownership

- Make the smallest change that satisfies the request; no drive-by refactors and no reformatting of untouched files.
- Match the style, naming, and bilingual documentation symmetry already in the tree.
- Root manifests (`LICENSE`, `package.json`, `.gitmodules`, `manifests/versions.env`, `manifests/components.toml`) are workspace-level governance files: do not modify them unless the task explicitly owns component pinning, tool mounting, or release version updates.
- **Never edit files directly inside `components/VPlatform` or `components/CI-VeriCore`** from a `VEDA` task — upstream changes must land in their respective upstream repositories first and then be promoted into `VEDA` via an explicit submodule SHA bump PR.

---

## 4. Architecture invariants & canonical commands

### 4.1 Hard architectural invariants

- **Integrator License Boundary (`MIT`, enforced fail-closed by `scripts/check-license-isolation.mjs`)**:
  - `VEDA` root code, CLI scripts (`bin/veda`, `scripts/*`), and clean-room wrappers (`tools/wrappers/*`) are strictly **MIT-licensed** with zero GPL/LGPL/proprietary source or binary linkage.
  - Every third-party tool in `manifests/components.toml` must declare `spdx_license`, `isolation_tier`, `coupling_mode = "os-subprocess"`, `ipc_contract`, `env_mode`, `upstream_hook`, and `redistribute_in_default_bundle`.
  - **Four-Tier Compliance Ring**:
    - **Tier A (`tier-a-permissive`)**: MIT / Apache-2.0 / BSD / ISC components (`electron`, `libslang`, `verible-verilog-format`, `slang-format`, `yosys`/`yosys-smtbmc`, `yosys-slang`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`, host `svn`/`ssh`) — eligible for optional permissive tool packs (`tools/packs/`) with attribution notices.
    - **Tier B (`tier-b-weak-copyleft`)**: LGPL / MPL standalone executables (`CI-VeriCore` `vericore-cli` under LGPL-2.1-only, `surfer` WCP under MPL-2.0) — executed strictly as isolated OS processes; user replacement hooks (`VPLATFORM_VERICORE_BIN`, `VEDA_SURFER_BIN`) must always remain functional.
    - **Tier C (`tier-c-gpl-byot`)**: Strong-copyleft GPL tools (`ghdl`, host `git`) — **`redistribute_in_default_bundle = false` is mandatory**; never bundled in default VEDA release archives; discovered from host `PATH` or user-local explicit opt-in (`veda fetch-tools --tier optin-gpl --ack-gpl-byot` -> `~/.veda/optin-gpl/bin`).
    - **Tier D (`tier-d-commercial`)**: Proprietary enterprise EDA tools (`fsdb2vcd`/`verdi`, `spyglass`, `vcs`, `xrun`, `bsub`) — **`redistribute_in_default_bundle = false` and `env_mode = "host-clean"` are mandatory**; zero vendor headers, `.lib`, `.libdb`, `.fsdb`, or binaries may ever enter Git.
- **Upstream Contract Fidelity (`tests/integrator.test.mjs`)**:
  - Every pinned SHA-256 digest (`VPLATFORM_ELECTRON_LINUX_X64_SHA256`, `SLANG_SHA256`), environment variable (`VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER`, `VERICORE_YOSYS`, `VERICORE_YOSYS_SLANG`, `VERICORE_FORMAL_SOLVER`, `VERICORE_VHDL_WORKER`, `VERICORE_GHDL`), and binary candidate name in `manifests/` must match real upstream code in `components/VPlatform` and `components/CI-VeriCore`.
  - Future out-of-tree plugins (such as `vp-ext-scala-hdl` or `vp-ext-cocotb`) belong in separate repositories and drop into `$VPLATFORM_PLUGIN_PATH` when ready — never fabricate placeholder plugins inside `VEDA`.
- **Zero-Port IPC & Dual Execution Environment Isolation**:
  - All integrated daemons and sidecars (including `tools/wrappers/veda-fsdb-bridge`) open **0 listening TCP ports**; IPC uses `Unix Domain Sockets` or `stdin`/`stdout` `Content-Length` JSON-RPC 2.0.
  - Modern standalone tools run in `PlatformBundledEnv`; host VCS (`git`/`svn`), `ssh`, `fsdb2vcd` / `.fsdb` bridge, `ghdl`, and commercial EDA tools (`vcs`, `verdi`, `spyglass`, `xrun`, `bsub`) run strictly in scrubbed `HostCleanEnv`.
- **Optional Tools & Graceful Degradation**:
  - Resolution order follows `VPlatform` and `CI-VeriCore`: **`explicit > platform-bundled > plugin-pack > local-checkout > host-PATH > env`**.
  - Missing optional enhancement tools are normal — report one concise status row in `bin/veda doctor` and disable only that optional capability; never crash or flood errors.
- **100% Bilingual Documentation Symmetry (`scripts/check-bilingual-docs.mjs`)**:
  - Every English Markdown document (`README.md`, `AGENT.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `THIRD_PARTY_NOTICES.md`, `tools/README.md`, `docs/en/*.md`) MUST have a complete 1:1 Simplified Chinese counterpart (`*.zh-CN.md` / `docs/zh-CN/*.md`) with matching structural headings and zero broken relative links.

### 4.2 Canonical build, gate & orchestrator commands (GitHub Actions + local parity)

- Unified local & CI gate runner: `bash scripts/gates.sh --job all`
- Individual gates:
  - Static lint, bash syntax, hygiene, secrets & Conventional Commits: `bash scripts/gates.sh --job static-lint`
  - Submodule `dev` SHA pin & clean-tree audit: `bash scripts/gates.sh --job submodules`
  - 4-Tier license isolation + 4 negative-control falsification tests: `bash scripts/gates.sh --job license-isolation`
  - 1:1 EN/zh-CN bilingual documentation parity & link check: `bash scripts/gates.sh --job bilingual-docs`
  - Upstream contract parity, `veda-fsdb-bridge` JSON-RPC E2E & CLI tests: `bash scripts/gates.sh --job integrator-test`
  - Live `./bin/veda doctor` & JSON output smoke check: `bash scripts/gates.sh --job doctor-smoke`
- Unified Integrator CLI (`bin/veda`):
  - Toolchain & license matrix inspection: `./bin/veda doctor [--json]`
  - Submodule pin verification / sync: `./bin/veda sync --check`
  - Export integrated runtime environment: `eval "$(./bin/veda env)"`
  - Policy-gated tool pack provisioning: `./bin/veda fetch-tools --tier permissive --dry-run`
  - Assemble turnkey VEDA distribution: `./bin/veda assemble --dry-run` (or `--full` / `--headless`)
  - Launch integrated workbench / host: `./bin/veda launch [args...]`

---

## 5. Verification

- Re-run every gate covering your change and quote the observed command and output.
- Never edit, weaken, or skip a test, fixture, negative-control falsification check, or CI gate to make a change pass; fix the root cause or report the defect.
- Every new compliance or isolation rule added to `scripts/check-license-isolation.mjs` must include a negative-control self-test proving it fails closed on violation.
- Never cite stale logs as proof of current tree health; re-run on the final committed tree.

---

## 6. Git discipline

Full workflow and release checklist live in [docs/en/RELEASING.md](./docs/en/RELEASING.md) ([简体中文](./docs/zh-CN/RELEASING.md)). Hard rules (aligned with `VPlatform` and `CI-VeriCore`):

- Work lands through pull requests; **never commit directly to `main` or `dev`**.
  - `dev` is the permanent integration line (tracking `VPlatform` `dev` + `CI-VeriCore` `dev`); `main` is the release line (`main` moves only when `release/v<ver>` promotes `dev`).
  - Short-lived working branches (`feat/<slug>`, `fix/<slug>`, `chore/<slug>`, `docs/<slug>`) branch off `dev` and merge into `dev` via PR (`--no-ff` merge commit allowed).
  - Published history is **never rewritten** (no `amend`, `rebase`, or `force-push` on shared branches).
- Stage **only** your task's declared write scope using explicit paths; **never** run `git add -A` and **never** run `git commit -a`. If `.git/index.lock` contends, retry instead of deleting the lock.
- Use Conventional Commits: `<type>(<scope>): <summary>` (e.g., `feat(cli): add unified veda doctor and tool mounting scripts`, `chore(submodules): bump VPlatform dev pin to dc363fe`), with explicit author/role identity when delegating (`-c user.name="..." -c user.email="..."`).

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
