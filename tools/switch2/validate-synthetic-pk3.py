#!/usr/bin/env python3
"""Pack a synthetic resource tree with host zipdir and verify archive contents.

zipdir stores miniz timestamps from pack time, so the .pk3 bytes are not
reproducible. Validation compares member names and uncompressed payloads.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import subprocess
import sys
import zipfile
from pathlib import Path


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def source_files(root: Path) -> dict[str, bytes]:
    files: dict[str, bytes] = {}
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames.sort()
        for name in sorted(filenames):
            path = Path(dirpath) / name
            rel = path.relative_to(root).as_posix()
            files[rel] = path.read_bytes()
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--zipdir", required=True, type=Path)
    parser.add_argument("--resources", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    zipdir = args.zipdir.resolve()
    resources = args.resources.resolve()
    output = args.output.resolve()

    if not zipdir.is_file():
        print(f"zipdir not found: {zipdir}", file=sys.stderr)
        return 1
    if not resources.is_dir():
        print(f"resources dir not found: {resources}", file=sys.stderr)
        return 1

    expected = source_files(resources)
    if not expected:
        print(f"no files under {resources}", file=sys.stderr)
        return 1

    output.parent.mkdir(parents=True, exist_ok=True)
    if output.exists():
        output.unlink()

    proc = subprocess.run(
        [str(zipdir), str(output), str(resources)],
        check=False,
        capture_output=True,
        text=True,
    )
    sys.stdout.write(proc.stdout)
    sys.stderr.write(proc.stderr)
    if proc.returncode != 0:
        print(f"zipdir failed with exit {proc.returncode}", file=sys.stderr)
        return proc.returncode or 1
    if not output.is_file():
        print(f"zipdir did not write {output}", file=sys.stderr)
        return 1

    with zipfile.ZipFile(output, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            print(f"corrupt zip member: {bad}", file=sys.stderr)
            return 1
        names = [info.filename for info in zf.infolist() if not info.is_dir()]
        packed = {name: zf.read(name) for name in names}

    missing = sorted(set(expected) - set(packed))
    extra = sorted(set(packed) - set(expected))
    mismatch = sorted(
        name for name in expected.keys() & packed.keys() if packed[name] != expected[name]
    )
    if missing or extra or mismatch:
        if missing:
            print("missing members:", ", ".join(missing), file=sys.stderr)
        if extra:
            print("extra members:", ", ".join(extra), file=sys.stderr)
        if mismatch:
            print("payload mismatch:", ", ".join(mismatch), file=sys.stderr)
        return 1

    print(f"pk3: {output}")
    print(f"pk3-bytes: {output.stat().st_size}")
    print(f"pk3-sha256: {hashlib.sha256(output.read_bytes()).hexdigest()}")
    print(f"members: {len(packed)}")
    for name in sorted(packed):
        print(f"  {name} sha256={sha256_bytes(packed[name])} bytes={len(packed[name])}")
    print("validate-synthetic-pk3: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
