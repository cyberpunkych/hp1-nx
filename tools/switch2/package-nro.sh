#!/usr/bin/env bash
# Package the linked Switch 2 SurrealEngine.elf as an NRO plus host-zipdir pk3.
# Does not run ARM64 binaries. Does not rebuild ounce-devkit. No game data.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH2_BUILD:-build-switch2}"
IMAGE="${OUNCE_DEVKIT_IMAGE:-ounce-devkit:latest}"
LOG="$ROOT/${BUILD_NAME}-nro.console.log"
DEPLOY="$ROOT/dist/switch2"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
	echo "package-nro: docker image $IMAGE not found" >&2
	exit 1
fi

if [ ! -f "$ROOT/$BUILD_NAME/SurrealEngine.elf" ]; then
	echo "package-nro: missing $ROOT/$BUILD_NAME/SurrealEngine.elf" >&2
	exit 1
fi

# Ensure pk3 exists and was packed by the host zipdir.
if [ ! -f "$ROOT/$BUILD_NAME/SurrealEngine.pk3" ]; then
	if [ -x "$ROOT/$BUILD_NAME/host-tools/zipdir" ]; then
		"$ROOT/tools/switch2/require-host-zipdir.sh" "$ROOT/$BUILD_NAME/host-tools/zipdir"
		"$ROOT/$BUILD_NAME/host-tools/zipdir" "$ROOT/$BUILD_NAME/SurrealEngine.pk3" "$ROOT/src/engine/Resources"
	else
		echo "package-nro: missing SurrealEngine.pk3 and host zipdir" >&2
		exit 1
	fi
fi

if [ -f "$ROOT/$BUILD_NAME/host-tools/zipdir" ]; then
	"$ROOT/tools/switch2/require-host-zipdir.sh" "$ROOT/$BUILD_NAME/host-tools/zipdir"
fi

MAIN_GIT="$(git -C "$ROOT" rev-parse --git-common-dir)"
MAIN_GIT="$(cd "$ROOT" && cd "$MAIN_GIT" && pwd)"

docker run --rm \
	-e SWITCH2_BUILD="$ROOT/$BUILD_NAME" \
	-e SWITCH2_DEPLOY="$DEPLOY" \
	-e SWITCH2_NRO_NAME="${SWITCH2_NRO_NAME:-Flipendo-Switch2.nro}" \
	-e SWITCH2_NACP_TITLE="${SWITCH2_NACP_TITLE:-Flipendo}" \
	-v "$ROOT:$ROOT" \
	-v "$MAIN_GIT:$MAIN_GIT" \
	-w "$ROOT" \
	"$IMAGE" \
	bash tools/switch2/docker-package-nro-inner.sh | tee "$LOG"

# Docker may write as root; keep packaging output owned by the invoking user when possible.
if [ "$(id -u)" -ne 0 ]; then
	if [ -d "$DEPLOY" ]; then
		docker run --rm -v "$DEPLOY:$DEPLOY" "$IMAGE" chown -R "$(id -u):$(id -g)" "$DEPLOY" || true
	fi
	if [ -d "$ROOT/$BUILD_NAME/nro-stage" ]; then
		docker run --rm -v "$ROOT/$BUILD_NAME/nro-stage:$ROOT/$BUILD_NAME/nro-stage" "$IMAGE" chown -R "$(id -u):$(id -g)" "$ROOT/$BUILD_NAME/nro-stage" || true
	fi
fi

python3 - "$DEPLOY/${SWITCH2_NRO_NAME:-Flipendo-Switch2.nro}" <<'PY'
import hashlib, sys
from pathlib import Path
p = Path(sys.argv[1])
data = p.read_bytes()
if data[0x10:0x14] != b"NRO0":
    raise SystemExit("package-nro: output is not NRO0")
print(f"package-nro: {p}")
print(f"  bytes {p.stat().st_size}")
print(f"  sha256 {hashlib.sha256(data).hexdigest()}")
PY
