#!/usr/bin/env bash
set -euo pipefail

# External enhancement tool downloader, offline stager & SHA-256 verifier for VEDA.
#
# Modes:
#   --download                        Download/build, verify & stage all open-source enhancement tools:
#                                     Electron v33.4.11, libslang v12.2 + slang CLI, Verible,
#                                     OSS CAD Suite subset (yosys, yosys-smtbmc, slang.so, sby,
#                                     btormc, bitwuzla, z3, ghdl), rIC3, and Surfer.
#   --scope <pack|engine|local-vhdl>  Stage matching prebuilt binaries from local directories / offline caches.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

SCOPE="pack"
FROM_DIR=""
OFFLINE_CACHE=""
DRY_RUN=0
DOWNLOAD_MODE=0
SKIP_SLANG_CLI=0
PACKS_ROOT="${VEDA_PACKS_DIR:-${REPO_ROOT}/tools/packs}"
LOCAL_TOOLS_DIR="${VEDA_LOCAL_TOOLS_DIR:-${HOME}/.veda/local-tools/bin}"
DOWNLOAD_CACHE="${VEDA_DOWNLOAD_CACHE:-${REPO_ROOT}/build/tool-downloads}"
WORK_TMP="${REPO_ROOT}/build/tmp"

usage() {
    cat <<'EOF'
Usage: fetch-tools.sh [options]

Options:
  --download                        Fetch/build, smoke-test & stage all open-source enhancement tools
  --scope <pack|engine|local-vhdl>  Tool group to stage in local/offline mode (default: pack)
  --from-dir <dir>                  Stage matching prebuilt binaries from a local directory
  --offline-cache <dir>             Verify & stage SHA-256-pinned offline archives (Electron / libslang)
  --dry-run                         Print staging plan without modifying disk
  -h, --help                        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --download)
            DOWNLOAD_MODE=1
            shift
            ;;
        --skip-slang-cli)
            SKIP_SLANG_CLI=1
            shift
            ;;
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

download_file() {
    local url="$1"
    local dst="$2"
    mkdir -p "$(dirname -- "${dst}")"
    if [[ -s "${dst}" ]]; then
        echo "cached: ${dst}"
        return 0
    fi
    local part="${dst}.part.$$"
    echo "downloading: ${url} -> ${dst}"
    curl --fail --location --retry 3 --connect-timeout 30 --max-time 1800 \
        -H "User-Agent: VEDA-Toolchain-Fetcher/${VEDA_VERSION}" \
        --output "${part}" "${url}"
    mv -f "${part}" "${dst}"
}

write_oss_cad_forwarder() {
    local dst="$1"
    local tool_name="$2"
    mkdir -p "$(dirname -- "${dst}")"
    cat > "${dst}" <<EOF
#!/usr/bin/env sh
set -eu
SCRIPT_DIR="\$(CDPATH= cd -- "\$(dirname -- "\$0")" && pwd)"
exec "\${SCRIPT_DIR}/../../oss-cad/bin/${tool_name}" "\$@"
EOF
    chmod 0755 "${dst}"
}

write_private_loader_wrapper() {
    local dst="$1"
    local real_name="$2"
    mkdir -p "$(dirname -- "${dst}")"
    cat > "${dst}" <<EOF
#!/usr/bin/env sh
set -eu
SCRIPT_DIR="\$(CDPATH= cd -- "\$(dirname -- "\$0")" && pwd)"
REAL_BIN="\${SCRIPT_DIR}/../libexec/${real_name}"
BUNDLE_ROOT="\$(CDPATH= cd -- "\${SCRIPT_DIR}/../../../.." 2>/dev/null && pwd || true)"
if [ -n "\${BUNDLE_ROOT}" ] && [ -x "\${BUNDLE_ROOT}/runtime/ld-linux-x86-64.so.2" ]; then
    LIB_PATH="\${BUNDLE_ROOT}/runtime/lib"
    if [ -d "\${SCRIPT_DIR}/../lib" ]; then
        LIB_PATH="\${SCRIPT_DIR}/../lib:\${LIB_PATH}"
    fi
    if [ -d "\${BUNDLE_ROOT}/shell/electron/syslib" ]; then
        LIB_PATH="\${LIB_PATH}:\${BUNDLE_ROOT}/shell/electron/syslib"
    fi
    export GLIBC_TUNABLES="\${GLIBC_TUNABLES:-glibc.pthread.rseq=0}"
    exec env -u LD_LIBRARY_PATH -u LD_PRELOAD \\
        "\${BUNDLE_ROOT}/runtime/ld-linux-x86-64.so.2" --library-path "\${LIB_PATH}" \\
        "\${REAL_BIN}" "\$@"
fi
if [ -d "\${SCRIPT_DIR}/../lib" ]; then
    export LD_LIBRARY_PATH="\${SCRIPT_DIR}/../lib\${LD_LIBRARY_PATH:+:\${LD_LIBRARY_PATH}}"
fi
exec "\${REAL_BIN}" "\$@"
EOF
    chmod 0755 "${dst}"
}

stage_extra_libs() {
    local elf_bin="$1"
    local lib_dir="$2"
    local line soname resolved
    mkdir -p "${lib_dir}"
    while IFS= read -r line; do
        if [[ "${line}" != *"=>"* ]]; then
            continue
        fi
        soname="$(echo "${line}" | awk '{print $1}')"
        resolved="$(echo "${line}" | awk '{print $3}')"
        if [[ -z "${resolved}" || "${resolved}" == "not" || ! -r "${resolved}" ]]; then
            continue
        fi
        case "${soname}" in
            linux-vdso*|ld-linux*|libc.so*|libm.so*|libdl.so*|libpthread.so*|librt.so*|libresolv.so*|libgcc_s.so*|libstdc++.so*|libz.so*)
                continue
                ;;
        esac
        if [[ ! -f "${lib_dir}/${soname}" ]]; then
            cp -L "${resolved}" "${lib_dir}/${soname}"
            chmod 0755 "${lib_dir}/${soname}"
        fi
    done < <(ldd "${elf_bin}" 2>/dev/null || true)
}

resolve_github_asset_url() {
    local repo="$1"
    local pattern="$2"
    python3 - "${repo}" "${pattern}" <<'PY'
import json, os, re, sys, urllib.request
repo, pat = sys.argv[1], sys.argv[2]
headers = {"User-Agent": "VEDA-Toolchain-Fetcher/0.1.0", "Accept": "application/vnd.github+json"}
token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"
req = urllib.request.Request(
    f"https://api.github.com/repos/{repo}/releases/latest",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=30) as resp:
    data = json.load(resp)
rx = re.compile(pat)
for asset in data.get("assets", []):
    name = asset.get("name", "")
    url = asset.get("browser_download_url", "")
    if rx.search(name) and url:
        print(f"{data.get('tag_name', '')}\t{name}\t{url}")
        sys.exit(0)
sys.exit(1)
PY
}

resolve_gitlab_surfer_url() {
    python3 - <<'PY'
import json, re, sys, urllib.request
req = urllib.request.Request(
    "https://gitlab.com/api/v4/projects/surfer-project%2Fsurfer/releases",
    headers={"User-Agent": "VEDA-Toolchain-Fetcher/0.1.0"},
)
with urllib.request.urlopen(req, timeout=30) as resp:
    releases = json.load(resp)
pat = re.compile(r"surfer.*linux.*(x86_64|amd64|x64)?.*\.(zip|tar\.gz|tgz)$", re.I)
for rel in releases:
    tag = rel.get("tag_name", "")
    links = rel.get("assets", {}).get("links", [])
    for link in links:
        name = link.get("name", "")
        url = link.get("direct_asset_url") or link.get("url", "")
        if pat.search(name) or pat.search(url):
            if "arm" in (name + url).lower() or "aarch64" in (name + url).lower():
                continue
            print(f"{tag}\t{name}\t{url}")
            sys.exit(0)
sys.exit(1)
PY
}

fetch_all_online() {
    mkdir -p "${DOWNLOAD_CACHE}" "${WORK_TMP}" "${PACKS_ROOT}/permissive/bin" "${PACKS_ROOT}/permissive/libexec" \
        "${PACKS_ROOT}/permissive/share/yosys/plugins" "${PACKS_ROOT}/ghdl/bin" \
        "${PACKS_ROOT}/surfer/bin" "${PACKS_ROOT}/licenses"
    export TMPDIR="${WORK_TMP}"

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        echo "[dry-run] Would download & stage Electron v${VPLATFORM_ELECTRON_VERSION}, libslang ${SLANG_VERSION} + slang CLI, Verible, OSS CAD Suite (yosys/slang.so/sby/btormc/bitwuzla/z3/ghdl), rIC3, and Surfer into ${PACKS_ROOT}"
        return 0
    fi

    echo "==> [1/7] Electron v${VPLATFORM_ELECTRON_VERSION} archive..."
    local elec_cache="${DOWNLOAD_CACHE}/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"
    download_file "${VPLATFORM_ELECTRON_LINUX_X64_URL}" "${elec_cache}"
    verify_sha256_file "${elec_cache}" "${VPLATFORM_ELECTRON_LINUX_X64_SHA256}" "Electron v${VPLATFORM_ELECTRON_VERSION}"
    mkdir -p "${PACKS_ROOT}/electron"
    cp -f "${elec_cache}" "${PACKS_ROOT}/electron/electron-v${VPLATFORM_ELECTRON_VERSION}-linux-x64.zip"

    echo "==> [2/7] libslang ${SLANG_VERSION} source tarball..."
    local slang_cache="${DOWNLOAD_CACHE}/slang-${SLANG_VERSION}.tar.gz"
    download_file "${SLANG_TARBALL_URL}" "${slang_cache}"
    verify_sha256_file "${slang_cache}" "${SLANG_SHA256}" "libslang ${SLANG_VERSION}"
    mkdir -p "${PACKS_ROOT}/slang"
    cp -f "${slang_cache}" "${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz"

    echo "==> [3/7] Verible static Linux x86_64 formatter..."
    local verible_bin="${PACKS_ROOT}/permissive/bin/verible-verilog-format"
    if [[ ! -x "${verible_bin}" ]]; then
        local verible_url="https://github.com/chipsalliance/verible/releases/download/${VERIBLE_VERSION}/verible-${VERIBLE_VERSION}-linux-static-x86_64.tar.gz"
        local verible_tgz="${DOWNLOAD_CACHE}/verible-${VERIBLE_VERSION}-linux-static-x86_64.tar.gz"
        if ! download_file "${verible_url}" "${verible_tgz}" 2>/dev/null; then
            local resolved_verible v_tag v_name v_url
            resolved_verible="$(resolve_github_asset_url "chipsalliance/verible" "linux-static-x86_64\\.tar\\.gz$")"
            IFS=$'\t' read -r v_tag v_name v_url <<< "${resolved_verible}"
            verible_tgz="${DOWNLOAD_CACHE}/${v_name}"
            download_file "${v_url}" "${verible_tgz}"
        fi
        local v_unpack="${WORK_TMP}/verible-unpack"
        rm -rf "${v_unpack}"
        mkdir -p "${v_unpack}"
        tar -xzf "${verible_tgz}" -C "${v_unpack}"
        local v_found
        v_found="$(find "${v_unpack}" -type f -name 'verible-verilog-format' | head -n 1)"
        if [[ -z "${v_found}" ]]; then
            echo "error: verible-verilog-format not found in ${verible_tgz}" >&2
            exit 1
        fi
        install -m 0755 "${v_found}" "${verible_bin}"
        local v_lic
        v_lic="$(find "${v_unpack}" -maxdepth 3 -type f -iname 'LICENSE*' | head -n 1 || true)"
        if [[ -n "${v_lic}" ]]; then
            mkdir -p "${PACKS_ROOT}/licenses/verible"
            cp -f "${v_lic}" "${PACKS_ROOT}/licenses/verible/LICENSE"
        fi
        rm -rf "${v_unpack}"
    fi
    echo "staged: ${verible_bin} ($("${verible_bin}" --version | head -n 1))"

    echo "==> [4/7] YosysHQ OSS CAD Suite (yosys, yosys-smtbmc, slang.so, sby, btormc, bitwuzla, z3, ghdl)..."
    local oss_dest="${PACKS_ROOT}/oss-cad"
    if [[ ! -x "${oss_dest}/bin/yosys" || ! -x "${oss_dest}/bin/sby" || ! -x "${oss_dest}/bin/ghdl" ]]; then
        local oss_tgz=""
        local resolved_oss o_tag o_name o_url
        if resolved_oss="$(resolve_github_asset_url "YosysHQ/oss-cad-suite-build" "^oss-cad-suite-linux-x64-.*\\.tgz$" 2>/dev/null)"; then
            IFS=$'\t' read -r o_tag o_name o_url <<< "${resolved_oss}"
            oss_tgz="${DOWNLOAD_CACHE}/${o_name}"
            download_file "${o_url}" "${oss_tgz}"
        else
            local compact_date="${OSS_CAD_SUITE_VERSION//-/}"
            oss_tgz="${DOWNLOAD_CACHE}/oss-cad-suite-linux-x64-${compact_date}.tgz"
            download_file "https://github.com/YosysHQ/oss-cad-suite-build/releases/download/${OSS_CAD_SUITE_VERSION}/oss-cad-suite-linux-x64-${compact_date}.tgz" "${oss_tgz}"
        fi
        python3 "${REPO_ROOT}/scripts/extract-oss-cad-pack.py" \
            --archive "${oss_tgz}" \
            --dest "${oss_dest}" \
            --work-dir "${WORK_TMP}/oss-cad-unpack"
    fi

    for tool_name in yosys yosys-abc yosys-smtbmc sby btormc bitwuzla z3; do
        if [[ -x "${oss_dest}/bin/${tool_name}" ]]; then
            write_oss_cad_forwarder "${PACKS_ROOT}/permissive/bin/${tool_name}" "${tool_name}"
        else
            echo "error: expected ${tool_name} missing from extracted OSS CAD Suite (${oss_dest}/bin)" >&2
            exit 1
        fi
    done
    if [[ -x "${oss_dest}/bin/ghdl" ]]; then
        write_oss_cad_forwarder "${PACKS_ROOT}/ghdl/bin/ghdl" "ghdl"
    else
        echo "error: expected ghdl missing from extracted OSS CAD Suite (${oss_dest}/bin)" >&2
        exit 1
    fi

    mkdir -p "${PACKS_ROOT}/licenses/oss-cad-suite"
    for lic_f in "${oss_dest}"/COPYING* "${oss_dest}"/LICENSE* "${oss_dest}"/VERSION; do
        if [[ -f "${lic_f}" ]]; then
            cp -f "${lic_f}" "${PACKS_ROOT}/licenses/oss-cad-suite/"
        fi
    done

    # Verify or build yosys-slang (slang.so).
    local oss_slang_so="${oss_dest}/share/yosys/plugins/slang.so"
    if [[ ! -f "${oss_slang_so}" ]]; then
        echo "==> yosys-slang plugin not in OSS CAD Suite; building povik/yosys-slang..."
        local ys_src="${WORK_TMP}/yosys-slang-src"
        rm -rf "${ys_src}"
        git clone --depth 1 --recurse-submodules https://github.com/povik/yosys-slang.git "${ys_src}"
        mkdir -p "${ys_src}/build"
        cmake -S "${ys_src}" -B "${ys_src}/build" -G Ninja \
            -DYOSYS_CONFIG="${oss_dest}/bin/yosys-config" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_CXX_FLAGS="-march=x86-64 -mtune=generic"
        cmake --build "${ys_src}/build" --parallel "$(nproc)"
        mkdir -p "$(dirname -- "${oss_slang_so}")"
        cp -f "${ys_src}/build/slang.so" "${oss_slang_so}"
        rm -rf "${ys_src}"
    fi
    mkdir -p "${PACKS_ROOT}/permissive/share/yosys/plugins"
    ln -sfn "../../../../oss-cad/share/yosys/plugins/slang.so" "${PACKS_ROOT}/permissive/share/yosys/plugins/slang.so"

    echo "==> [5/7] rIC3 IC3/PDR hardware model checker..."
    local ric3_bin="${PACKS_ROOT}/permissive/bin/rIC3"
    local ric3_elf="${PACKS_ROOT}/permissive/libexec/rIC3"
    if [[ ! -x "${ric3_elf}" ]]; then
        local ric3_fetched=0
        local resolved_ric3 r_tag r_name r_url
        if resolved_ric3="$(resolve_github_asset_url "gipsyh/rIC3" "(linux.*(x86_64|amd64|x64)|(x86_64|amd64).*linux)" 2>/dev/null)"; then
            IFS=$'\t' read -r r_tag r_name r_url <<< "${resolved_ric3}"
            local r_dl="${DOWNLOAD_CACHE}/${r_name}"
            if download_file "${r_url}" "${r_dl}" 2>/dev/null; then
                local r_unp="${WORK_TMP}/ric3-unpack"
                rm -rf "${r_unp}"
                mkdir -p "${r_unp}"
                case "${r_name}" in
                    *.tar.gz|*.tgz) tar -xzf "${r_dl}" -C "${r_unp}" ;;
                    *.tar.xz) tar -xJf "${r_dl}" -C "${r_unp}" ;;
                    *.zip) unzip -q "${r_dl}" -d "${r_unp}" ;;
                    *) install -m 0755 "${r_dl}" "${r_unp}/rIC3" ;;
                esac
                local r_found
                r_found="$(find "${r_unp}" -type f \( -name 'rIC3' -o -name 'ric3' \) -perm -111 | head -n 1 || true)"
                if [[ -n "${r_found}" ]] && "${r_found}" --version >/dev/null 2>&1; then
                    install -m 0755 "${r_found}" "${ric3_elf}"
                    ric3_fetched=1
                fi
                rm -rf "${r_unp}"
            fi
        fi
        if [[ "${ric3_fetched}" -eq 0 ]]; then
            echo "==> Building rIC3 from source (gipsyh/rIC3, x86-64 baseline)..."
            local ric3_src="${WORK_TMP}/ric3-src"
            if [[ ! -f "${ric3_src}/Cargo.toml" ]]; then
                rm -rf "${ric3_src}"
                git clone --depth 1 --recurse-submodules https://github.com/gipsyh/rIC3.git "${ric3_src}"
            fi
            rm -rf "${ric3_src}/target"
            (
                cd "${ric3_src}"
                CC="${CC:-$(command -v gcc || command -v cc)}" \
                CXX="${CXX:-$(command -v g++ || command -v c++)}" \
                CFLAGS="${CFLAGS:--march=x86-64 -mtune=generic}" \
                CXXFLAGS="${CXXFLAGS:--march=x86-64 -mtune=generic}" \
                RUSTFLAGS="-Ctarget-cpu=x86-64" \
                cargo build --release
            )
            local built_ric3=""
            for cand in "${ric3_src}/target/release/rIC3" "${ric3_src}/target/release/ric3"; do
                if [[ -x "${cand}" ]]; then
                    built_ric3="${cand}"
                    break
                fi
            done
            if [[ -z "${built_ric3}" ]]; then
                echo "error: failed to locate built rIC3 binary in ${ric3_src}/target/release" >&2
                exit 1
            fi
            install -m 0755 "${built_ric3}" "${ric3_elf}"
            mkdir -p "${PACKS_ROOT}/licenses/ric3"
            for lf in "${ric3_src}"/LICENSE*; do
                [[ -f "${lf}" ]] && cp -f "${lf}" "${PACKS_ROOT}/licenses/ric3/"
            done
            rm -rf "${ric3_src}"
        fi
        stage_extra_libs "${ric3_elf}" "${PACKS_ROOT}/permissive/lib"
    fi
    write_private_loader_wrapper "${ric3_bin}" "rIC3"
    write_private_loader_wrapper "${PACKS_ROOT}/permissive/bin/ric3" "rIC3"

    echo "==> [6/7] Standalone libslang ${SLANG_VERSION} CLI driver..."
    local slang_elf="${PACKS_ROOT}/permissive/libexec/slang"
    local slang_bin="${PACKS_ROOT}/permissive/bin/slang"
    if [[ "${SKIP_SLANG_CLI}" -eq 0 && ! -x "${slang_elf}" ]]; then
        # Warm CI-VeriCore libslang cache & FetchContent deps (fmt, boost_regex, tomlplusplus).
        VERICORE_SLANG_TARBALL="${PACKS_ROOT}/slang/slang-${SLANG_VERSION}.tar.gz" \
            bash "${REPO_ROOT}/components/CI-VeriCore/scripts/fetch-slang.sh" >/dev/null
        local slang_cache_root="${REPO_ROOT}/components/CI-VeriCore/.cache/slang/${SLANG_VERSION}-${SLANG_SHA256:0:12}"
        local slang_src="${slang_cache_root}/src"
        local slang_deps="${slang_cache_root}/dependencies"
        local slang_build="${REPO_ROOT}/build/slang-cli"
        rm -rf "${slang_build}"
        local cmake_args=(
            -S "${slang_src}"
            -B "${slang_build}"
            -G Ninja
            -DBUILD_SHARED_LIBS=OFF
            -DSLANG_INCLUDE_TESTS=OFF
            -DSLANG_INCLUDE_TOOLS=ON
            -DSLANG_INCLUDE_DOCS=OFF
            -DSLANG_INCLUDE_INSTALL=OFF
            -DSLANG_USE_MIMALLOC=OFF
            -DCMAKE_CXX_STANDARD=20
            -DCMAKE_BUILD_TYPE=Release
            "-DCMAKE_C_FLAGS=-march=x86-64 -mtune=generic"
            "-DCMAKE_CXX_FLAGS=-march=x86-64 -mtune=generic"
        )
        for dep in fmt boost_regex tomlplusplus; do
            if [[ -d "${slang_deps}/${dep}" ]]; then
                cmake_args+=("-DFETCHCONTENT_SOURCE_DIR_${dep^^}=${slang_deps}/${dep}")
            fi
        done
        cmake "${cmake_args[@]}"
        cmake --build "${slang_build}" --target slang_driver --parallel "$(nproc)"
        install -m 0755 "${slang_build}/bin/slang" "${slang_elf}"
        stage_extra_libs "${slang_elf}" "${PACKS_ROOT}/permissive/lib"
        mkdir -p "${PACKS_ROOT}/licenses/slang"
        [[ -f "${slang_src}/LICENSE" ]] && cp -f "${slang_src}/LICENSE" "${PACKS_ROOT}/licenses/slang/LICENSE"
        rm -rf "${slang_build}"
    fi
    if [[ -x "${slang_elf}" ]]; then
        write_private_loader_wrapper "${slang_bin}" "slang"
    fi

    echo "==> [7/7] Surfer WCP waveform viewer..."
    local surfer_bin="${PACKS_ROOT}/surfer/bin/surfer"
    local surfer_elf="${PACKS_ROOT}/surfer/libexec/surfer"
    if [[ -x "${oss_dest}/libexec/surfer" && -x "${oss_dest}/lib/ld-linux-x86-64.so.2" ]]; then
        mkdir -p "$(dirname -- "${surfer_bin}")"
        cat > "${surfer_bin}" <<'EOF'
#!/usr/bin/env sh
set -eu
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OSS_CAD_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/../../oss-cad" && pwd)"
BUNDLE_ROOT="$(CDPATH= cd -- "${SCRIPT_DIR}/../../../.." 2>/dev/null && pwd || true)"
LIB_PATH="${OSS_CAD_DIR}/lib"
if [ -n "${BUNDLE_ROOT}" ] && [ -d "${BUNDLE_ROOT}/shell/electron/syslib" ]; then
    LIB_PATH="${LIB_PATH}:${BUNDLE_ROOT}/shell/electron/syslib"
fi
export GLIBC_TUNABLES="${GLIBC_TUNABLES:-glibc.pthread.rseq=0}"
exec env -u LD_LIBRARY_PATH -u LD_PRELOAD \
    "${OSS_CAD_DIR}/lib/ld-linux-x86-64.so.2" --library-path "${LIB_PATH}" \
    "${OSS_CAD_DIR}/libexec/surfer" "$@"
EOF
        chmod 0755 "${surfer_bin}"
    elif [[ -x "${oss_dest}/bin/surfer" ]]; then
        write_oss_cad_forwarder "${surfer_bin}" "surfer"
    elif [[ ! -x "${surfer_elf}" ]]; then
        local surfer_fetched=0
        local resolved_surfer s_tag s_name s_url
        if resolved_surfer="$(resolve_gitlab_surfer_url 2>/dev/null)"; then
            IFS=$'\t' read -r s_tag s_name s_url <<< "${resolved_surfer}"
            local s_ext="${s_url##*.}"
            local s_dl="${DOWNLOAD_CACHE}/surfer-${s_tag}-linux.${s_ext}"
            [[ "${s_url}" == *.tar.gz ]] && s_dl="${DOWNLOAD_CACHE}/surfer-${s_tag}-linux.tar.gz"
            if download_file "${s_url}" "${s_dl}" 2>/dev/null; then
                local s_unp="${WORK_TMP}/surfer-unpack"
                rm -rf "${s_unp}"
                mkdir -p "${s_unp}"
                case "${s_dl}" in
                    *.tar.gz|*.tgz) tar -xzf "${s_dl}" -C "${s_unp}" ;;
                    *.zip) unzip -q "${s_dl}" -d "${s_unp}" ;;
                esac
                local s_found
                s_found="$(find "${s_unp}" -type f -name 'surfer' -perm -111 | head -n 1 || true)"
                if [[ -n "${s_found}" ]] && "${s_found}" --version >/dev/null 2>&1; then
                    mkdir -p "${PACKS_ROOT}/surfer/libexec" "${PACKS_ROOT}/surfer/lib"
                    install -m 0755 "${s_found}" "${surfer_elf}"
                    stage_extra_libs "${surfer_elf}" "${PACKS_ROOT}/surfer/lib"
                    surfer_fetched=1
                fi
                rm -rf "${s_unp}"
            fi
        fi
        if [[ "${surfer_fetched}" -eq 0 ]]; then
            echo "==> Building surfer from source (surfer-project/surfer, x86-64 baseline)..."
            local surfer_src="${WORK_TMP}/surfer-src"
            rm -rf "${surfer_src}"
            git clone --depth 1 --branch "v${SURFER_VERSION}" https://gitlab.com/surfer-project/surfer.git "${surfer_src}" \
                || git clone --depth 1 https://gitlab.com/surfer-project/surfer.git "${surfer_src}"
            (
                cd "${surfer_src}"
                RUSTFLAGS="-Ctarget-cpu=x86-64" cargo build --release --bin surfer
            )
            mkdir -p "${PACKS_ROOT}/surfer/libexec" "${PACKS_ROOT}/surfer/lib" "${PACKS_ROOT}/licenses/surfer"
            install -m 0755 "${surfer_src}/target/release/surfer" "${surfer_elf}"
            stage_extra_libs "${surfer_elf}" "${PACKS_ROOT}/surfer/lib"
            for lf in "${surfer_src}"/LICENSE*; do
                [[ -f "${lf}" ]] && cp -f "${lf}" "${PACKS_ROOT}/licenses/surfer/"
            done
            rm -rf "${surfer_src}"
        fi
        write_private_loader_wrapper "${surfer_bin}" "surfer"
    else
        write_private_loader_wrapper "${surfer_bin}" "surfer"
    fi

    echo "==> Running clean-environment smoke verification across all staged enhancement tools..."
    local smoke_dir="${WORK_TMP}/tool-smoke"
    rm -rf "${smoke_dir}"
    mkdir -p "${smoke_dir}/home"
    cat > "${smoke_dir}/sample.vhd" <<'VHDL'
library ieee;
use ieee.std_logic_1164.all;

entity veda_smoke_ent is
  port (
    clk : in  std_logic;
    d   : in  std_logic;
    q   : out std_logic
  );
end entity veda_smoke_ent;

architecture rtl of veda_smoke_ent is
begin
  q <= d when rising_edge(clk);
end architecture rtl;
VHDL

    local out
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/verible-verilog-format" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    if [[ "${SKIP_SLANG_CLI}" -eq 0 || -x "${PACKS_ROOT}/permissive/bin/slang" ]]; then
        out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
            "${PACKS_ROOT}/permissive/bin/slang" --version)"
        printf '%s\n' "${out%%$'\n'*}"
    fi
    env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/yosys" -V
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/yosys" -m slang -p "help read_slang")"
    [[ "${out}" == *"read_slang"* ]] || { echo "error: yosys read_slang help missing" >&2; exit 1; }
    echo "yosys-slang OK (read_slang verified)"
    env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/yosys-smtbmc" --help >/dev/null
    echo "yosys-smtbmc OK"
    env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/sby" --help >/dev/null
    echo "sby (SymbiYosys) OK"
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/rIC3" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/btormc" --help >/dev/null
    echo "btormc (Boolector) OK"
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/bitwuzla" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/permissive/bin/z3" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/ghdl/bin/ghdl" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    (
        cd "${smoke_dir}"
        env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
            "${PACKS_ROOT}/ghdl/bin/ghdl" -a --std=08 "${smoke_dir}/sample.vhd"
    )
    echo "ghdl -a --std=08 OK"
    out="$(env -i PATH="/usr/bin:/bin" HOME="${smoke_dir}/home" TMPDIR="${smoke_dir}" \
        "${PACKS_ROOT}/surfer/bin/surfer" --version)"
    printf '%s\n' "${out%%$'\n'*}"
    rm -rf "${smoke_dir}"
    echo "==> ALL ENHANCEMENT TOOLS STAGED AND SMOKE-VERIFIED OK"
}

if [[ "${DOWNLOAD_MODE}" -eq 1 ]]; then
    fetch_all_online
    exit 0
fi

echo "==> VEDA fetch-tools (scope=${SCOPE}, dry_run=${DRY_RUN})"

if [[ "${SCOPE}" == "pack" ]]; then
    PACK_BIN_DIR="${PACKS_ROOT}/permissive/bin"
    PACK_YOSYS_PLUG="${PACKS_ROOT}/permissive/share/yosys/plugins"
    PACK_BINS=(
        verible-verilog-format
        slang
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

        # If FROM_DIR (or its parent when FROM_DIR ends in /bin) is a full oss-cad-suite tree,
        # extract its self-contained formal + VHDL + Surfer runtime closure cleanly.
        OSS_SRC_ROOT=""
        if [[ -f "${FROM_DIR}/libexec/yosys" && -f "${FROM_DIR}/lib/ld-linux-x86-64.so.2" ]]; then
            OSS_SRC_ROOT="${FROM_DIR}"
        elif [[ "$(basename -- "${FROM_DIR}")" == "bin" ]] && \
             [[ -f "${FROM_DIR}/../libexec/yosys" && -f "${FROM_DIR}/../lib/ld-linux-x86-64.so.2" ]]; then
            OSS_SRC_ROOT="$(cd -- "${FROM_DIR}/.." && pwd)"
        fi

        OSS_STAGED=0
        if [[ -n "${OSS_SRC_ROOT}" ]]; then
            OSS_DEST="${PACKS_ROOT}/oss-cad"
            if [[ "${DRY_RUN}" -eq 1 ]]; then
                echo "[dry-run] extract-oss-cad-pack.py --unpacked-dir '${OSS_SRC_ROOT}' --dest '${OSS_DEST}'"
            else
                python3 "${REPO_ROOT}/scripts/extract-oss-cad-pack.py" \
                    --unpacked-dir "${OSS_SRC_ROOT}" \
                    --dest "${OSS_DEST}"
                for tool_name in yosys yosys-abc yosys-smtbmc sby btormc bitwuzla z3; do
                    if [[ -x "${OSS_DEST}/bin/${tool_name}" ]]; then
                        write_oss_cad_forwarder "${PACK_BIN_DIR}/${tool_name}" "${tool_name}"
                    fi
                done
                if [[ -x "${OSS_DEST}/bin/ghdl" ]]; then
                    write_oss_cad_forwarder "${PACKS_ROOT}/ghdl/bin/ghdl" "ghdl"
                fi
                if [[ -x "${OSS_DEST}/libexec/surfer" && -x "${OSS_DEST}/lib/ld-linux-x86-64.so.2" ]]; then
                    mkdir -p "${PACKS_ROOT}/surfer/bin"
                    cat > "${PACKS_ROOT}/surfer/bin/surfer" <<'EOF'
#!/usr/bin/env sh
set -eu
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OSS_CAD_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/../../oss-cad" && pwd)"
BUNDLE_ROOT="$(CDPATH= cd -- "${SCRIPT_DIR}/../../../.." 2>/dev/null && pwd || true)"
LIB_PATH="${OSS_CAD_DIR}/lib"
if [ -n "${BUNDLE_ROOT}" ] && [ -d "${BUNDLE_ROOT}/shell/electron/syslib" ]; then
    LIB_PATH="${LIB_PATH}:${BUNDLE_ROOT}/shell/electron/syslib"
fi
export GLIBC_TUNABLES="${GLIBC_TUNABLES:-glibc.pthread.rseq=0}"
exec env -u LD_LIBRARY_PATH -u LD_PRELOAD \
    "${OSS_CAD_DIR}/lib/ld-linux-x86-64.so.2" --library-path "${LIB_PATH}" \
    "${OSS_CAD_DIR}/libexec/surfer" "$@"
EOF
                    chmod 0755 "${PACKS_ROOT}/surfer/bin/surfer"
                elif [[ -x "${OSS_DEST}/bin/surfer" ]]; then
                    write_oss_cad_forwarder "${PACKS_ROOT}/surfer/bin/surfer" "surfer"
                fi
                if [[ -f "${OSS_DEST}/share/yosys/plugins/slang.so" ]]; then
                    mkdir -p "${PACK_YOSYS_PLUG}"
                    ln -sfn "../../../../oss-cad/share/yosys/plugins/slang.so" "${PACK_YOSYS_PLUG}/slang.so"
                fi
                OSS_STAGED=1
            fi
        fi

        if [[ "${OSS_STAGED}" -eq 0 ]]; then
            stage_from_local_dir "${FROM_DIR}" "${PACK_BIN_DIR}" "${PACK_BINS[@]}"
        else
            # Stage any extra standalone tools (e.g. verible-verilog-format, slang, rIC3) alongside OSS CAD Suite.
            stage_from_local_dir "${FROM_DIR}" "${PACK_BIN_DIR}" verible-verilog-format slang slang-format rIC3 ric3 vericore-vhdl-worker rust_hdl_worker
        fi

        if [[ ! -e "${PACK_YOSYS_PLUG}/slang.so" ]]; then
            for slang_so in \
                "${FROM_DIR}/slang.so" \
                "${FROM_DIR}/share/yosys/plugins/slang.so" \
                "${FROM_DIR}/lib/yosys/plugins/slang.so" \
                "${FROM_DIR}/../share/yosys/plugins/slang.so" \
                "${FROM_DIR}/../lib/yosys/plugins/slang.so"; do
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

        if [[ ! -x "${PACKS_ROOT}/ghdl/bin/ghdl" ]]; then
            stage_from_local_dir "${FROM_DIR}" "${PACKS_ROOT}/ghdl/bin" ghdl
        fi
        if [[ ! -x "${PACKS_ROOT}/surfer/bin/surfer" ]]; then
            stage_from_local_dir "${FROM_DIR}" "${PACKS_ROOT}/surfer/bin" surfer
        fi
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
        echo "  - Formatters, Formal & slang CLI   -> ${PACK_BIN_DIR}"
        echo "  - Yosys slang.so plugin            -> ${PACK_YOSYS_PLUG}/slang.so"
        echo "  - GHDL VHDL-2008 analyzer          -> ${PACKS_ROOT}/ghdl/bin/ghdl"
        echo "  - Surfer WCP viewer                -> ${PACKS_ROOT}/surfer/bin/surfer"
        echo "  - Electron v${VPLATFORM_ELECTRON_VERSION} archive  -> ${PACKS_ROOT}/electron/"
        echo "  - libslang ${SLANG_VERSION} tarball       -> ${PACKS_ROOT}/slang/"
        echo "Tip: pass '--download' to automatically fetch/build all open-source enhancement tools,"
        echo "     or '--from-dir <dir>' / '--offline-cache <dir>' for air-gapped staging."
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
            echo "No local ghdl found. Run './bin/veda fetch-tools --download' to bundle ghdl in the tools pack, or pass '--from-dir <dir>'."
        fi
    fi
fi
