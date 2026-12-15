# VEDA Tool Mount Slots & Clean-Room Wrappers (`tools/`)

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

This directory separates **gitignored third-party binary staging packs (`tools/packs/`)** from **MIT-licensed clean-room integration wrappers (`tools/wrappers/`)**.

---

## 1. `tools/packs/` — Offline Staging Slots (Gitignored)

Never commit downloaded or compiled binaries into `tools/packs/`. Populate them locally using `./bin/veda fetch-tools`:

```text
tools/packs/
├── permissive/
│   ├── bin/                       # Tier A: verible-verilog-format, slang-format, yosys, yosys-smtbmc, sby, rIC3, btormc, bitwuzla, z3, vericore-vhdl-worker
│   └── share/yosys/plugins/
│       └── slang.so               # Tier A: optional yosys-slang SV frontend module
├── electron/                      # Tier A: SHA-256-verified Electron v33.4.11 ZIP or extracted dir
├── slang/                         # Tier A: SHA-256-verified libslang v12.2 source tarball for offline CI-VeriCore build
├── vp-plugin-vericore/
│   └── bin/                       # Tier B: standalone LGPL-2.1 vericore-cli & vericore-daemon (swappable via VPLATFORM_VERICORE_BIN)
└── weak-copyleft/
    └── bin/                       # Tier B: optional MPL-2.0 surfer WCP viewer
```

> **GPL Isolation Notice**: Tier C strong-copyleft tools (`ghdl`) are **never** placed under `tools/packs/`. They are discovered from host `PATH`, `VERICORE_GHDL`, or explicit user-local opt-in `~/.veda/optin-gpl/bin` (`./bin/veda fetch-tools --tier optin-gpl --ack-gpl-byot`).

---

## 2. `tools/wrappers/veda-fsdb-bridge` — Clean-Room `.fsdb` / `.vcd` JSON-RPC Sidecar

`tools/wrappers/veda-fsdb-bridge` is a pure-Python 3 MIT-licensed executable implementing `VPlatform/crates/vp-wave/src/external_backend.rs`'s `SubprocessWaveBackend` protocol (`Content-Length` JSON-RPC 2.0 over `stdin`/`stdout`, 0 TCP ports):
- Supported RPC methods: `wave/open`, `wave/listScopes`, `wave/listSignals`, `wave/queryValuesAtTime`, `wave/queryTransitions`, `wave/close`.
- When opening `.fsdb` in `HostCleanEnv`, it delegates to the user's host-installed `fsdb2vcd` (or `$VEDA_FSDB2VCD_BIN`) to produce an ephemeral temporary VCD and serves exact 4-state (`0`/`1`/`X`/`Z`) queries back to `vplatform-host` without linking a single proprietary vendor library.
- Direct `.vcd` input is also supported for deterministic clean-room testing.
