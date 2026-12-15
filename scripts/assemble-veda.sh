#!/usr/bin/env bash
set -euo pipefail

# Turnkey VEDA Distribution Assembler.
#
# Combines:
#   1. VPlatform portable high-version Linux runtime (MIT)
#   2. CI-VeriCore standalone binary staged into plugins/vp-plugin-vericore/bin/ (LGPL-2.1 process)
#   3. Optional Tier A permissive enhancement tool packs (verible, slang-format, yosys, sby, rIC3, btormc, bitwuzla, z3, vericore-vhdl-worker)
#   4. Clean-room MIT veda-fsdb-bridge sidecar wrapper (HostCleanEnv)
#   5. Top-level `./veda` launcher preserving VP_ORIG_* HostCleanEnv isolation + THIRD_PARTY_NOTICES.md + SHA256SUMS
#
# Fail-closed guard: refuses to package any Tier C GPL (`ghdl`) or Tier D commercial binary into dist/.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

DRY_RUN=0
HEADLESS=0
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
Usage: assemble-veda.sh [--dry-run | --full] [--headless] [--electron-archive <zip>] [--out-dir <dir>]
EOF
            exit 0
            ;;
        *)
            echo "error: unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

ARCH="$(uname -m)"
SUFFIX=""
if [[ "${HEADLESS}" -eq 1 ]]; then
    SUFFIX="-headless"
fi
BUNDLE_NAME="veda-${VEDA_VERSION}${SUFFIX}-linux-${ARCH}"
STAGE_DIR="${OUT_DIR}/${BUNDLE_NAME}"
VP_DIR="${REPO_ROOT}/components/VPlatform"
VC_DIR="${REPO_ROOT}/components/CI-VeriCore"
PACKS_ROOT="${VEDA_PACKS_DIR:-${REPO_ROOT}/tools/packs}"

if [[ -z "${ELECTRON_ARCHIVE}" && -f "${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip" ]]; then
    ELECTRON_ARCHIVE="${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"
fi

echo "==> VEDA Turnkey Assembly Plan (${BUNDLE_NAME})"
echo "    VPlatform   : ${VP_DIR} (v${VPLATFORM_VERSION} @ ${VPLATFORM_COMMIT_SHA:0:12}, MIT)"
echo "    CI-VeriCore : ${VC_DIR} (v${VERICORE_VERSION} @ ${VERICORE_COMMIT_SHA:0:12}, LGPL-2.1-only OS process)"
echo "    Mode        : $( [[ ${HEADLESS} -eq 1 ]] && echo headless || echo desktop )"
echo "    Output dir  : ${STAGE_DIR}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] Step 1: Build CI-VeriCore release archive via components/CI-VeriCore/scripts/package-release.sh"
    echo "[dry-run] Step 2: Build VPlatform runtime via components/VPlatform/packaging/runtime/build.sh"
    echo "[dry-run] Step 3: Stage vericore-cli + vericore-daemon -> ${STAGE_DIR}/plugins/vp-plugin-vericore/bin/"
    echo "[dry-run] Step 4: Stage Tier A permissive tools/packs/permissive -> ${STAGE_DIR}/tools/packs/permissive/"
    echo "[dry-run] Step 5: Stage clean-room tools/wrappers/veda-fsdb-bridge -> ${STAGE_DIR}/tools/wrappers/"
    echo "[dry-run] Step 6: Assert 0 GPL (ghdl) or commercial binaries in ${STAGE_DIR}"
    echo "[dry-run] Step 7: Emit top-level ./veda launcher, THIRD_PARTY_NOTICES.md, and SHA256SUMS"
    echo "assemble dry-run OK"
    exit 0
fi

# 1. Build CI-VeriCore (isolated LGPL-2.1 executable)
VC_OUT="${REPO_ROOT}/build/ci-vericore-dist"
mkdir -p "${VC_OUT}"
if [[ -f "${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz" ]]; then
    export VERICORE_SLANG_TARBALL="${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"
fi
echo "==> [1/6] Building CI-VeriCore v${VERICORE_VERSION}..."
bash "${VC_DIR}/scripts/package-release.sh" --version "v${VERICORE_VERSION}" --out-dir "${VC_OUT}"

# 2. Build VPlatform portable high-version runtime
echo "==> [2/6] Building VPlatform v${VPLATFORM_VERSION} runtime..."
VP_BUILD_ARGS=()
if [[ "${HEADLESS}" -eq 1 ]]; then
    VP_BUILD_ARGS+=(--headless)
elif [[ -n "${ELECTRON_ARCHIVE}" ]]; then
    VP_BUILD_ARGS+=(--electron-archive "${ELECTRON_ARCHIVE}")
fi
bash "${VP_DIR}/packaging/runtime/build.sh" "${VP_BUILD_ARGS[@]}"

# 3. Unpack VPlatform base bundle into STAGE_DIR
echo "==> [3/6] Staging integrated VEDA bundle at ${STAGE_DIR}..."
rm -rf "${STAGE_DIR}"
mkdir -p "${OUT_DIR}"
if [[ "${HEADLESS}" -eq 1 ]]; then
    VP_ARCHIVE="${VP_DIR}/packaging/runtime/out/vplatform-${VPLATFORM_VERSION}-headless-linux-${ARCH}.tar.zst"
else
    VP_ARCHIVE="${VP_DIR}/packaging/runtime/out/vplatform-${VPLATFORM_VERSION}-linux-${ARCH}.tar.zst"
fi
TMP_UNPACK="$(mktemp -d "${TMPDIR:-/tmp}/veda_assemble_XXXXXX")"
trap 'rm -rf "${TMP_UNPACK}"' EXIT
zstd -dc "${VP_ARCHIVE}" | tar -xf - -C "${TMP_UNPACK}"
mv "${TMP_UNPACK}/vplatform-${VPLATFORM_VERSION}-linux-${ARCH}" "${STAGE_DIR}"

# 4. Stage CI-VeriCore binary into vp-plugin-vericore/bin/ (LGPL-2.1 separate OS executable)
echo "==> [4/6] Mounting CI-VeriCore binary + permissive tool packs + clean-room FSDB bridge..."
VC_TARBALL="${VC_OUT}/ci-vericore-v${VERICORE_VERSION}-linux-${ARCH}.tar.gz"
tar -xzf "${VC_TARBALL}" -C "${TMP_UNPACK}"
VC_UNPACKED="${TMP_UNPACK}/ci-vericore-v${VERICORE_VERSION}-linux-${ARCH}"
mkdir -p "${STAGE_DIR}/plugins/vp-plugin-vericore/bin" "${STAGE_DIR}/licenses/ci-vericore"
install -m 0755 "${VC_UNPACKED}/bin/vericore-cli" "${STAGE_DIR}/plugins/vp-plugin-vericore/bin/vericore-cli"
install -m 0755 "${VC_UNPACKED}/bin/vericore-daemon" "${STAGE_DIR}/plugins/vp-plugin-vericore/bin/vericore-daemon"
cp "${VC_UNPACKED}/LICENSE" "${STAGE_DIR}/licenses/ci-vericore/LICENSE-LGPL-2.1"
cp "${VC_UNPACKED}/MANIFEST.txt" "${STAGE_DIR}/licenses/ci-vericore/MANIFEST.txt"

# Stage optional Tier A permissive tool pack binaries when present
if [[ -d "${PACKS_ROOT}/permissive" ]]; then
    mkdir -p "${STAGE_DIR}/tools/packs/permissive"
    cp -a "${PACKS_ROOT}/permissive/." "${STAGE_DIR}/tools/packs/permissive/"
fi

# Stage clean-room MIT FSDB sidecar bridge wrapper
mkdir -p "${STAGE_DIR}/tools/wrappers"
install -m 0755 "${REPO_ROOT}/tools/wrappers/veda-fsdb-bridge" "${STAGE_DIR}/tools/wrappers/veda-fsdb-bridge"

# Stage VEDA brand icons and notices
mkdir -p "${STAGE_DIR}/assets/logo"
cp -a "${REPO_ROOT}/assets/logo/." "${STAGE_DIR}/assets/logo/"
cp "${REPO_ROOT}/LICENSE" "${STAGE_DIR}/LICENSE-VEDA-MIT"
cp "${REPO_ROOT}/THIRD_PARTY_NOTICES.md" "${STAGE_DIR}/THIRD_PARTY_NOTICES-VEDA.md"

# 5. Fail-closed compliance guard: assert ZERO GPL (ghdl) or commercial binaries entered STAGE_DIR
echo "==> [5/6] Auditing staged bundle for zero GPL/commercial contamination..."
FORBIDDEN_HITS="$(find "${STAGE_DIR}" -type f \( -name 'ghdl' -o -name 'vcs' -o -name 'verdi' -o -name 'fsdb2vcd' -o -name 'spyglass' -o -name 'xrun' \) 2>/dev/null || true)"
if [[ -n "${FORBIDDEN_HITS}" ]]; then
    echo "error: forbidden GPL or commercial binary detected in redistributable stage:" >&2
    echo "${FORBIDDEN_HITS}" >&2
    exit 1
fi

# Emit top-level `./veda` launcher wrapping `./vplatform` with mounted tool-pack env vars
cat > "${STAGE_DIR}/veda" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
VEDA_BUNDLE_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Wire bundled CI-VeriCore (user override via VPLATFORM_VERICORE_BIN always takes precedence)
if [[ -z "${VPLATFORM_VERICORE_BIN:-}" && -x "${VEDA_BUNDLE_ROOT}/plugins/vp-plugin-vericore/bin/vericore-cli" ]]; then
    export VPLATFORM_VERICORE_BIN="${VEDA_BUNDLE_ROOT}/plugins/vp-plugin-vericore/bin/vericore-cli"
fi

# Wire optional Tier A permissive enhancement packs (respecting any user env overrides)
PERM_BIN="${VEDA_BUNDLE_ROOT}/tools/packs/permissive/bin"
if [[ -d "${PERM_BIN}" ]]; then
    export VERICORE_FORMATTER_DIR="${VERICORE_FORMATTER_DIR:-${PERM_BIN}}"
    export VERICORE_YOSYS_DIR="${VERICORE_YOSYS_DIR:-${PERM_BIN}}"
    export VERICORE_FORMAL_SOLVER_DIR="${VERICORE_FORMAL_SOLVER_DIR:-${PERM_BIN}}"
fi
if [[ -f "${VEDA_BUNDLE_ROOT}/tools/packs/permissive/share/yosys/plugins/slang.so" ]]; then
    export VERICORE_YOSYS_SLANG="${VERICORE_YOSYS_SLANG:-1}"
fi
if [[ -x "${VEDA_BUNDLE_ROOT}/tools/wrappers/veda-fsdb-bridge" ]]; then
    export VEDA_FSDB_BRIDGE_BIN="${VEDA_FSDB_BRIDGE_BIN:-${VEDA_BUNDLE_ROOT}/tools/wrappers/veda-fsdb-bridge}"
fi

exec "${VEDA_BUNDLE_ROOT}/vplatform" "$@"
EOF
chmod 0755 "${STAGE_DIR}/veda"

# 6. Pack reproducible .tar.zst and SHA256SUMS
echo "==> [6/6] Packing ${BUNDLE_NAME}.tar.zst and SHA256SUMS..."
SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(git -C "${REPO_ROOT}" log -1 --format=%ct 2>/dev/null || date +%s)}"
LC_ALL=C tar \
    --sort=name \
    --mtime="@${SOURCE_DATE_EPOCH}" \
    --owner=0 \
    --group=0 \
    --numeric-owner \
    -cf - \
    -C "${OUT_DIR}" "${BUNDLE_NAME}" \
    | zstd -T0 -19 -f -q -o "${OUT_DIR}/${BUNDLE_NAME}.tar.zst"

(
    cd "${OUT_DIR}"
    sha256sum "${BUNDLE_NAME}.tar.zst" > "SHA256SUMS-${BUNDLE_NAME}"
    sha256sum -c "SHA256SUMS-${BUNDLE_NAME}"
)
echo "==> Assembled VEDA turnkey distribution: ${OUT_DIR}/${BUNDLE_NAME}.tar.zst"
