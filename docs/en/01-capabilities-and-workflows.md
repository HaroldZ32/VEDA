# 01 · Core Capabilities & End-to-End RTL Workflows

> [**English**](./01-capabilities-and-workflows.md) | [**简体中文**](../zh-CN/01-capabilities-and-workflows.md)  
> **Related**: [00 · System Architecture](./00-architecture-overview.md) | [02 · External Enhancement Tools](./02-toolchain-catalog-and-mounting.md) | [03 · Deployment](./03-getting-started-and-deployment.md)

---

## 1. Hardware-Native Editing & Cross-Hierarchy Signal Tracing (`VEdit`)

`VEdit` pairs offline Monaco with bundled Verilog / SystemVerilog TextMate & Oniguruma grammars:
- **Project-Aware Highlighting**: Inactive `ifdef` / `ifndef` blocks dim automatically using active workspace macros and local defines.
- **Driver & Load Tracing**: Press `Alt+Shift+D` (drivers) or `Alt+Shift+L` (loads) on any signal identifier to inspect direct connections across instantiated submodules (expanding up to 64 instances automatically).
- **Encoding & Diff Safety**: `Reopen as` and `Save as` enforce lossless encoding checks before overwriting files on disk; right-click any tab for two-file side-by-side `Compare With...`.
- **Module-Scoped Problems**: `Ctrl+Shift+M` groups diagnostics by severity and rule, following the RTL module under the cursor (or pinning to file / workspace scope).

---

## 2. Large-SoC Incremental Lint, `.libdb`, `.vcilm` & SpyGlass Baseline Diff (`CI-VeriCore`)

`CI-VeriCore` combines a Rust incremental database (`vericore-db`) with C++20 `libslang` v12.2 and a built-in pure-Rust VHDL-2008 parser:
- **4-Tier Incremental Analysis**: Tier 0 single-file checks, Tier 1 intra-module edit reuse, Tier 2 cross-module interface propagation, and Tier 3 asynchronous formal jobs.
- **68 Built-In L1–L4 Rules**: Covers style, width mismatches, inferred latches, multi-driver nets, cross-hierarchy combinational loops, clock/reset domain integrity, FSM deadlocks, and array bounds.
- **Encrypted / Opaque IP Resilience**: Binary, non-UTF-8, or encrypted Verilog IP in shared SpyGlass filelists emits `VC-L1-SOURCE-SKIPPED` without interrupting full-chip elaboration, and automatically re-elaborates parent modules when a cleartext stub is saved over the path.
- **Liberty, Constraints & Hierarchical Abstraction**:
  - Precompile `.lib` directories once into `.libdb` via `vericore-cli libdb-compile`.
  - Apply SGDC / SDC clocks, resets, constant modes, and blackboxes.
  - Export subsystem `.vcilm` abstracts (`vericore-cli ilm-export`) preserving transitive feedthrough matrices, logic depth, clock/reset roles, and Block waivers for fast top-level signoff (`--vcilm-dir` + `--promoted-waivers-out`).
  - Compare results against existing SpyGlass `moresimple.rpt`, SARIF, or CSV baselines using `vericore-cli baseline-diff`.

---

## 3. Graph-RCA Signoff, Object-Level Waivers, Logic Cones & Sandbox AI Patching

- **`ChipInsight` + Graph-RCA**: Virtualized million-row table folds cascading downstream errors into root-cause clusters, paired with `.vcw.toml` object-level waiver management (create, audit stale waivers, promote Block -> Top) and SARIF 2.1.0 export.
- **Interactive `Schematic` Cones**: `elkjs` WebWorker + Canvas2D/`rbush` renders module block graphs and exact fault cones on demand with two-way source navigation.
- **Sandbox-Verified `AI Fixer` & `FIM`**: Feeds structured root-cause clusters and logic cones to private intranet LLM endpoints (zero-OpenSSL `ureq` + `rustls`), verifies generated patches inside a single-module sandbox, and displays a reviewable Diff before writing to disk.

---

## 4. Tier-3 Auto-Formal & Three-Pane Synchronized Waveform Debugging

- **Bounded Formal Verification**: Trigger `vericore-cli formal` or the workbench command `Run CI-VeriCore Auto-Formal` to check assertions, refute false combinational loops (`--refute-comb-loops`), and export counterexample `.vcd` traces.
- **Three-Pane Live Value Back-Annotation**: Built-in `wellen` opens GB-class VCD / FST / GHW dumps in under a second (`< 32 KB` viewport LOD frames) and jumps straight to the formal failure cycle. Moving the waveform cursor back-annotates live `0/1/X/Z` values onto both RTL source lines (`VEdit`) and logic gates (`Schematic`). External **Surfer WCP** sync and **`.fsdb`** waveforms (via `tools/wrappers/veda-fsdb-bridge`) plug into the exact same workflow.

---

## 5. Visual Git / 3-Way SVN Conflict Merge & Remote SSH Compute Mode

- **Git + Subversion 3-Way Merge**: Inspect working-copy diffs or compare any two historical SVN revisions with alignment slashes and chunk copy; resolve SVN text conflicts in a 3-column `Remote | Result | Local` editor (`From base`, `L+R` / `R+L`, `Keep edit`, `Save result`, `Mark resolved`) without accidental commits.
- **Zero-Port Remote Compute (`ssh --stdio-mux`)**: Run `./veda serve --stdio-mux` on a 64-core Linux compute server and connect locally via OpenSSH with zero listening TCP ports, while keeping the built-in `xterm.js` terminal in clean `HostCleanEnv` for `VCS`, `Verdi`, `SpyGlass`, `Xcelium`, and `LSF`.
