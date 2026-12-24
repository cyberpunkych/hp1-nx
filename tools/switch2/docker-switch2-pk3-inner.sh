#!/usr/bin/env bash
# Runs inside ounce-devkit. Packs SurrealEngine.pk3 with host zipdir.
# Does not execute ARM64 binaries.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH2_PK3_BUILD:-build-switch2-pk3}"
cd "$ROOT"

# Container git often runs as a different uid than the bind-mounted tree.
git config --global --add safe.directory "$ROOT"
git config --global --add safe.directory "$ROOT/src/engine"
if git_common="$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null)"; then
	git config --global --add safe.directory "$git_common"
fi

source /opt/devkitpro/switch2vars.sh
bash tools/apply_patches.sh
aarch64-none-elf-cmake -S src/engine -B "$BUILD_NAME" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_NAME" --target zipdir_host Resources -j"$(nproc)"

echo "=== host zipdir ELF machine ==="
python3 - "$BUILD_NAME/host-tools/zipdir" <<'PY'
import struct, sys
path = sys.argv[1]
data = open(path, "rb").read(20)
if data[:4] != b"\x7fELF":
    raise SystemExit(f"{path} is not ELF")
machine = struct.unpack_from("<H", data, 18)[0]
print(f"{path} e_machine={machine} (62=x86_64, 183=aarch64)")
if machine != 62:
    raise SystemExit(f"refusing non-x86_64 host zipdir e_machine={machine}")
PY
if [ -e "$BUILD_NAME/zipdir.elf" ] || [ -e "$BUILD_NAME/zipdir" ]; then
	echo "unexpected target zipdir binary in $BUILD_NAME" >&2
	ls -l "$BUILD_NAME/zipdir" "$BUILD_NAME/zipdir.elf" 2>/dev/null || true
	exit 1
fi

echo "=== ninja pk3 command ==="
ninja -C "$BUILD_NAME" -t commands SurrealEngine.pk3

echo "=== pk3 members ==="
python3 - "$BUILD_NAME/SurrealEngine.pk3" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
names = [i.filename for i in z.infolist() if not i.is_dir()]
print("members", len(names))
print("testzip", z.testzip())
for n in names[:8]:
    print(" ", n)
PY
