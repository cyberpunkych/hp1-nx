#!/usr/bin/env bash
# Package the linked original-Switch SurrealEngine.elf as an NRO plus host-zipdir pk3.
# Does not run ARM64 binaries. No game data.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH_BUILD:-build-switch}"
IMAGE="${DEVKITA64_IMAGE:-devkitpro/devkita64:20260219}"
LOG="$ROOT/${BUILD_NAME}-nro.console.log"
DEPLOY="$ROOT/dist/switch"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
	echo "package-nro: docker image $IMAGE not found" >&2
	exit 1
fi

if [ ! -f "$ROOT/$BUILD_NAME/SurrealEngine.elf" ]; then
	echo "package-nro: missing $ROOT/$BUILD_NAME/SurrealEngine.elf" >&2
	exit 1
fi

if [ ! -f "$ROOT/$BUILD_NAME/SurrealEngine.pk3" ]; then
	if [ -x "$ROOT/$BUILD_NAME/host-tools/zipdir" ]; then
		"$ROOT/tools/switch2/require-host-zipdir.sh" "$ROOT/$BUILD_NAME/host-tools/zipdir"
		"$ROOT/$BUILD_NAME/host-tools/zipdir" "$ROOT/$BUILD_NAME/SurrealEngine.pk3" "$ROOT/src/engine/Resources"
	else
		echo "package-nro: missing SurrealEngine.pk3 and host zipdir" >&2
		exit 1
	fi
fi

docker run --rm \
	-e SWITCH_BUILD="$ROOT/$BUILD_NAME" \
	-e SWITCH_DEPLOY="$DEPLOY" \
	-e SWITCH_NRO_NAME="${SWITCH_NRO_NAME:-Flipendo-Switch.nro}" \
	-e SWITCH_NACP_TITLE="${SWITCH_NACP_TITLE:-Harry Potter}" \
	-v "$ROOT:$ROOT" \
	-w "$ROOT" \
	"$IMAGE" \
	bash tools/switch/docker-package-nro-inner.sh | tee "$LOG"

if [ "$(id -u)" -ne 0 ]; then
	if [ -d "$DEPLOY" ]; then
		docker run --rm -v "$DEPLOY:$DEPLOY" "$IMAGE" chown -R "$(id -u):$(id -g)" "$DEPLOY" || true
	fi
	if [ -d "$ROOT/$BUILD_NAME/nro-stage" ]; then
		docker run --rm -v "$ROOT/$BUILD_NAME/nro-stage:$ROOT/$BUILD_NAME/nro-stage" "$IMAGE" chown -R "$(id -u):$(id -g)" "$ROOT/$BUILD_NAME/nro-stage" || true
	fi
fi

python3 - "$DEPLOY/${SWITCH_NRO_NAME:-Flipendo-Switch.nro}" <<'PY'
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
