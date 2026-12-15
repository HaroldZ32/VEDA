#!/usr/bin/env bash
set -euo pipefail

# Policy-gated third-party enhancement tool staging & offline cache verification for VEDA.
#
# Enforces VEDA's Four-Tier License Isolation Architecture:
#   - Tier A (permissive)      -> tools/packs/{permissive/bin,electron,slang}
#   - Tier B (weak-copyleft)   -> tools/packs/{vp-plugin-vericore/bin,weak-copyleft/bin}
#   - Tier C (GPL BYOT opt-in) -> ONLY user-local ${VEDA_OPTIN_GPL_DIR:-$HOME/.veda/optin-gpl/bin}
#                                 and REQUIRES explicit --ack-gpl-byot (NEVER written to tools/packs/)
#   - Tier D (commercial EDA)  -> NEVER fetched or staged; discovered from host HostCleanEnv PATH.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

TIER="permissive"
FROM_DIR=""
OFFLINE_CACHE=""
ACK_GPL_BYOT=0
DRY_RUN=0
PACKS_ROOT="${VEDA_PACKS_DIR:-${REPO_ROOT}/tools/packs}"
OPTIN_GPL_DIR="${VEDA_OPTIN_GPL_DIR:-${HOME}/.veda/optin-gpl/bin}"

usage() {
    cat <<'EOF'
Usage: fetch-tools.sh [options]

Options:
  --tier <permissive|weak-copyleft|optin-gpl>  Compliance tier to provision (default: permissive)
  --from-dir <dir>                             Mount matching prebuilt binaries from a local directory
  --offline-cache <dir>                        Verify & stage SHA-256-pinned offline archives (Electron / libslang)
  --ack-gpl-byot                               Explicitly acknowledge user-local GPL BYOT staging (required for optin-gpl)
  --dry-run                                    Print staging plan without modifying disk
  -h, --help                                   Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --tier)
            if [[ $# -lt 2 ]]; then echo "error: --tier requires an argument" >&2; exit 2; fi
            TIER="$2"
            shift 2
            ;;
        --from-dir)
            if [[ $# -lt 2 ]]; then echo "error: --from-dir requires a directory" >&2; exit 2; fi
            FROM_DIR="$2"
            shift 2
            ;;
        --offline-cache)
            if [[ $# -lt 2 ]]; then echo "error: --offline-cache requires a directory" >&2; exit 2; fi
            OFFLINE_CACHE="$2"
            shift 2
            ;;
        --ack-gpl-byot)
            ACK_GPL_BYOT=1
            shift
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

case "${TIER}" in
    permissive|weak-copyleft|optin-gpl) ;;
    commercial|proprietary)
        echo "error: Tier D commercial EDA tools are NEVER fetched or redistributed by VEDA; configure them on your host PATH for HostCleanEnv." >&2
        exit 1
        ;;
    *)
        echo "error: unsupported --tier '${TIER}' (expected permissive | weak-copyleft | optin-gpl)" >&2
        exit 2
        ;;
esac

if [[ "${TIER}" == "optin-gpl" && "${ACK_GPL_BYOT}" -ne 1 ]]; then
    echo "error: refusing Tier C GPL BYOT staging without explicit '--ack-gpl-byot'." >&2
    echo "hint: GPL tools (e.g. ghdl) are NEVER bundled into default VEDA archives and install only into user-local '${OPTIN_GPL_DIR}'." >&2
    exit 1
fi

stage_bin() {
    local src="$1"
    local dst_dir="$2"
    local name
    name="$(basename -- "${src}")"
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        echo "[dry-run] install -m 0755 '${src}' '${dst_dir}/${name}'"
        return 0
    fi
    mkdir -p "${dst_dir}"
    install -m 0755 "${src}" "${dst_dir}/${name}"
    echo "mounted: ${dst_dir}/${name}"
}

verify_sha256_file() {
    local file="$1"
    local expected="$2"
    local label="$3"
    local actual
    actual="$(sha256sum "${file}" | awk '{print $1}')"
    if [[ "${actual}" != "${expected}" ]]; then
        echo "error: SHA-256 mismatch for ${label} (${file}): expected ${expected}, got ${actual}" >&2
        exit 1
    fi
    echo "sha256 OK: ${label} (${actual})"
}

stage_from_local_dir() {
    local src_dir="$1"
    local dst_dir="$2"
    shift 2
    local bins=("$@")
    local count=0
    for b in "${bins[@]}"; do
        if [[ -x "${src_dir}/${b}" ]]; then
            stage_bin "${src_dir}/${b}" "${dst_dir}"
            count=$((count + 1))
        elif [[ -x "${src_dir}/bin/${b}" ]]; then
            stage_bin "${src_dir}/bin/${b}" "${dst_dir}"
            count=$((count + 1))
        fi
    done
    echo "staged ${count} executable(s) from '${src_dir}' -> '${dst_dir}'"
}

echo "==> VEDA fetch-tools (tier=${TIER}, dry_run=${DRY_RUN})"

if [[ "${TIER}" == "permissive" ]]; then
    PERM_BIN_DIR="${PACKS_ROOT}/permissive/bin"
    PERM_YOSYS_PLUG="${PACKS_ROOT}/permissive/share/yosys/plugins"
    PERMISSIVE_BINS=(
        verible-verilog-format
        slang-format
        yosys
        yosys-smtbmc
        sby
        rIC3
        ric3
        btormc
        bitwuzla
        z3
        vericore-vhdl-worker
        rust_hdl_worker
    )

    if [[ -n "${FROM_DIR}" ]]; then
        if [[ ! -d "${FROM_DIR}" ]]; then
            echo "error: --from-dir does not exist: ${FROM_DIR}" >&2
            exit 1
        fi
        stage_from_local_dir "${FROM_DIR}" "${PERM_BIN_DIR}" "${PERMISSIVE_BINS[@]}"
        for slang_so in "${FROM_DIR}/slang.so" "${FROM_DIR}/share/yosys/plugins/slang.so" "${FROM_DIR}/lib/yosys/plugins/slang.so"; do
            if [[ -f "${slang_so}" ]]; then
                if [[ "${DRY_RUN}" -eq 1 ]]; then
                    echo "[dry-run] install -m 0644 '${slang_so}' '${PERM_YOSYS_PLUG}/slang.so'"
                else
                    mkdir -p "${PERM_YOSYS_PLUG}"
                    install -m 0644 "${slang_so}" "${PERM_YOSYS_PLUG}/slang.so"
                    echo "mounted: ${PERM_YOSYS_PLUG}/slang.so"
                fi
                break
            fi
        done
    fi

    if [[ -n "${OFFLINE_CACHE}" ]]; then
        if [[ ! -d "${OFFLINE_CACHE}" ]]; then
            echo "error: --offline-cache does not exist: ${OFFLINE_CACHE}" >&2
            exit 1
        fi
        ELEC_ZIP="${OFFLINE_CACHE}/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"
        if [[ -f "${ELEC_ZIP}" ]]; then
            verify_sha256_file "${ELEC_ZIP}" "${VPLATFORM_ELECTRON_LINUX_X64_SHA256}" "Electron v${VPLATFORM_ELECTRON_VERSION}"
            if [[ "${DRY_RUN}" -eq 1 ]]; then
                echo "[dry-run] stage '${ELEC_ZIP}' -> '${PACKS_ROOT}/electron/'"
            else
                mkdir -p "${PACKS_ROOT}/electron"
                cp -f "${ELEC_ZIP}" "${PACKS_ROOT}/electron/"
                echo "mounted: ${PACKS_ROOT}/electron/$(basename -- "${ELEC_ZIP}")"
            fi
        fi
        SLANG_TGZ="${OFFLINE_CACHE}/slang-${SLANG_VERSION}.tar.gz"
        [[ -f "${SLANG_TGZ}" ]] || SLANG_TGZ="${OFFLINE_CACHE}/${SLANG_VERSION}.tar.gz"
        if [[ -f "${SLANG_TGZ}" ]]; then
            verify_sha256_file "${SLANG_TGZ}" "${SLANG_SHA256}" "libslang ${SLANG_VERSION}"
            if [[ "${DRY_RUN}" -eq 1 ]]; then
                echo "[dry-run] stage '${SLANG_TGZ}' -> '${PACKS_ROOT}/slang/'"
            else
                mkdir -p "${PACKS_ROOT}/slang"
                cp -f "${SLANG_TGZ}" "${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"
                echo "mounted: ${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"
            fi
        fi
    fi

    if [[ -z "${FROM_DIR}" && -z "${OFFLINE_CACHE}" ]]; then
        echo "Tier A permissive mount slots:"
        echo "  - Formatters & Formal & VHDL worker -> ${PERM_BIN_DIR}"
        echo "  - Yosys slang.so plugin             -> ${PERM_YOSYS_PLUG}/slang.so"
        echo "  - Electron v${VPLATFORM_ELECTRON_VERSION} archive   -> ${PACKS_ROOT}/electron/"
        echo "  - libslang ${SLANG_VERSION} tarball        -> ${PACKS_ROOT}/slang/"
        echo "Tip: pass '--from-dir /path/to/oss-cad-suite/bin' or '--offline-cache /path/to/cache' to mount local binaries/archives offline."
    fi
elif [[ "${TIER}" == "weak-copyleft" ]]; then
    WC_BIN_DIR="${PACKS_ROOT}/weak-copyleft/bin"
    VC_BIN_DIR="${PACKS_ROOT}/vp-plugin-vericore/bin"
    if [[ -n "${FROM_DIR}" ]]; then
        if [[ ! -d "${FROM_DIR}" ]]; then
            echo "error: --from-dir does not exist: ${FROM_DIR}" >&2
            exit 1
        fi
        stage_from_local_dir "${FROM_DIR}" "${VC_BIN_DIR}" vericore-cli vericore-daemon
        stage_from_local_dir "${FROM_DIR}" "${WC_BIN_DIR}" surfer
    else
        echo "Tier B weak-copyleft process-isolated mount slots:"
        echo "  - CI-VeriCore (LGPL-2.1)  -> ${VC_BIN_DIR}/vericore-cli (swappable via VPLATFORM_VERICORE_BIN)"
        echo "  - Surfer WCP  (MPL-2.0)   -> ${WC_BIN_DIR}/surfer       (swappable via VEDA_SURFER_BIN)"
        echo "Tip: pass '--from-dir <dir>' to mount local binaries, or build CI-VeriCore via './bin/veda assemble --full'."
    fi
elif [[ "${TIER}" == "optin-gpl" ]]; then
    echo "GPL BYOT acknowledged: staging strictly into user-local '${OPTIN_GPL_DIR}' (NEVER into tools/packs/)."
    if [[ -n "${FROM_DIR}" ]]; then
        if [[ ! -d "${FROM_DIR}" ]]; then
            echo "error: --from-dir does not exist: ${FROM_DIR}" >&2
            exit 1
        fi
        stage_from_local_dir "${FROM_DIR}" "${OPTIN_GPL_DIR}" ghdl
    else
        HOST_GHDL="$(command -v ghdl 2>/dev/null || true)"
        if [[ -n "${HOST_GHDL}" ]]; then
            echo "Detected host ghdl on PATH: ${HOST_GHDL} (CI-VeriCore auto-discovers it via PATH / VERICORE_GHDL)"
        else
            echo "No local ghdl found. Install ghdl via your OS package manager or pass '--from-dir <dir>' to mount into '${OPTIN_GPL_DIR}'."
        fi
    fi
fi
