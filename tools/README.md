# VEDA Tool Mount Slots & Waveform Bridge (`tools/`)

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

This directory holds gitignored local enhancement tool staging folders (`tools/packs/`) and the built-in `.fsdb`/`.vcd` waveform bridge (`tools/wrappers/`).

---

## 1. `tools/packs/` — Local Tool & Offline Cache Directory (Gitignored)

Populate optional local enhancement binaries or offline archives using `./bin/veda fetch-tools`:

```text
tools/packs/
├── permissive/
│   ├── bin/                       # verible-verilog-format, slang-format, yosys, yosys-smtbmc, sby, rIC3, btormc, bitwuzla, z3, vericore-vhdl-worker
│   └── share/yosys/plugins/
│       └── slang.so               # optional yosys-slang SV frontend module
├── electron/                      # SHA-256-verified Electron v33.4.11 ZIP or extracted dir
├── slang/                         # SHA-256-verified libslang v12.2 source tarball for offline CI-VeriCore build
├── vp-plugin-vericore/
│   └── bin/                       # vericore-cli & vericore-daemon (or override via VPLATFORM_VERICORE_BIN)
└── surfer/
    └── bin/                       # optional surfer WCP waveform viewer
```

Optional local `ghdl` is staged into `~/.veda/local-tools/bin` via `./bin/veda fetch-tools --scope local-vhdl --from-dir <dir>` or auto-discovered from host `PATH` / `VERICORE_GHDL`.

---

## 2. `tools/wrappers/veda-fsdb-bridge` — `.fsdb` / `.vcd` JSON-RPC Waveform Sidecar

`tools/wrappers/veda-fsdb-bridge` implements `VPlatform/crates/vp-wave/src/external_backend.rs`'s `SubprocessWaveBackend` protocol (`Content-Length` JSON-RPC 2.0 over `stdin`/`stdout`, 0 TCP ports):
- Methods: `wave/open`, `wave/listScopes`, `wave/listSignals`, `wave/queryValuesAtTime`, `wave/queryTransitions`, `wave/close`.
- Opens `.fsdb` by invoking the user's host `fsdb2vcd` (or `$VEDA_FSDB2VCD_BIN`) inside `HostCleanEnv` to stream 4-state (`0`/`1`/`X`/`Z`) values and transitions straight into `VPlatform`'s waveform, schematic, and editor panels; also reads `.vcd` directly.
