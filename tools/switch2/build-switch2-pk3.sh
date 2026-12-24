#!/usr/bin/env bash
# Cross-configure Flipendo for Switch 2 and pack SurrealEngine.pk3 with host zipdir.
# Builds the Resources target only. Does not run ARM64 binaries.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH2_PK3_BUILD:-build-switch2-pk3}"
IMAGE="${OUNCE_DEVKIT_IMAGE:-ounce-devkit:latest}"
LOG="$ROOT/${BUILD_NAME}.console.log"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
	echo "build-switch2-pk3: docker image $IMAGE not found" >&2
	exit 1
fi

# Worktree gitdirs are absolute/relative paths into the main Flipendo .git.
# Bind-mount those host paths unchanged. Do not mount sibling working trees.
# Do not rebuild or prune the shared image.
MAIN_GIT="$(git -C "$ROOT" rev-parse --git-common-dir)"
MAIN_GIT="$(cd "$ROOT" && cd "$MAIN_GIT" && pwd)"
docker run --rm \
	--user "$(id -u):$(id -g)" \
	-e HOME=/tmp \
	-e SWITCH2_PK3_BUILD="$BUILD_NAME" \
	-v "$ROOT:$ROOT" \
	-v "$MAIN_GIT:$MAIN_GIT" \
	-w "$ROOT" \
	"$IMAGE" \
	bash tools/switch2/docker-switch2-pk3-inner.sh | tee "$LOG"

HOST_ZIPDIR="$ROOT/$BUILD_NAME/host-tools/zipdir"
PK3="$ROOT/$BUILD_NAME/SurrealEngine.pk3"
"$ROOT/tools/switch2/require-host-zipdir.sh" "$HOST_ZIPDIR"

if [ -e "$ROOT/$BUILD_NAME/zipdir.elf" ]; then
	echo "build-switch2-pk3: zipdir.elf was produced; packaging tools must stay on the host" >&2
	exit 1
fi

if grep -F 'zipdir.elf' "$LOG" >/dev/null; then
	echo "build-switch2-pk3: log mentions zipdir.elf" >&2
	exit 1
fi

python3 - "$PK3" "$ROOT/src/engine/Resources" <<'PY'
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
    missing = sorted(set(expected) - set(packed))
    extra = sorted(set(packed) - set(expected))
    raise SystemExit(f"member mismatch missing={missing} extra={extra}")
for name, data in expected.items():
    if packed[name] != data:
        raise SystemExit(f"payload mismatch {name}")
print(f"SurrealEngine.pk3 members={len(packed)} bytes={pk3.stat().st_size}")
print(f"SurrealEngine.pk3 sha256={hashlib.sha256(pk3.read_bytes()).hexdigest()}")
print("engine Resources round-trip: ok")
PY

echo "build-switch2-pk3: ok"
echo "  host zipdir: $HOST_ZIPDIR"
echo "  pk3: $PK3"
sha256sum "$HOST_ZIPDIR" "$PK3"
