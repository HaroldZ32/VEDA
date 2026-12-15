#!/usr/bin/env python3
"""Surgically extract the formal, synthesis, and VHDL closure from YosysHQ OSS CAD Suite.

Preserves OSS CAD Suite's self-contained relocatable layout (`environment`, `bin/`, `py3bin/`,
`libexec/`, `lib/ld-linux*`, `lib/ghdl/`, `lib/python3*`, `share/yosys/` including `plugins/slang.so`,
and the complete transitive `DT_NEEDED` `.so` closure) while omitting multi-gigabyte FPGA
place-and-route databases and unrelated binaries.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from collections import deque
from pathlib import Path

KEEP_PREFIXES = (
    "yosys",
    "sby",
    "btor",
    "boolector",
    "bitwuzla",
    "z3",
    "ghdl",
    "python",
    "tabby",
    "surfer",
)

ALWAYS_KEEP_LIB_PREFIXES = (
    "ld-linux",
    "libc.so",
    "libm.so",
    "libdl.so",
    "libpthread.so",
    "librt.so",
    "libresolv.so",
    "libgcc_s.so",
    "libstdc++.so",
    "libnss_",
    "libnsl.so",
    "libz.so",
    "libffi.so",
    "libtinfo.so",
    "libncurses",
    "libreadline.so",
    "libgmp.so",
    "libmpfr.so",
    "libexpat.so",
    "libbz2.so",
    "liblzma.so",
    "libsqlite3.so",
    "libssl.so",
    "libcrypto.so",
    "libpython",
)

SHARE_SUBDIRS = (
    "yosys",
    "sby",
    "symbiyosys",
    "ghdl",
    "boolector",
    "bitwuzla",
    "z3",
    "surfer",
    "tcl",
    "licenses",
)

TOP_FILES_PREFIXES = ("environment", "VERSION", "COPYING", "LICENSE", "README")

DT_NEEDED_RE = re.compile(r"\(NEEDED\)\s+Shared library:\s+\[([^\]]+)\]")
WRAPPER_REF_RE = re.compile(r"\b(bin|py3bin|libexec)/([A-Za-z0-9._+-]+)")


def is_elf_file(path: Path) -> bool:
    if path.is_symlink() or not path.is_file():
        return False
    try:
        with path.open("rb") as fh:
            return fh.read(4) == b"\x7fELF"
    except OSError:
        return False


def matches_keep_name(name: str, extra_names: set[str]) -> bool:
    lower = name.lower()
    if name in extra_names or lower in extra_names:
        return True
    return any(lower == p or lower.startswith(p) for p in KEEP_PREFIXES)


def copy_entry(src_root: Path, dst_root: Path, rel: Path) -> None:
    src = src_root / rel
    dst = dst_root / rel
    if not (src.exists() or src.is_symlink()):
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists() or dst.is_symlink():
        return
    if src.is_symlink():
        target = os.readlink(src)
        os.symlink(target, dst)
        # Also copy the resolved target if it stays inside src_root.
        resolved = (src.parent / target).resolve()
        try:
            resolved_rel = resolved.relative_to(src_root.resolve())
            copy_entry(src_root, dst_root, resolved_rel)
        except ValueError:
            pass
    elif src.is_dir():
        shutil.copytree(src, dst, symlinks=True, dirs_exist_ok=True)
    else:
        shutil.copy2(src, dst)


def scan_wrapper_refs(path: Path) -> list[tuple[str, str]]:
    if path.is_symlink() or not path.is_file() or is_elf_file(path):
        return []
    try:
        data = path.read_bytes()
    except OSError:
        return []
    if len(data) > 512 * 1024:
        return []
    text = data.decode("utf-8", errors="ignore")
    return WRAPPER_REF_RE.findall(text)


def read_dt_needed(elf_path: Path) -> list[str]:
    try:
        proc = subprocess.run(
            ["readelf", "-d", str(elf_path)],
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
        )
    except OSError:
        return []
    if proc.returncode != 0:
        return []
    return DT_NEEDED_RE.findall(proc.stdout)


def find_oss_cad_root(extract_dir: Path) -> Path:
    direct = extract_dir / "oss-cad-suite"
    if direct.is_dir():
        return direct
    for child in sorted(extract_dir.iterdir()):
        if child.is_dir() and (child / "bin").is_dir() and (child / "lib").is_dir():
            return child
    if (extract_dir / "bin").is_dir() and (extract_dir / "lib").is_dir():
        return extract_dir
    raise RuntimeError(f"Unable to locate oss-cad-suite root inside {extract_dir}")


def dir_size_bytes(root: Path) -> int:
    total = 0
    for dirpath, _dirnames, filenames in os.walk(root):
        for fn in filenames:
            p = Path(dirpath) / fn
            try:
                if not p.is_symlink():
                    total += p.stat().st_size
            except OSError:
                pass
    return total


def extract_pack(src_root: Path, dst_root: Path, extra_tools: set[str]) -> dict[str, object]:
    src_root = src_root.resolve()
    if dst_root.exists():
        shutil.rmtree(dst_root)
    dst_root.mkdir(parents=True, exist_ok=True)

    # 1. Top-level metadata and environment files.
    for child in sorted(src_root.iterdir()):
        if any(child.name.startswith(pref) for pref in TOP_FILES_PREFIXES):
            copy_entry(src_root, dst_root, Path(child.name))
    if (src_root / "etc").is_dir():
        copy_entry(src_root, dst_root, Path("etc"))

    # 2. Seed bin/, py3bin/, libexec/ tools matching formal/synthesis/VHDL/surfer suite.
    pending_entries: deque[Path] = deque()
    for subdir in ("bin", "py3bin", "libexec"):
        sdir = src_root / subdir
        if not sdir.is_dir():
            continue
        for child in sorted(sdir.iterdir()):
            if matches_keep_name(child.name, extra_tools):
                pending_entries.append(Path(subdir) / child.name)

    seen_entries: set[Path] = set()
    while pending_entries:
        rel = pending_entries.popleft()
        if rel in seen_entries:
            continue
        seen_entries.add(rel)
        src_path = src_root / rel
        if not (src_path.exists() or src_path.is_symlink()):
            continue
        copy_entry(src_root, dst_root, rel)

        # Follow sibling files with the same stem in libexec/ or py3bin/ and wrapper references.
        real_src = src_path.resolve() if src_path.is_symlink() else src_path
        for ref_dir, ref_name in scan_wrapper_refs(real_src):
            cand = Path(ref_dir) / ref_name
            if (src_root / cand).exists() or (src_root / cand).is_symlink():
                pending_entries.append(cand)

        if rel.parts[0] in ("bin", "py3bin"):
            name = rel.name
            for alt_dir in ("libexec", "py3bin", "bin"):
                cand = Path(alt_dir) / name
                if (src_root / cand).exists() or (src_root / cand).is_symlink():
                    pending_entries.append(cand)

    # 3. Copy required share/, include/, lib/ghdl/, and lib/python3.* directories.
    for sub in SHARE_SUBDIRS:
        if (src_root / "share" / sub).exists():
            copy_entry(src_root, dst_root, Path("share") / sub)
    for sub in ("yosys", "ghdl"):
        if (src_root / "include" / sub).exists():
            copy_entry(src_root, dst_root, Path("include") / sub)

    src_lib = src_root / "lib"
    if src_lib.is_dir():
        for child in sorted(src_lib.iterdir()):
            name = child.name
            if child.is_dir() and (name == "ghdl" or name.startswith("python3") or name.startswith("tcl")):
                copy_entry(src_root, dst_root, Path("lib") / name)
                # Strip massive Python stdlib test suites if present.
                for test_dir in (dst_root / "lib" / name).glob("**/test"):
                    if test_dir.is_dir() and test_dir.parent.name.startswith("python3"):
                        shutil.rmtree(test_dir, ignore_errors=True)
            elif any(name.startswith(pref) for pref in ALWAYS_KEEP_LIB_PREFIXES):
                copy_entry(src_root, dst_root, Path("lib") / name)

    # 4. Build transitive DT_NEEDED shared library closure across all copied ELF files.
    lib_index: dict[str, list[Path]] = {}
    if src_lib.is_dir():
        for dirpath, _dirnames, filenames in os.walk(src_lib):
            dp = Path(dirpath)
            # Only index top-level lib/ and immediate subdirs (excluding python/ghdl trees already copied).
            rel_dp = dp.relative_to(src_lib)
            if len(rel_dp.parts) > 1:
                continue
            for fn in filenames:
                lib_index.setdefault(fn, []).append(Path("lib") / rel_dp / fn)

    elf_queue: deque[Path] = deque()
    scanned_elfs: set[Path] = set()

    for dirpath, _dirnames, filenames in os.walk(dst_root):
        for fn in filenames:
            p = Path(dirpath) / fn
            if is_elf_file(p):
                elf_queue.append(p)

    copied_libs: set[str] = set()
    while elf_queue:
        elf = elf_queue.popleft()
        elf_key = elf.resolve()
        if elf_key in scanned_elfs:
            continue
        scanned_elfs.add(elf_key)
        for soname in read_dt_needed(elf):
            if soname in copied_libs:
                continue
            copied_libs.add(soname)
            candidates = lib_index.get(soname, [])
            for rel_lib in candidates:
                copy_entry(src_root, dst_root, rel_lib)
                dst_lib = dst_root / rel_lib
                target = dst_lib.resolve() if dst_lib.is_symlink() else dst_lib
                if target.exists() and is_elf_file(target):
                    elf_queue.append(target)

    # Also copy any extra files inside lib/ghdl or yosys plugin libs referenced via soname prefix.
    present_bins = sorted(p.name for p in (dst_root / "bin").iterdir()) if (dst_root / "bin").is_dir() else []
    slang_so = dst_root / "share" / "yosys" / "plugins" / "slang.so"
    size_mb = round(dir_size_bytes(dst_root) / (1024 * 1024), 1)
    return {
        "dest": str(dst_root),
        "bin_count": len(present_bins),
        "bins": present_bins,
        "has_slang_plugin": slang_so.is_file(),
        "has_ghdl": (dst_root / "bin" / "ghdl").exists(),
        "has_surfer": (dst_root / "bin" / "surfer").exists(),
        "size_mb": size_mb,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Extract formal/synthesis/VHDL subset of OSS CAD Suite.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--archive", type=Path, help="Path to oss-cad-suite-linux-x64-*.tgz")
    group.add_argument("--unpacked-dir", type=Path, help="Path to already-unpacked oss-cad-suite directory")
    parser.add_argument("--dest", type=Path, required=True, help="Output directory (e.g. tools/packs/oss-cad)")
    parser.add_argument("--work-dir", type=Path, default=None, help="Temporary unpack directory on large filesystem")
    parser.add_argument("--extra-tools", default="", help="Comma-separated extra tool names to preserve")
    args = parser.parse_args()

    extra_tools = {t.strip() for t in args.extra_tools.split(",") if t.strip()}
    tmp_unpack: Path | None = None
    try:
        if args.archive is not None:
            if not args.archive.is_file():
                print(f"error: archive not found: {args.archive}", file=sys.stderr)
                return 1
            work_base = args.work_dir if args.work_dir is not None else args.dest.parent / ".oss-cad-unpack"
            tmp_unpack = work_base
            if tmp_unpack.exists():
                shutil.rmtree(tmp_unpack)
            tmp_unpack.mkdir(parents=True, exist_ok=True)
            print(f"==> Extracting {args.archive.name} into {tmp_unpack}...", flush=True)
            subprocess.run(["tar", "-xf", str(args.archive), "-C", str(tmp_unpack)], check=True)
            src_root = find_oss_cad_root(tmp_unpack)
        else:
            src_root = find_oss_cad_root(args.unpacked_dir)

        summary = extract_pack(src_root, args.dest, extra_tools)
        print(json.dumps(summary, indent=2))
        return 0
    finally:
        if tmp_unpack is not None and tmp_unpack.exists():
            shutil.rmtree(tmp_unpack, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
