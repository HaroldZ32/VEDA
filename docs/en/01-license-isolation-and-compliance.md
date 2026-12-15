# 01 · License Isolation & Compliance Architecture

> [**English**](./01-license-isolation-and-compliance.md) | [**简体中文**](../zh-CN/01-license-isolation-and-compliance.md)  
> **Gate**: `bash scripts/gates.sh --job license-isolation` (`scripts/check-license-isolation.mjs`)

---

## 1. Why Positioning VEDA as an Integrator Eliminates Copyleft Contamination

Combining MIT (`VPlatform`), LGPL-2.1 (`CI-VeriCore`), ISC/Apache-2.0/MIT formal tools (`yosys`, `verible`, `rIC3`, `z3`), MPL-2.0 (`surfer`), optional GPL-2.0+ tools (`ghdl`, host `git`), and proprietary enterprise EDA suites (`VCS`, `Verdi`, `SpyGlass`) inside a single monolithic binary would trigger severe open-source license conflicts.

**VEDA solves this architecturally by being a pure OS-Process-Isolated Integrator ("Mere Aggregation")**:

1. **Zero Static or Dynamic Linkage Across License Boundaries**:
   - `VEDA` contains no Rust/C/C++ code linked against `CI-VeriCore`, `ghdl`, `yosys`, or any commercial SDK.
   - `VPlatform` enforces its own MIT boundary with `cargo-deny` (`deny.toml`) and blocks banned copyleft `.so` libraries (`libreadline`, `libbfd`, `libfftw3`, `libgmp`, `libmpfr`) from entering its private Linux runtime closure (`packaging/runtime/assemble-runtime.sh`).
2. **Documented OS-Process IPC Only (`coupling_mode = "os-subprocess"`)**:
   - `VPlatform` communicates with `CI-VeriCore` strictly over standard **LSP 3.17 + `vericore/*` JSON-RPC 2.0** across a `0700` Unix Domain Socket.
   - `CI-VeriCore` invokes formatters (`verible-verilog-format` / `slang-format`), formal workers (`yosys` / `sby` / `rIC3` / `btormc` / `bitwuzla` / `z3`), and optional VHDL checkers (`vericore-vhdl-worker` / `ghdl`) strictly via separate child OS processes (`stdin`/`stdout` pipes or temporary `.btor2`/`.smt2`/`.vcd` files).
   - `VPlatform/crates/vp-wave` talks to `tools/wrappers/veda-fsdb-bridge` over zero-port `Content-Length` JSON-RPC 2.0 on `stdin`/`stdout`, and `veda-fsdb-bridge` invokes host `fsdb2vcd` as a clean child process in `HostCleanEnv`.
3. **Preserved LGPL-2.1 User Replacement Freedom**:
   - Under GNU LGPL v2.1, users must remain free to modify and substitute the LGPL component.
   - Because `vericore-cli` is shipped as a standalone executable (never statically linked) and `VPlatform` resolves it via `VPLATFORM_VERICORE_BIN` or `plugins/vp-plugin-vericore/bin/vericore-cli`, any user can drop in their own rebuilt `vericore-cli` without recompiling `VPlatform` or `VEDA`.
   - `assemble-veda.sh` always includes `CI-VeriCore`'s `LICENSE-LGPL-2.1` and `MANIFEST.txt` (recording exact Git commit SHA and `libslang` version) alongside `THIRD_PARTY_NOTICES-VEDA.md`.

---

## 2. The Four-Tier Compliance Ring

| Tier | Manifest Value | Licenses | Default Archive Policy | Execution Env | Concrete Components |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier A** | `tier-a-permissive` | MIT, Apache-2.0, BSD, ISC | Allowed in `tools/packs/` with notices | `PlatformBundledEnv` (`svn`/`ssh`: `HostCleanEnv`) | `VPlatform`, `electron`, `libslang`, `verible-verilog-format`, `slang-format`, `yosys`, `yosys-slang`, `sby`, `rIC3`, `btormc`, `bitwuzla`, `z3`, `vericore-vhdl-worker`, host `svn`/`ssh` |
| **Tier B** | `tier-b-weak-copyleft` | LGPL-2.1-only, MPL-2.0 | Standalone OS executable + separate license notice + swap env var | `PlatformBundledEnv` / `HostCleanEnv` | `CI-VeriCore` (`VPLATFORM_VERICORE_BIN`), `surfer` (`VEDA_SURFER_BIN`) |
| **Tier C** | `tier-c-gpl-byot` | GPL-2.0+, GPL-3.0+ | **Strictly forbidden in default bundles** (`redistribute_in_default_bundle = false`) | `HostCleanEnv` | `ghdl` (`VERICORE_GHDL` / `~/.veda/optin-gpl/bin`), host `git` |
| **Tier D** | `tier-d-commercial` | Proprietary | **Strictly forbidden in Git & bundles** (`redistribute_in_default_bundle = false`) | **Mandatory `HostCleanEnv`** | `fsdb2vcd`, `verdi`, `spyglass`, `vcs`, `xrun`, `bsub` |

---

## 3. Technical Enforcement & Negative-Control Falsification Gates

Compliance in `VEDA` is **code-enforced**, not just documented:

1. **`scripts/check-license-isolation.mjs` (`bash scripts/gates.sh --job license-isolation`)**:
   - Asserts root `LICENSE` is MIT and `[integrator].architecture == "process-isolated-aggregator"`.
   - Audits both submodules and all 16 tools in `manifests/components.toml` for valid SPDX IDs, valid isolation tiers, mandatory `coupling_mode = "os-subprocess"`, mandatory `replaceable_env_var` on LGPL submodules, and valid existing `upstream_hook` paths.
   - Runs **4 negative-control falsification tests** on every CI run to prove the gate fails closed if:
     - **NC-1**: Any `GPL`/`AGPL` tool sets `redistribute_in_default_bundle = true`;
     - **NC-2**: Any commercial tool sets `env_mode = "platform-bundled"`;
     - **NC-3**: Any tool specifies `coupling_mode = "static-link"`;
     - **NC-4**: Any tool omits `spdx_license` or uses an unknown `isolation_tier`.
2. **`scripts/fetch-tools.sh` (`--ack-gpl-byot` Guard)**:
   - Refuses `--tier optin-gpl` unless `--ack-gpl-byot` is passed explicitly, and stages `ghdl` exclusively into user-local `~/.veda/optin-gpl/bin` — never into `tools/packs/`.
   - Refuses `--tier commercial` / `--tier proprietary` unconditionally.
3. **`scripts/assemble-veda.sh` (Zero-GPL Archive Guard)**:
   - Scans the staged distribution directory before packing `.tar.zst` and aborts immediately if any GPL (`ghdl`) or commercial binary (`vcs`, `verdi`, `fsdb2vcd`, `spyglass`, `xrun`) is present.
