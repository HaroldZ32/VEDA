# 04 · Portable Bundle Assembly & FSDB Waveform Bridge

> [**English**](./04-packaging-and-fsdb-bridge.md) | [**简体中文**](../zh-CN/04-packaging-and-fsdb-bridge.md)  
> **Key Files**: [`scripts/assemble-veda.sh`](../../scripts/assemble-veda.sh) · [`tools/wrappers/veda-fsdb-bridge`](../../tools/wrappers/veda-fsdb-bridge)

---

## 1. Dual-Package Portable Assembly (`scripts/assemble-veda.sh`)

`scripts/assemble-veda.sh` produces reproducible Linux x86_64 portable archives (compatible with CentOS 7.9+ without root or FUSE) in default `--package-mode dual`:

1. **Fetch & Verify Open-Source Enhancement Tools (`scripts/fetch-tools.sh --download`)**: Downloads/builds and smoke-tests Electron v33.4.11, `libslang v12.2` + standalone `slang` CLI, Verible static formatter, a surgically extracted OSS CAD Suite runtime (`scripts/extract-oss-cad-pack.py` providing `yosys`, `yosys-abc`, `yosys-smtbmc`, `yosys-slang` `slang.so`, `sby`, `btormc`, `bitwuzla`, `z3`, `ghdl`, and `surfer`), and `rIC3`.
2. **Build `CI-VeriCore` (`vericore-cli`)**: Runs `components/CI-VeriCore/scripts/package-release.sh` (using `tools/packs/slang/` when cached) to compile baseline x86-64 `vericore-cli` + `vericore-daemon` with minimal dynamic link closure.
3. **Build `VPlatform` Portable Runtime**: Ensures `pnpm install --frozen-lockfile` in `components/VPlatform`, then runs `components/VPlatform/packaging/runtime/build.sh` (supporting `--headless` or cached `tools/packs/electron/*.zip`) to assemble the private `glibc` loader, Electron micro-client, Rust `vplatform-host`, and `vp-plugin-vericore`.
4. **Emit Lightweight Core Portable Bundle (`dist/veda-<ver>-linux-x86_64.tar.gz`)**: Combines `VPlatform`, `plugins/vp-plugin-vericore/bin/{vericore-cli,vericore-daemon}`, `tools/wrappers/veda-fsdb-bridge`, brand icons, notices, and the `./veda` launcher (`./veda`, `./veda --selfcheck`, `./veda --doctor-tools`, `./veda vericore ...`), audited to contain zero host commercial binaries or external tool pack bloat.
5. **Emit Standalone Enhancement Tools Overlay Pack (`dist/veda-<ver>-tools-linux-x86_64.tar.gz`)**: Packages `tools/packs/{oss-cad,permissive,ghdl,surfer}` and `licenses/tools-pack/` under the exact same `veda-<ver>-linux-x86_64/` archive root so `tar -xzf` over the Core bundle activates all 11 open-source enhancement tools immediately (fail-closed if any required tool is missing).
6. **Verify & Emit Unified `dist/SHA256SUMS`**: Verifies both standard `.tar.gz` archives (unpackable natively with CentOS 7.9 `tar 1.26` without `zstd`) via `sha256sum -c` and keeps the merged `dist/veda-<ver>-linux-x86_64/` directory ready for local `./bin/veda launch`. (Also supports `--package-mode core`, `--package-mode all-in-one`, and optional `--also-zstd`.)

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
