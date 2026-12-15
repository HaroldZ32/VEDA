# 04 · Integrator Packaging & Clean-Room Wrappers

> [**English**](./04-integrator-packaging-and-wrappers.md) | [**简体中文**](../zh-CN/04-integrator-packaging-and-wrappers.md)  
> **Key Files**: [`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. How `scripts/assemble-veda.sh` Assembles the Turnkey Distribution

Without modifying a single source line in `components/VPlatform` or `components/CI-VeriCore`, `scripts/assemble-veda.sh` orchestrates a clean 6-stage reproducible build:

1. **Build `CI-VeriCore` (`vericore-cli`)**: Invokes `components/CI-VeriCore/scripts/package-release.sh` (honoring `tools/packs/slang/` offline tarball cache if present) to compile baseline x86-64 `vericore-cli` + `vericore-daemon` with minimal dynamic link closure.
2. **Build `VPlatform` Portable Runtime**: Invokes `components/VPlatform/packaging/runtime/build.sh` (honoring `--headless` or cached `tools/packs/electron/*.zip`) to assemble the high-version private `glibc` loader, Electron micro-client, Rust `vplatform-host`, and MIT `vp-plugin-vericore` adapter.
3. **Stage Integrated Layout**: Unpacks the `VPlatform` runtime archive into `dist/veda-<ver>-linux-x86_64/` and drops `vericore-cli` + `vericore-daemon` straight into `plugins/vp-plugin-vericore/bin/`, alongside `licenses/ci-vericore/LICENSE-LGPL-2.1` and `MANIFEST.txt`.
4. **Mount Tier A Permissive Packs & Clean-Room Bridge**: Copies `tools/packs/permissive/` (when staged), `tools/wrappers/veda-fsdb-bridge`, brand icons, and `THIRD_PARTY_NOTICES-VEDA.md`.
5. **Fail-Closed Zero-GPL & Zero-Commercial Audit**: Scans the entire staged tree and aborts immediately if `ghdl`, `vcs`, `verdi`, `fsdb2vcd`, `spyglass`, or `xrun` is present anywhere in the redistributable bundle.
6. **Emit Top-Level `./veda` Launcher & Reproducible `.tar.zst` + `SHA256SUMS`**: Emits `./veda` that exports default `VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER_DIR`, `VERICORE_YOSYS_DIR`, `VERICORE_FORMAL_SOLVER_DIR`, `VERICORE_YOSYS_SLANG`, and `VEDA_FSDB_BRIDGE_BIN` (always respecting explicit user env overrides) before `exec`ing `./vplatform "$@"`.

---

## 2. Clean-Room `.fsdb` / `.vcd` Sidecar Protocol (`tools/wrappers/veda-fsdb-bridge`)

`VPlatform/crates/vp-wave/src/external_backend.rs` defines an open, zero-port `SubprocessWaveBackend` protocol using `Content-Length: <bytes>\r\n\r\n<json>` JSON-RPC 2.0 frames over `stdin`/`stdout`. `tools/wrappers/veda-fsdb-bridge` implements this protocol cleanly in pure Python 3 under MIT License:

| JSON-RPC Method | Request Params | Wire Result |
| :--- | :--- | :--- |
| `wave/open` | `{ "path": "<.fsdb or .vcd>" }` | `{ "format", "timescale", "timescale_fs", "min_time_ps", "max_time_ps", "scope_count", "signal_count" }` |
| `wave/listScopes` | `{ "parent_path": null \| "tb_top" }` | `{ "scopes": [{ "name", "full_path", "kind", "children_count", "signal_count" }] }` |
| `wave/listSignals` | `{ "scope_path", "filter", "offset", "limit" }` | `{ "total", "signals": [{ "handle_id", "name", "full_path", "width", "var_type" }] }` |
| `wave/queryValuesAtTime` | `{ "paths": [...], "time_ps": 10000, "format": "hex" }` | `{ "values": { "tb_top.dut.data": "0xA5" } }` (preserves 4-state `X`/`Z`) |
| `wave/queryTransitions` | `{ "paths": [...], "start_time_ps", "end_time_ps", "format" }` | `{ "tracks": [{ "handle_id", "path", "width", "initial_value", "transitions": [[t, v], ...] }] }` |
| `wave/close` | `{}` | `{ "closed": true }` (cleans up ephemeral temp conversion files) |

Register it with `vplatform-host` via `host/wave.registerBackend` in `env_mode: "host-clean"` so host `fsdb2vcd` executes with scrubbed `VP_ORIG_*` EDA paths and zero license contamination.

---

## 3. Mounting Future External Plugins (`$VPLATFORM_PLUGIN_PATH`)

When independent external plugins are developed later in separate repositories (e.g., future Scala HDL or Python `cocotb` extensions using `VPlatform`'s `vplatform-sdk-<ver>.tar.gz` offline SDK), unpack their `.vpext` archives into any directory listed in `$VPLATFORM_PLUGIN_PATH` or `~/.vplatform/plugins/`. `VPlatform` discovers and loads them automatically at startup without modifying `VEDA`.
