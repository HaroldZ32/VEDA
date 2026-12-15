# VEDA Tool Mount Slots & Waveform Bridge (`tools/`)

> [**English**](./README.md) | [**简体中文**](./README.zh-CN.md)

This directory holds gitignored local enhancement tool staging folders (`tools/packs/`) and the built-in `.fsdb`/`.vcd` waveform bridge (`tools/wrappers/`).

---

## 1. `tools/packs/` — Local Tool & Offline Cache Directory (Gitignored)

Populate enhancement binaries and offline archives automatically with `./bin/veda fetch-tools --download` (or offline via `--from-dir` / `--offline-cache`):

```text
tools/packs/
├── oss-cad/                       # Surgically extracted YosysHQ OSS CAD Suite runtime (self-contained ld-linux, lib, py3bin, share/yosys, lib/ghdl)
├── permissive/
│   ├── bin/                       # verible-verilog-format, slang, yosys, yosys-abc, yosys-smtbmc, sby, rIC3, ric3, btormc, bitwuzla, z3
│   ├── libexec/ & lib/            # ELF payloads wrapped by private-loader launchers (slang, rIC3)
│   └── share/yosys/plugins/
│       └── slang.so               # yosys-slang SV-2017/2023 frontend module
├── ghdl/
│   └── bin/                       # ghdl (VHDL-2008 analyzer with bundled IEEE stdlibs in oss-cad/lib/ghdl)
├── surfer/
│   └── bin/                       # surfer WCP waveform viewer (CentOS 7.9+ private-loader wrapper)
├── electron/                      # SHA-256-verified Electron v33.4.11 ZIP
├── slang/                         # SHA-256-verified libslang v12.2 source tarball for offline CI-VeriCore build
└── licenses/                      # Upstream license notices packaged into licenses/tools-pack/
```

When `./bin/veda assemble --full` runs in default `--package-mode dual`, these staged enhancement tools are packed into the drop-in overlay archive `dist/veda-<ver>-tools-linux-x86_64.tar.gz` (CentOS 7.9 native `tar -xzf`). Optional local `ghdl` can still be overridden via `~/.veda/local-tools/bin`, host `PATH`, or `VERICORE_GHDL`.

---

## 2. `tools/wrappers/veda-fsdb-bridge` — `.fsdb` / `.vcd` JSON-RPC Waveform Sidecar

`tools/wrappers/veda-fsdb-bridge` implements `VPlatform/crates/vp-wave/src/external_backend.rs`'s `SubprocessWaveBackend` protocol (`Content-Length` JSON-RPC 2.0 over `stdin`/`stdout`, 0 TCP ports):
- Methods: `wave/open`, `wave/listScopes`, `wave/listSignals`, `wave/queryValuesAtTime`, `wave/queryTransitions`, `wave/close`.
- Opens `.fsdb` by invoking the user's host `fsdb2vcd` (or `$VEDA_FSDB2VCD_BIN`) inside `HostCleanEnv` to stream 4-state (`0`/`1`/`X`/`Z`) values and transitions straight into `VPlatform`'s waveform, schematic, and editor panels; also reads `.vcd` directly.
