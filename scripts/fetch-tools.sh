#!/usr/bin/env bash
set -euo pipefail

# Offline-friendly external enhancement tool staging & SHA-256 cache verifier for VEDA.
#
# Scopes:
#   --scope pack       -> tools/packs/{permissive/bin,electron,slang} (formatters, formal tools, runtime caches)
#   --scope engine     -> tools/packs/{vp-plugin-vericore/bin,surfer/bin} (vericore-cli, surfer)
#   --scope local-vhdl -> ${VEDA_LOCAL_TOOLS_DIR:-$HOME/.veda/local-tools/bin} (optional local ghdl)

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

SCOPE="pack"
FROM_DIR=""
OFFLINE_CACHE=""
DRY_RUN=0
PACKS_ROOT="${VEDA_PACKS_DIR:-${REPO_ROOT}/tools/packs}"
LOCAL_TOOLS_DIR="${VEDA_LOCAL_TOOLS_DIR:-${HOME}/.veda/local-tools/bin}"

usage() {
    cat <<'EOF'
Usage: fetch-tools.sh [options]

Options:
  --scope <pack|engine|local-vhdl>  Tool group to stage (default: pack)
  --from-dir <dir>                  Stage matching prebuilt binaries from a local directory
  --offline-cache <dir>             Verify & stage SHA-256-pinned offline archives (Electron / libslang)
  --dry-run                         Print staging plan without modifying disk
  -h, --help                        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --scope)
            if [[ $# -lt 2 ]]; then echo "error: --scope requires an argument" >&2; exit 2; fi
            SCOPE="$2"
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

case "${SCOPE}" in
    pack|engine|local-vhdl) ;;
    *)
        echo "error: unsupported --scope '${SCOPE}' (expected pack | engine | local-vhdl)" >&2
        exit 2
        ;;
esac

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
    echo "staged: ${dst_dir}/${name}"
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

echo "==> VEDA fetch-tools (scope=${SCOPE}, dry_run=${DRY_RUN})"

if [[ "${SCOPE}" == "pack" ]]; then
    PACK_BIN_DIR="${PACKS_ROOT}/permissive/bin"
    PACK_YOSYS_PLUG="${PACKS_ROOT}/permissive/share/yosys/plugins"
    PACK_BINS=(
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
        stage_from_local_dir "${FROM_DIR}" "${PACK_BIN_DIR}" "${PACK_BINS[@]}"
        for slang_so in "${FROM_DIR}/slang.so" "${FROM_DIR}/share/yosys/plugins/slang.so" "${FROM_DIR}/lib/yosys/plugins/slang.so"; do
            if [[ -f "${slang_so}" ]]; then
                if [[ "${DRY_RUN}" -eq 1 ]]; then
                    echo "[dry-run] install -m 0644 '${slang_so}' '${PACK_YOSYS_PLUG}/slang.so'"
                else
                    mkdir -p "${PACK_YOSYS_PLUG}"
                    install -m 0644 "${slang_so}" "${PACK_YOSYS_PLUG}/slang.so"
                    echo "staged: ${PACK_YOSYS_PLUG}/slang.so"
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
                echo "staged: ${PACKS_ROOT}/electron/$(basename -- "${ELEC_ZIP}")"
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
                echo "staged: ${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"
            fi
        fi
    fi

    if [[ -z "${FROM_DIR}" && -z "${OFFLINE_CACHE}" ]]; then
        echo "Enhancement pack mount directories:"
        echo "  - Formatters, Formal & VHDL worker -> ${PACK_BIN_DIR}"
        echo "  - Yosys slang.so plugin            -> ${PACK_YOSYS_PLUG}/slang.so"
        echo "  - Electron v${VPLATFORM_ELECTRON_VERSION} archive  -> ${PACKS_ROOT}/electron/"
        echo "  - libslang ${SLANG_VERSION} tarball       -> ${PACKS_ROOT}/slang/"
        echo "Tip: pass '--from-dir /path/to/oss-cad-suite/bin' or '--offline-cache /path/to/cache'."
    fi
elif [[ "${SCOPE}" == "engine" ]]; then
    SURFER_BIN_DIR="${PACKS_ROOT}/surfer/bin"
    VC_BIN_DIR="${PACKS_ROOT}/vp-plugin-vericore/bin"
    if [[ -n "${FROM_DIR}" ]]; then
        if [[ ! -d "${FROM_DIR}" ]]; then
            echo "error: --from-dir does not exist: ${FROM_DIR}" >&2
            exit 1
        fi
        stage_from_local_dir "${FROM_DIR}" "${VC_BIN_DIR}" vericore-cli vericore-daemon
        stage_from_local_dir "${FROM_DIR}" "${SURFER_BIN_DIR}" surfer
    else
        echo "Engine & viewer mount directories:"
        echo "  - CI-VeriCore -> ${VC_BIN_DIR}/vericore-cli (or VPLATFORM_VERICORE_BIN)"
        echo "  - Surfer WCP  -> ${SURFER_BIN_DIR}/surfer   (or VEDA_SURFER_BIN)"
    fi
elif [[ "${SCOPE}" == "local-vhdl" ]]; then
    if [[ -n "${FROM_DIR}" ]]; then
        if [[ ! -d "${FROM_DIR}" ]]; then
            echo "error: --from-dir does not exist: ${FROM_DIR}" >&2
            exit 1
        fi
        stage_from_local_dir "${FROM_DIR}" "${LOCAL_TOOLS_DIR}" ghdl
    else
        HOST_GHDL="$(command -v ghdl 2>/dev/null || true)"
        if [[ -n "${HOST_GHDL}" ]]; then
            echo "Detected host ghdl on PATH: ${HOST_GHDL} (auto-discovered by CI-VeriCore)"
        else
            echo "No local ghdl found. Install via your OS package manager or pass '--from-dir <dir>' to mount into '${LOCAL_TOOLS_DIR}'."
        fi
    fi
fi
