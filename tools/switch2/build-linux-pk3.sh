#!/usr/bin/env bash
# Native Linux configure of the engine tree and pack SurrealEngine.pk3.
# Used to confirm the zipdir CMake change still works when not cross-compiling.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD="${LINUX_PK3_BUILD:-$ROOT/build-linux-pk3}"

bash "$ROOT/tools/apply_patches.sh"
cmake -S "$ROOT/src/engine" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD" --target zipdir Resources -j"$(nproc)"
"$ROOT/tools/switch2/require-host-zipdir.sh" "$BUILD/zipdir"

echo "=== ninja pk3 command ==="
ninja -C "$BUILD" -t commands SurrealEngine.pk3

python3 - "$BUILD/SurrealEngine.pk3" "$ROOT/src/engine/Resources" <<'PY'
import hashlib, os, sys, zipfile
from pathlib import Path
pk3, resources = Path(sys.argv[1]), Path(sys.argv[2])
expected = {}
for dirpath, dirnames, filenames in os.walk(resources):
    for name in filenames:
        path = Path(dirpath) / name
        expected[path.relative_to(resources).as_posix()] = path.read_bytes()
with zipfile.ZipFile(pk3) as zf:
    bad = zf.testzip()
    if bad:
        raise SystemExit(f"corrupt member {bad}")
    packed = {i.filename: zf.read(i.filename) for i in zf.infolist() if not i.is_dir()}
if packed.keys() != expected.keys():
    raise SystemExit("member mismatch")
for name, data in expected.items():
    if packed[name] != data:
        raise SystemExit(f"payload mismatch {name}")
print(f"SurrealEngine.pk3 members={len(packed)} bytes={pk3.stat().st_size}")
print(f"SurrealEngine.pk3 sha256={hashlib.sha256(pk3.read_bytes()).hexdigest()}")
print("linux Resources round-trip: ok")
PY
