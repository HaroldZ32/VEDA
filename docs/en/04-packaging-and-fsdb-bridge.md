# 04 · Portable Bundle Assembly & FSDB Waveform Bridge

> [**English**](./04-packaging-and-fsdb-bridge.md) | [**简体中文**](../zh-CN/04-packaging-and-fsdb-bridge.md)  
> **Key Files**: [`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. Portable Bundle Assembly (`scripts/assemble-veda.sh`)

`scripts/assemble-veda.sh` produces a self-contained, reproducible Linux x86_64 archive (compatible with CentOS 7.9+ without root or FUSE) in six steps:

1. **Build `CI-VeriCore` (`vericore-cli`)**: Runs `components/CI-VeriCore/scripts/package-release.sh` (using `tools/packs/slang/` when cached) to compile baseline x86-64 `vericore-cli` + `vericore-daemon` with minimal dynamic link closure.
2. **Build `VPlatform` Portable Runtime**: Runs `components/VPlatform/packaging/runtime/build.sh` (supporting `--headless` or cached `tools/packs/electron/*.zip`) to assemble the private `glibc` loader, Electron micro-client, Rust `vplatform-host`, and `vp-plugin-vericore`.
3. **Stage Integrated Layout**: Unpacks the `VPlatform` bundle into `dist/veda-<ver>-linux-x86_64/` and installs `vericore-cli` + `vericore-daemon` directly into `plugins/vp-plugin-vericore/bin/`.
4. **Mount Staged Tool Packs & FSDB Bridge**: Copies any staged `tools/packs/permissive/`, `tools/wrappers/veda-fsdb-bridge`, brand icons, and license notices into the bundle.
5. **Verify Staged Contents**: Confirms no host-only binaries (`ghdl`, `vcs`, `verdi`, `fsdb2vcd`, `spyglass`, `xrun`) entered the archive.
6. **Emit `./veda` Launcher & Reproducible `.tar.zst` + `SHA256SUMS`**: Generates top-level `./veda` wiring `VPLATFORM_VERICORE_BIN`, `VERICORE_FORMATTER_DIR`, `VERICORE_YOSYS_DIR`, `VERICORE_FORMAL_SOLVER_DIR`, `VERICORE_YOSYS_SLANG`, and `VEDA_FSDB_BRIDGE_BIN` (always preserving explicit user overrides) before `exec`ing `./vplatform "$@"`.

---

## 2. `.fsdb` / `.vcd` Waveform Sidecar (`tools/wrappers/veda-fsdb-bridge`)

`VPlatform/crates/vp-wave/src/external_backend.rs` exposes a zero-port `SubprocessWaveBackend` protocol using `Content-Length: <bytes>\r\n\r\n<json>` JSON-RPC 2.0 frames over `stdin`/`stdout`. `tools/wrappers/veda-fsdb-bridge` implements this protocol cleanly in Python 3:

| JSON-RPC Method | Request Params | Wire Result |
| :--- | :--- | :--- |
| `wave/open` | `{ "path": "<.fsdb or .vcd>" }` | `{ "format", "timescale", "timescale_fs", "min_time_ps", "max_time_ps", "scope_count", "signal_count" }` |
| `wave/listScopes` | `{ "parent_path": null \| "tb_top" }` | `{ "scopes": [{ "name", "full_path", "kind", "children_count", "signal_count" }] }` |
| `wave/listSignals` | `{ "scope_path", "filter", "offset", "limit" }` | `{ "total", "signals": [{ "handle_id", "name", "full_path", "width", "var_type" }] }` |
| `wave/queryValuesAtTime` | `{ "paths": [...], "time_ps": 10000, "format": "hex" }` | `{ "values": { "tb_top.dut.data": "0xA5" } }` (preserves 4-state `X`/`Z`) |
| `wave/queryTransitions` | `{ "paths": [...], "start_time_ps", "end_time_ps", "format" }` | `{ "tracks": [{ "handle_id", "path", "width", "initial_value", "transitions": [[t, v], ...] }] }` |
| `wave/close` | `{}` | `{ "closed": true }` (cleans up ephemeral temp conversion files) |

When registered with `vplatform-host` via `host/wave.registerBackend` in `env_mode: "host-clean"`, `.fsdb` files convert seamlessly through the user's host `fsdb2vcd` inside `HostCleanEnv` and feed directly into `VPlatform`'s three-pane waveform/schematic/editor back-annotation.

---

## 3. Adding Future External Plugins (`$VPLATFORM_PLUGIN_PATH`)

External plugins built with `VPlatform`'s offline SDK (`vplatform-sdk-<ver>.tar.gz`) can be unpacked into any directory on `$VPLATFORM_PLUGIN_PATH` (such as a shared team NFS path) or `~/.vplatform/plugins/`, and load automatically at startup with zero rebuild of `VEDA`.
