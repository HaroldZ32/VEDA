#!/usr/bin/env bash
set -euo pipefail

# Turnkey VEDA Portable Distribution Assembler (Dual-Package by default).
#
# Produces relocatable Linux x86_64 `.tar.gz` archives (CentOS 7.9+ native `tar -xzf`, zero zstd/EPEL/root/FUSE):
#   Package 1 (Core):       dist/veda-<ver>-linux-x86_64.tar.gz
#     - VPlatform workbench, Rust host supervisor, Electron desktop shell, private glibc runtime
#     - CI-VeriCore (vericore-cli / vericore-daemon with statically compiled libslang v12.2)
#     - veda-fsdb-bridge waveform sidecar + top-level `./veda` launcher
#   Package 2 (Tools Pack): dist/veda-<ver>-tools-linux-x86_64.tar.gz
#     - Drop-in overlay extracting directly into veda-<ver>-linux-x86_64/tools/packs/
#     - Verible formatter, libslang CLI, Yosys + yosys-slang (slang.so) + yosys-smtbmc,
#       SymbiYosys (sby), rIC3, Boolector (btormc), Bitwuzla, Z3, GHDL (VHDL-2008), Surfer WCP
#   Checksums:              dist/SHA256SUMS

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

DRY_RUN=0
HEADLESS=0
NO_DOWNLOAD=0
ALSO_ZSTD=0
EMIT_LAUNCHER_ONLY=""
PACKAGE_MODE="dual"
OUT_DIR="${REPO_ROOT}/dist"
ELECTRON_ARCHIVE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --headless)
            HEADLESS=1
            shift
            ;;
        --no-download)
            NO_DOWNLOAD=1
            shift
            ;;
        --also-zstd)
            ALSO_ZSTD=1
            shift
            ;;
        --emit-launcher-only)
            if [[ $# -lt 2 ]]; then echo "error: --emit-launcher-only requires a file path" >&2; exit 2; fi
            EMIT_LAUNCHER_ONLY="$2"
            shift 2
            ;;
        --package-mode)
            if [[ $# -lt 2 ]]; then echo "error: --package-mode requires dual|core|all-in-one" >&2; exit 2; fi
            PACKAGE_MODE="$2"
            shift 2
            ;;
        --out-dir)
            if [[ $# -lt 2 ]]; then echo "error: --out-dir requires a path" >&2; exit 2; fi
            OUT_DIR="$2"
            shift 2
            ;;
        --electron-archive)
            if [[ $# -lt 2 ]]; then echo "error: --electron-archive requires a ZIP path" >&2; exit 2; fi
            ELECTRON_ARCHIVE="$2"
            shift 2
            ;;
        --full)
            DRY_RUN=0
            shift
            ;;
        -h|--help)
            cat <<'EOF'
Usage: assemble-veda.sh [--dry-run | --full] [--package-mode <dual|core|all-in-one>] [--headless] [--no-download] [--also-zstd] [--electron-archive <zip>] [--out-dir <dir>]
EOF
            exit 0
            ;;
        *)
            echo "error: unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

case "${PACKAGE_MODE}" in
    dual|core|all-in-one) ;;
    *)
        echo "error: unsupported --package-mode '${PACKAGE_MODE}' (expected dual | core | all-in-one)" >&2
        exit 2
        ;;
esac

ARCH="$(uname -m)"
SUFFIX=""
if [[ "${HEADLESS}" -eq 1 ]]; then
    SUFFIX="-headless"
fi
BUNDLE_NAME="veda-${VEDA_VERSION}${SUFFIX}-linux-${ARCH}"
TOOLS_BUNDLE_NAME="veda-${VEDA_VERSION}${SUFFIX}-tools-linux-${ARCH}"
SUM_FILE="SHA256SUMS${SUFFIX}"
STAGE_DIR="${OUT_DIR}/${BUNDLE_NAME}"
VP_DIR="${REPO_ROOT}/components/VPlatform"
VC_DIR="${REPO_ROOT}/components/CI-VeriCore"
PACKS_ROOT="${VEDA_PACKS_DIR:-${REPO_ROOT}/tools/packs}"
WORK_TMP="${REPO_ROOT}/build/tmp"

write_veda_launcher() {
    local dst="$1"
    cat > "${dst}" <<EOF
#!/usr/bin/env bash
set -euo pipefail
VEDA_BUNDLE_ROOT="\$(cd -- "\$(dirname -- "\${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "\${VPLATFORM_VERICORE_BIN:-}" && -x "\${VEDA_BUNDLE_ROOT}/plugins/vp-plugin-vericore/bin/vericore-cli" ]]; then
    export VPLATFORM_VERICORE_BIN="\${VEDA_BUNDLE_ROOT}/plugins/vp-plugin-vericore/bin/vericore-cli"
fi

PACK_BIN="\${VEDA_BUNDLE_ROOT}/tools/packs/permissive/bin"
GHDL_BIN_DIR="\${VEDA_BUNDLE_ROOT}/tools/packs/ghdl/bin"
SURFER_BIN_DIR="\${VEDA_BUNDLE_ROOT}/tools/packs/surfer/bin"

if [[ -d "\${PACK_BIN}" ]]; then
    export VERICORE_FORMATTER_DIR="\${VERICORE_FORMATTER_DIR:-\${PACK_BIN}}"
    export VERICORE_YOSYS_DIR="\${VERICORE_YOSYS_DIR:-\${PACK_BIN}}"
    export VERICORE_FORMAL_SOLVER_DIR="\${VERICORE_FORMAL_SOLVER_DIR:-\${PACK_BIN}}"
    case ":\${PATH:-}:" in
        *":\${PACK_BIN}:"*) ;;
        *) export PATH="\${PATH:+\${PATH}:}\${PACK_BIN}" ;;
    esac
fi
if [[ -f "\${VEDA_BUNDLE_ROOT}/tools/packs/permissive/share/yosys/plugins/slang.so" || -f "\${VEDA_BUNDLE_ROOT}/tools/packs/oss-cad/share/yosys/plugins/slang.so" ]]; then
    export VERICORE_YOSYS_SLANG="\${VERICORE_YOSYS_SLANG:-1}"
fi
if [[ -x "\${GHDL_BIN_DIR}/ghdl" ]]; then
    export VERICORE_GHDL="\${VERICORE_GHDL:-\${GHDL_BIN_DIR}/ghdl}"
    case ":\${PATH:-}:" in
        *":\${GHDL_BIN_DIR}:"*) ;;
        *) export PATH="\${PATH:+\${PATH}:}\${GHDL_BIN_DIR}" ;;
    esac
fi
if [[ -x "\${SURFER_BIN_DIR}/surfer" ]]; then
    export VEDA_SURFER_BIN="\${VEDA_SURFER_BIN:-\${SURFER_BIN_DIR}/surfer}"
    case ":\${PATH:-}:" in
        *":\${SURFER_BIN_DIR}:"*) ;;
        *) export PATH="\${PATH:+\${PATH}:}\${SURFER_BIN_DIR}" ;;
    esac
fi
if [[ -x "\${VEDA_BUNDLE_ROOT}/tools/wrappers/veda-fsdb-bridge" ]]; then
    export VEDA_FSDB_BRIDGE_BIN="\${VEDA_FSDB_BRIDGE_BIN:-\${VEDA_BUNDLE_ROOT}/tools/wrappers/veda-fsdb-bridge}"
fi

run_vericore_private() {
    local loader="\${VEDA_BUNDLE_ROOT}/runtime/ld-linux-x86-64.so.2"
    local libdir="\${VEDA_BUNDLE_ROOT}/runtime/lib"
    local vc_bin="\${VEDA_BUNDLE_ROOT}/plugins/vp-plugin-vericore/bin/vericore-cli"
    if [[ -z "\${GLIBC_TUNABLES:-}" ]]; then
        export GLIBC_TUNABLES="glibc.pthread.rseq=0"
    elif [[ ":\${GLIBC_TUNABLES}:" != *":glibc.pthread.rseq="* ]]; then
        export GLIBC_TUNABLES="\${GLIBC_TUNABLES}:glibc.pthread.rseq=0"
    fi
    exec env -u LD_LIBRARY_PATH -u LD_PRELOAD "\${loader}" --library-path "\${libdir}" "\${vc_bin}" "\$@"
}

probe_tool() {
    local label="\$1"
    local bin="\$2"
    shift 2
    if [[ ! -x "\${bin}" ]]; then
        printf "  [ABSENT] %-22s (not installed — run: tar -xzf ${TOOLS_BUNDLE_NAME}.tar.gz)\\n" "\${label}"
        return 1
    fi
    local ver
    if ver="\$("\${bin}" "\$@" 2>&1)"; then
        ver="\${ver%%\$'\n'*}"
        printf "  [READY ] %-22s %s\\n" "\${label}" "\${ver:0:88}"
        return 0
    else
        printf "  [ERROR ] %-22s failed to execute (%s)\\n" "\${label}" "\${bin}"
        return 2
    fi
}

case "\${1:-}" in
    --version|-V)
        echo "VEDA ${VEDA_VERSION} (VPlatform ${VPLATFORM_VERSION}@${VPLATFORM_COMMIT_SHA:0:7} + CI-VeriCore ${VERICORE_VERSION}@${VERICORE_COMMIT_SHA:0:7})"
        exit 0
        ;;
    vericore)
        shift
        run_vericore_private "\$@"
        ;;
    --doctor-tools)
        shift
        require_tools=0
        [[ "\${1:-}" == "--require-tools" ]] && require_tools=1
        echo "VEDA Portable Bundle Tool Status (\${VEDA_BUNDLE_ROOT})"
        core_rc=0
        missing_rc=0
        vc_json=""
        if vc_json="\$(( run_vericore_private rule-list --format json ) 2>/dev/null)" && \
           rule_count="\$(printf '%s\\n' "\${vc_json}" | grep -c '"id":' || true)" && \
           [[ "\${rule_count}" -gt 0 ]]; then
            printf "  [READY ] %-22s %s rules registered (private glibc loader)\\n" "vericore-cli" "\${rule_count}"
        else
            printf "  [ERROR ] %-22s failed to execute via private glibc loader\\n" "vericore-cli"
            core_rc=2
        fi
        probe_tool "veda-fsdb-bridge" "\${VEDA_BUNDLE_ROOT}/tools/wrappers/veda-fsdb-bridge" --version || core_rc=2

        check_opt_tool() {
            local st=0
            probe_tool "\$@" || st=\$?
            if [[ "\${st}" -eq 1 ]]; then
                missing_rc=1
            elif [[ "\${st}" -ne 0 ]]; then
                core_rc=2
            fi
        }

        check_opt_tool "verible-verilog-format" "\${PACK_BIN}/verible-verilog-format" --version
        check_opt_tool "slang" "\${PACK_BIN}/slang" --version
        check_opt_tool "yosys" "\${PACK_BIN}/yosys" -V
        if [[ ! -x "\${PACK_BIN}/yosys" ]] || { [[ ! -f "\${VEDA_BUNDLE_ROOT}/tools/packs/permissive/share/yosys/plugins/slang.so" ]] && [[ ! -f "\${VEDA_BUNDLE_ROOT}/tools/packs/oss-cad/share/yosys/plugins/slang.so" ]]; }; then
            printf "  [ABSENT] %-22s (not installed — run: tar -xzf ${TOOLS_BUNDLE_NAME}.tar.gz)\\n" "yosys-slang"
            missing_rc=1
        elif yosys_help="\$("\${PACK_BIN}/yosys" -m slang -p "help read_slang" 2>/dev/null)" && [[ "\${yosys_help}" == *"read_slang"* ]]; then
            printf "  [READY ] %-22s read_slang plugin verified\\n" "yosys-slang"
        else
            printf "  [ERROR ] %-22s slang.so present but failed to load in yosys\\n" "yosys-slang"
            core_rc=2
        fi
        check_opt_tool "yosys-smtbmc" "\${PACK_BIN}/yosys-smtbmc" --help
        check_opt_tool "sby" "\${PACK_BIN}/sby" --help
        check_opt_tool "rIC3" "\${PACK_BIN}/rIC3" --version
        check_opt_tool "btormc" "\${PACK_BIN}/btormc" --help
        check_opt_tool "bitwuzla" "\${PACK_BIN}/bitwuzla" --version
        check_opt_tool "z3" "\${PACK_BIN}/z3" --version
        check_opt_tool "ghdl" "\${GHDL_BIN_DIR}/ghdl" --version
        check_opt_tool "surfer" "\${SURFER_BIN_DIR}/surfer" --version
        if [[ "\${core_rc}" -ne 0 ]]; then
            exit "\${core_rc}"
        fi
        if [[ "\${require_tools}" -eq 1 && "\${missing_rc}" -ne 0 ]]; then
            exit "\${missing_rc}"
        fi
        exit 0
        ;;
esac

exec "\${VEDA_BUNDLE_ROOT}/vplatform" "\$@"
EOF
    chmod 0755 "${dst}"
}

if [[ -n "${EMIT_LAUNCHER_ONLY}" ]]; then
    mkdir -p "$(dirname -- "${EMIT_LAUNCHER_ONLY}")"
    write_veda_launcher "${EMIT_LAUNCHER_ONLY}"
    exit 0
fi

if [[ -z "${ELECTRON_ARCHIVE}" && -f "${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip" ]]; then
    ELECTRON_ARCHIVE="${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"
fi

echo "==> VEDA Turnkey Suite Assembly (${BUNDLE_NAME}, package_mode=${PACKAGE_MODE})"
echo "    VPlatform   : ${VP_DIR} (v${VPLATFORM_VERSION} @ ${VPLATFORM_COMMIT_SHA:0:12})"
echo "    CI-VeriCore : ${VC_DIR} (v${VERICORE_VERSION} @ ${VERICORE_COMMIT_SHA:0:12})"
echo "    Mode        : $( [[ ${HEADLESS} -eq 1 ]] && echo headless || echo desktop )"
echo "    Output dir  : ${OUT_DIR}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] Step 1: Ensure enhancement tool pack is staged in ${PACKS_ROOT} (when mode=dual|all-in-one)"
    echo "[dry-run] Step 2: Build CI-VeriCore release archive via components/CI-VeriCore/scripts/package-release.sh"
    echo "[dry-run] Step 3: Install VPlatform pnpm deps (if needed) & build portable runtime via components/VPlatform/packaging/runtime/build.sh"
    echo "[dry-run] Step 4: Stage Core Bundle (${BUNDLE_NAME}.tar.gz) with vericore-cli, veda-fsdb-bridge, brand icons & ./veda launcher"
    if [[ "${PACKAGE_MODE}" == "dual" ]]; then
        echo "[dry-run] Step 5: Stage Enhancement Tools Overlay Pack (${TOOLS_BUNDLE_NAME}.tar.gz) with Verible, slang, Yosys/slang.so/sby, rIC3, btormc, bitwuzla, z3, GHDL & Surfer"
    elif [[ "${PACKAGE_MODE}" == "all-in-one" ]]; then
        echo "[dry-run] Step 5: Merge Enhancement Tools Pack directly into ${BUNDLE_NAME}.tar.gz"
    else
        echo "[dry-run] Step 5: Core-only mode (skipping Enhancement Tools Pack)"
    fi
    echo "[dry-run] Step 6: Verify bundle layout, pack reproducible .tar.gz archive(s), and emit ${OUT_DIR}/${SUM_FILE}"
    echo "assemble dry-run OK"
    exit 0
fi

mkdir -p "${WORK_TMP}" "${OUT_DIR}"
export TMPDIR="${WORK_TMP}"

REQUIRED_ENHANCEMENT_PATHS=(
    "permissive/bin/verible-verilog-format"
    "permissive/bin/slang"
    "permissive/bin/yosys"
    "permissive/bin/yosys-smtbmc"
    "permissive/share/yosys/plugins/slang.so"
    "permissive/bin/sby"
    "permissive/bin/rIC3"
    "permissive/bin/btormc"
    "permissive/bin/bitwuzla"
    "permissive/bin/z3"
    "ghdl/bin/ghdl"
    "surfer/bin/surfer"
)

check_enhancement_tools_staged() {
    local rel missing=0
    for rel in "${REQUIRED_ENHANCEMENT_PATHS[@]}"; do
        if [[ ! -e "${PACKS_ROOT}/${rel}" ]]; then
            missing=$((missing + 1))
        fi
    done
    return "${missing}"
}

if [[ "${PACKAGE_MODE}" == "dual" || "${PACKAGE_MODE}" == "all-in-one" ]]; then
    if ! check_enhancement_tools_staged; then
        if [[ "${NO_DOWNLOAD}" -eq 1 ]]; then
            echo "error: required enhancement tools missing under ${PACKS_ROOT} and --no-download was specified" >&2
            for rel in "${REQUIRED_ENHANCEMENT_PATHS[@]}"; do
                [[ -e "${PACKS_ROOT}/${rel}" ]] || echo "  missing: ${PACKS_ROOT}/${rel}" >&2
            done
            exit 1
        fi
        echo "==> [0/6] Fetching & staging all open-source enhancement tools..."
        bash "${REPO_ROOT}/scripts/fetch-tools.sh" --download
    fi
    if ! check_enhancement_tools_staged; then
        echo "error: fail-closed check failed — enhancement tools missing under ${PACKS_ROOT}:" >&2
        for rel in "${REQUIRED_ENHANCEMENT_PATHS[@]}"; do
            [[ -e "${PACKS_ROOT}/${rel}" ]] || echo "  missing: ${PACKS_ROOT}/${rel}" >&2
        done
        exit 1
    fi
    if [[ -z "${ELECTRON_ARCHIVE}" && -f "${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip" ]]; then
        ELECTRON_ARCHIVE="${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"
    fi
fi

VC_OUT="${REPO_ROOT}/build/ci-vericore-dist"
mkdir -p "${VC_OUT}"
if [[ -f "${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz" ]]; then
    export VERICORE_SLANG_TARBALL="${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"
fi
echo "==> [1/6] Building CI-VeriCore v${VERICORE_VERSION}..."
bash "${VC_DIR}/scripts/package-release.sh" --version "v${VERICORE_VERSION}" --out-dir "${VC_OUT}"

echo "==> [2/6] Building VPlatform v${VPLATFORM_VERSION} portable runtime..."
if [[ ! -d "${VP_DIR}/node_modules/.pnpm" ]]; then
    echo "==> Installing VPlatform workspace dependencies (pnpm install --frozen-lockfile)..."
    pnpm --dir "${VP_DIR}" install --frozen-lockfile
fi
VP_BUILD_ARGS=()
if [[ "${HEADLESS}" -eq 1 ]]; then
    VP_BUILD_ARGS+=(--headless)
elif [[ -n "${ELECTRON_ARCHIVE}" ]]; then
    VP_BUILD_ARGS+=(--electron-archive "${ELECTRON_ARCHIVE}")
fi
bash "${VP_DIR}/packaging/runtime/build.sh" "${VP_BUILD_ARGS[@]}"

echo "==> [3/6] Staging Core Bundle (${BUNDLE_NAME})..."
if [[ "${HEADLESS}" -eq 1 ]]; then
    VP_ARCHIVE="${VP_DIR}/packaging/runtime/out/vplatform-${VPLATFORM_VERSION}-headless-linux-${ARCH}.tar.zst"
else
    VP_ARCHIVE="${VP_DIR}/packaging/runtime/out/vplatform-${VPLATFORM_VERSION}-linux-${ARCH}.tar.zst"
fi
TMP_RUN="$(mktemp -d "${WORK_TMP}/veda_assemble_XXXXXX")"
trap 'rm -rf "${TMP_RUN}"' EXIT
CORE_ROOT="${TMP_RUN}/core"
CORE_BUNDLE="${CORE_ROOT}/${BUNDLE_NAME}"
mkdir -p "${CORE_ROOT}"
zstd -dc "${VP_ARCHIVE}" | tar -xf - -C "${CORE_ROOT}"
mv "${CORE_ROOT}/vplatform-${VPLATFORM_VERSION}-linux-${ARCH}" "${CORE_BUNDLE}"

echo "==> [4/6] Mounting CI-VeriCore, veda-fsdb-bridge, brand icons & ./veda launcher..."
VC_TARBALL="${VC_OUT}/ci-vericore-v${VERICORE_VERSION}-linux-${ARCH}.tar.gz"
mkdir -p "${TMP_RUN}/vc"
tar -xzf "${VC_TARBALL}" -C "${TMP_RUN}/vc"
VC_UNPACKED="${TMP_RUN}/vc/ci-vericore-v${VERICORE_VERSION}-linux-${ARCH}"
mkdir -p "${CORE_BUNDLE}/plugins/vp-plugin-vericore/bin" "${CORE_BUNDLE}/licenses/ci-vericore"
install -m 0755 "${VC_UNPACKED}/bin/vericore-cli" "${CORE_BUNDLE}/plugins/vp-plugin-vericore/bin/vericore-cli"
install -m 0755 "${VC_UNPACKED}/bin/vericore-daemon" "${CORE_BUNDLE}/plugins/vp-plugin-vericore/bin/vericore-daemon"
cp "${VC_UNPACKED}/LICENSE" "${CORE_BUNDLE}/licenses/ci-vericore/LICENSE"
cp "${VC_UNPACKED}/MANIFEST.txt" "${CORE_BUNDLE}/licenses/ci-vericore/MANIFEST.txt"

mkdir -p "${CORE_BUNDLE}/tools/wrappers" "${CORE_BUNDLE}/tools/packs"
install -m 0755 "${REPO_ROOT}/tools/wrappers/veda-fsdb-bridge" "${CORE_BUNDLE}/tools/wrappers/veda-fsdb-bridge"
touch "${CORE_BUNDLE}/tools/packs/.keep"

mkdir -p "${CORE_BUNDLE}/assets/logo"
cp -a "${REPO_ROOT}/assets/logo/." "${CORE_BUNDLE}/assets/logo/"
cp "${REPO_ROOT}/LICENSE" "${CORE_BUNDLE}/LICENSE-VEDA"
cp "${REPO_ROOT}/THIRD_PARTY_NOTICES.md" "${CORE_BUNDLE}/THIRD_PARTY_NOTICES-VEDA.md"

SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(git -C "${REPO_ROOT}" log -1 --format=%ct 2>/dev/null || date +%s)}"

cat > "${CORE_BUNDLE}/veda-manifest.txt" <<EOF
# VEDA Portable Distribution Manifest
veda_version=${VEDA_VERSION}
vplatform_version=${VPLATFORM_VERSION}
vplatform_commit=${VPLATFORM_COMMIT_SHA}
vericore_version=${VERICORE_VERSION}
vericore_commit=${VERICORE_COMMIT_SHA}
arch=linux-${ARCH}
mode=$( [[ ${HEADLESS} -eq 1 ]] && echo headless || echo desktop )
source_date_epoch=${SOURCE_DATE_EPOCH}
EOF

write_veda_launcher "${CORE_BUNDLE}/veda"

pack_reproducible_tar_gz() {
    local parent_dir="$1"
    local top_name="$2"
    local out_file="$3"
    if command -v pigz >/dev/null 2>&1; then
        LC_ALL=C tar \
            --sort=name \
            --mtime="@${SOURCE_DATE_EPOCH}" \
            --owner=0 \
            --group=0 \
            --numeric-owner \
            -cf - \
            -C "${parent_dir}" "${top_name}" \
            | pigz -n -9 > "${out_file}"
    else
        LC_ALL=C tar \
            --sort=name \
            --mtime="@${SOURCE_DATE_EPOCH}" \
            --owner=0 \
            --group=0 \
            --numeric-owner \
            -cf - \
            -C "${parent_dir}" "${top_name}" \
            | gzip -n -9 > "${out_file}"
    fi
}

pack_reproducible_zst() {
    local parent_dir="$1"
    local top_name="$2"
    local out_file="$3"
    LC_ALL=C tar \
        --sort=name \
        --mtime="@${SOURCE_DATE_EPOCH}" \
        --owner=0 \
        --group=0 \
        --numeric-owner \
        -cf - \
        -C "${parent_dir}" "${top_name}" \
        | zstd -T0 -19 -f -q -o "${out_file}"
}

audit_no_commercial_bins() {
    local target_dir="$1"
    local hits
    hits="$(find "${target_dir}" -type f \( -name 'vcs' -o -name 'verdi' -o -name 'fsdb2vcd' -o -name 'spyglass' -o -name 'xrun' \) 2>/dev/null || true)"
    if [[ -n "${hits}" ]]; then
        echo "error: host-only commercial EDA binary detected inside staged bundle:" >&2
        echo "${hits}" >&2
        exit 1
    fi
}

stage_tools_overlay() {
    local dst_bundle="$1"
    mkdir -p "${dst_bundle}/tools/packs" "${dst_bundle}/licenses/tools-pack"
    for subdir in oss-cad permissive ghdl surfer; do
        if [[ -d "${PACKS_ROOT}/${subdir}" ]]; then
            cp -a "${PACKS_ROOT}/${subdir}" "${dst_bundle}/tools/packs/${subdir}"
        fi
    done
    if [[ -d "${PACKS_ROOT}/licenses" ]]; then
        cp -a "${PACKS_ROOT}/licenses/." "${dst_bundle}/licenses/tools-pack/"
    fi
    cat > "${dst_bundle}/veda-tools-manifest.txt" <<EOF
# VEDA Enhancement Tools Overlay Pack Manifest
veda_version=${VEDA_VERSION}
target_core_dir=${BUNDLE_NAME}
arch=linux-${ARCH}
source_date_epoch=${SOURCE_DATE_EPOCH}
included_tools=verible-verilog-format,slang,yosys,yosys-abc,yosys-smtbmc,yosys-slang(slang.so),sby,rIC3,btormc,bitwuzla,z3,ghdl,surfer
EOF
}

echo "==> [5/6] Auditing and packing reproducible .tar.gz archive(s) (mode=${PACKAGE_MODE})..."
SUM_FILES=()
if [[ "${ALSO_ZSTD}" -eq 0 ]]; then
    rm -f "${OUT_DIR}/${BUNDLE_NAME}.tar.zst" "${OUT_DIR}/${TOOLS_BUNDLE_NAME}.tar.zst"
fi

if [[ "${PACKAGE_MODE}" == "core" ]]; then
    audit_no_commercial_bins "${CORE_BUNDLE}"
    pack_reproducible_tar_gz "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.gz"
    SUM_FILES+=("${BUNDLE_NAME}.tar.gz")
    if [[ "${ALSO_ZSTD}" -eq 1 ]]; then
        pack_reproducible_zst "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.zst"
        SUM_FILES+=("${BUNDLE_NAME}.tar.zst")
    fi
    rm -rf "${STAGE_DIR}"
    mv "${CORE_BUNDLE}" "${STAGE_DIR}"
elif [[ "${PACKAGE_MODE}" == "all-in-one" ]]; then
    stage_tools_overlay "${CORE_BUNDLE}"
    audit_no_commercial_bins "${CORE_BUNDLE}"
    pack_reproducible_tar_gz "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.gz"
    SUM_FILES+=("${BUNDLE_NAME}.tar.gz")
    if [[ "${ALSO_ZSTD}" -eq 1 ]]; then
        pack_reproducible_zst "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.zst"
        SUM_FILES+=("${BUNDLE_NAME}.tar.zst")
    fi
    rm -rf "${STAGE_DIR}"
    mv "${CORE_BUNDLE}" "${STAGE_DIR}"
else
    # Dual-Package mode:
    #   1. Lightweight Core Portable Pack (zero GPL / zero tools/packs bloat)
    audit_no_commercial_bins "${CORE_BUNDLE}"
    if [[ -n "$(find "${CORE_BUNDLE}" -type f -name 'ghdl' 2>/dev/null || true)" ]]; then
        echo "error: ghdl must live in the Enhancement Tools Overlay Pack, not inside the lightweight Core archive" >&2
        exit 1
    fi
    echo "    Packing Core Portable Bundle: ${OUT_DIR}/${BUNDLE_NAME}.tar.gz"
    pack_reproducible_tar_gz "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.gz"
    SUM_FILES+=("${BUNDLE_NAME}.tar.gz")
    if [[ "${ALSO_ZSTD}" -eq 1 ]]; then
        pack_reproducible_zst "${CORE_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${BUNDLE_NAME}.tar.zst"
        SUM_FILES+=("${BUNDLE_NAME}.tar.zst")
    fi

    #   2. Standalone Enhancement Tools Overlay Pack (extracts directly into veda-<ver>-linux-<arch>/)
    TOOLS_ROOT="${TMP_RUN}/tools-overlay"
    TOOLS_BUNDLE="${TOOLS_ROOT}/${BUNDLE_NAME}"
    mkdir -p "${TOOLS_BUNDLE}"
    stage_tools_overlay "${TOOLS_BUNDLE}"
    audit_no_commercial_bins "${TOOLS_BUNDLE}"
    for rel in "${REQUIRED_ENHANCEMENT_PATHS[@]}"; do
        if [[ ! -e "${TOOLS_BUNDLE}/tools/packs/${rel}" ]]; then
            echo "error: required enhancement tool missing from overlay pack: tools/packs/${rel}" >&2
            exit 1
        fi
    done
    echo "    Packing Enhancement Tools Overlay Pack: ${OUT_DIR}/${TOOLS_BUNDLE_NAME}.tar.gz"
    pack_reproducible_tar_gz "${TOOLS_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${TOOLS_BUNDLE_NAME}.tar.gz"
    SUM_FILES+=("${TOOLS_BUNDLE_NAME}.tar.gz")
    if [[ "${ALSO_ZSTD}" -eq 1 ]]; then
        pack_reproducible_zst "${TOOLS_ROOT}" "${BUNDLE_NAME}" "${OUT_DIR}/${TOOLS_BUNDLE_NAME}.tar.zst"
        SUM_FILES+=("${TOOLS_BUNDLE_NAME}.tar.zst")
    fi

    # Leave merged ready-to-run directory at dist/veda-<ver>-linux-<arch>/ for local `./bin/veda launch`.
    rm -rf "${STAGE_DIR}"
    mv "${CORE_BUNDLE}" "${STAGE_DIR}"
    cp -a "${TOOLS_BUNDLE}/." "${STAGE_DIR}/"
fi

echo "==> [6/6] Generating and verifying ${OUT_DIR}/${SUM_FILE}..."
(
    cd "${OUT_DIR}"
    LC_ALL=C sha256sum "${SUM_FILES[@]}" > "${SUM_FILE}"
    sha256sum -c "${SUM_FILE}"
    ls -lh "${SUM_FILES[@]}" "${SUM_FILE}"
)
echo "==> Assembled VEDA portable distribution in ${OUT_DIR}"
