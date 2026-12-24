#!/usr/bin/env bash
# Cross-compile Flipendo for Switch 2 and package Flipendo-Switch2.nro.
# Requires Docker image ounce-devkit:latest. Does not ship SDK credentials.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH2_BUILD:-build-switch2}"
IMAGE="${OUNCE_DEVKIT_IMAGE:-ounce-devkit:latest}"
LOG="$ROOT/${BUILD_NAME}.console.log"
DIAG="${FLIPENDO_SWITCH2_DIAG:-ON}"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
	echo "build-switch2: docker image $IMAGE not found" >&2
	exit 1
fi

if [ ! -f "$ROOT/src/engine/CMakeLists.txt" ]; then
	git -C "$ROOT" submodule update --init src/engine
fi

MAIN_GIT="$(git -C "$ROOT" rev-parse --git-common-dir)"
MAIN_GIT="$(cd "$ROOT" && cd "$MAIN_GIT" && pwd)"

docker run --rm \
	--user "$(id -u):$(id -g)" \
	-e HOME=/tmp \
	-e SWITCH2_BUILD="$BUILD_NAME" \
	-e FLIPENDO_SWITCH2_DIAG="$DIAG" \
	-v "$ROOT:$ROOT" \
	-v "$MAIN_GIT:$MAIN_GIT" \
	-w "$ROOT" \
	"$IMAGE" \
	bash tools/switch2/docker-switch2-build-inner.sh | tee "$LOG"

SWITCH2_BUILD="$BUILD_NAME" bash "$ROOT/tools/switch2/package-nro.sh"
echo "build-switch2: packaged dist/switch2/Flipendo-Switch2.nro"
echo "build-switch2: a rebuild will not necessarily match a published NRO hash"
