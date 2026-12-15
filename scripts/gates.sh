#!/usr/bin/env bash
set -euo pipefail

# Unified local & CI gate runner for VEDA (mirroring VPlatform/scripts/gates.sh).
# Usage: bash scripts/gates.sh [--job <all|static-lint|submodules|license-isolation|bilingual-docs|integrator-test|doctor-smoke>]

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

# shellcheck source=../manifests/versions.env
source "${REPO_ROOT}/manifests/versions.env"

JOB="all"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --job)
            if [[ $# -lt 2 ]]; then
                echo "error: --job requires an argument" >&2
                exit 2
            fi
            JOB="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--job <all|static-lint|submodules|license-isolation|bilingual-docs|integrator-test|doctor-smoke>]" >&2
            exit 0
            ;;
        *)
            echo "error: unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

run_static_lint() {
    echo "==> [gate: static-lint] bash script syntax check"
    local sh_files=("bin/veda")
    while IFS= read -r f; do
        sh_files+=("${f}")
    done < <(find scripts -type f -name '*.sh' 2>/dev/null | sort)
    for f in "${sh_files[@]}"; do
        bash -n "${f}"
    done
    echo "bash -n OK (${#sh_files[@]} scripts)"

    echo "==> [gate: static-lint] Python script syntax & brand assets check"
    python3 -m py_compile scripts/generate-brand-assets.py tools/wrappers/veda-fsdb-bridge
    python3 scripts/generate-brand-assets.py --check

    echo "==> [gate: static-lint] required governance & config presence"
    local req_files=(
        "LICENSE"
        "package.json"
        ".gitmodules"
        ".gitignore"
        "README.md"
        "README.zh-CN.md"
        "AGENT.md"
        "AGENT.zh-CN.md"
        "THIRD_PARTY_NOTICES.md"
        "THIRD_PARTY_NOTICES.zh-CN.md"
        "CONTRIBUTING.md"
        "CONTRIBUTING.zh-CN.md"
        "CHANGELOG.md"
        "CHANGELOG.zh-CN.md"
        "manifests/versions.env"
        "manifests/components.toml"
        "bin/veda"
        "tools/wrappers/veda-fsdb-bridge"
        "configs/veda.example.toml"
    )
    for d in "${req_files[@]}"; do
        if [[ ! -s "${d}" ]]; then
            echo "error: required file missing or empty: ${d}" >&2
            exit 1
        fi
    done

    echo "==> [gate: static-lint] hygiene & secret guard"
    local bad_paths
    bad_paths="$({ git ls-files; git diff --cached --name-only; } | sort -u | grep -E '(^|/)\.internal/|^evidence/local-|\.libdb$|\.lib$|\.fsdb$|\.AppImage$|\.tar\.zst$|^dist/' || true)"
    if [[ -n "${bad_paths}" ]]; then
        echo "error: forbidden tracked/staged path(s) detected:" >&2
        echo "${bad_paths}" >&2
        exit 1
    fi

    local pk_pat gh_pat aws_pat
    pk_pat="-----BEGIN ([A-Z0-9 ]+ )?PRIVATE"" KEY-----"
    gh_pat="ghp""_[A-Za-z0-9]{20,}"
    aws_pat="AKIA""[0-9A-Z]{16}"
    if git grep -n -I -E "${pk_pat}|${gh_pat}|${aws_pat}" -- ':!scripts/gates.sh' ':!components' >/dev/null 2>&1; then
        echo "error: potential secret/private key material found in tracked files" >&2
        git grep -n -I -E "${pk_pat}|${gh_pat}|${aws_pat}" -- ':!scripts/gates.sh' ':!components' >&2 || true
        exit 1
    fi

    echo "==> [gate: static-lint] conventional commits check"
    local base_ref=""
    if [[ -n "${GITHUB_BASE_REF:-}" ]] && git rev-parse --verify "origin/${GITHUB_BASE_REF}" >/dev/null 2>&1; then
        base_ref="origin/${GITHUB_BASE_REF}"
    elif git rev-parse --verify dev >/dev/null 2>&1; then
        local current_branch
        current_branch="$(git rev-parse --abbrev-ref HEAD)"
        if [[ "${current_branch}" != "dev" ]] && git merge-base dev HEAD >/dev/null 2>&1; then
            base_ref="dev"
        elif git rev-parse --verify main >/dev/null 2>&1 && git merge-base main HEAD >/dev/null 2>&1; then
            base_ref="main"
        fi
    elif git rev-parse --verify main >/dev/null 2>&1 && git merge-base main HEAD >/dev/null 2>&1; then
        base_ref="main"
    fi

    if [[ -n "${base_ref}" ]]; then
        local commit_subjects
        commit_subjects="$(git log --no-merges --format=%s "${base_ref}..HEAD")"
        if [[ -n "${commit_subjects}" ]]; then
            local cc_regex='^(feat|fix|perf|refactor|test|docs|build|ci|chore)(\([a-z0-9-]+\))?!?: .+'
            while IFS= read -r subj; do
                if [[ ! "${subj}" =~ ${cc_regex} ]]; then
                    echo "error: commit subject violates Conventional Commits: '${subj}'" >&2
                    exit 1
                fi
            done <<< "${commit_subjects}"
            echo "conventional commits OK ($(echo "${commit_subjects}" | wc -l) commit(s) checked against ${base_ref})"
        fi
    fi
}

run_submodules() {
    echo "==> [gate: submodules] verify dev SHA pins and clean submodule trees"
    bash "${REPO_ROOT}/bin/veda" sync --check

    for sub in components/VPlatform components/CI-VeriCore; do
        local dirty
        dirty="$(git -C "${sub}" status --porcelain)"
        if [[ -n "${dirty}" ]]; then
            echo "error: submodule '${sub}' working tree is dirty:" >&2
            echo "${dirty}" >&2
            exit 1
        fi
    done

    # Verify .gitmodules pins canonical GitHub URLs and dev branch
    grep -q 'url = https://github.com/HaroldZ32/VPlatform.git' .gitmodules
    grep -q 'url = https://github.com/HaroldZ32/CI-VeriCore.git' .gitmodules
    echo "submodules clean & pinned OK"
}

run_license_isolation() {
    echo "==> [gate: license-isolation] 4-tier license isolation & negative-control audit"
    node scripts/check-license-isolation.mjs
}

run_bilingual_docs() {
    echo "==> [gate: bilingual-docs] 1:1 EN/zh-CN parity & link integrity audit"
    node scripts/check-bilingual-docs.mjs
}

run_integrator_test() {
    echo "==> [gate: integrator-test] upstream contract parity, FSDB bridge E2E & CLI suite"
    node --test tests/integrator.test.mjs
}

run_doctor_smoke() {
    echo "==> [gate: doctor-smoke] bin/veda doctor & JSON smoke check"
    bash "${REPO_ROOT}/bin/veda" doctor
    bash "${REPO_ROOT}/bin/veda" doctor --json | node -e "
      import fs from 'node:fs';
      const data = JSON.parse(fs.readFileSync(0, 'utf8'));
      if (data.submodules.length !== 2) throw new Error('expected 2 submodules');
      if (!data.submodules.every((s) => s.pinned_ok)) throw new Error('submodule pin mismatch');
      if (data.tools.length !== 16) throw new Error('expected 16 real tools, got ' + data.tools.length);
      console.log('doctor --json verified OK (' + data.tools.length + ' tools, 2 submodules)');
    "
}

case "${JOB}" in
    all)
        run_static_lint
        run_submodules
        run_license_isolation
        run_bilingual_docs
        run_integrator_test
        run_doctor_smoke
        echo "==> ALL VEDA GATES PASSED"
        ;;
    static-lint) run_static_lint ;;
    submodules) run_submodules ;;
    license-isolation) run_license_isolation ;;
    bilingual-docs) run_bilingual_docs ;;
    integrator-test) run_integrator_test ;;
    doctor-smoke) run_doctor_smoke ;;
    *)
        echo "error: unknown --job '${JOB}'" >&2
        exit 2
        ;;
esac
