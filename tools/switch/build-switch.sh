#!/usr/bin/env bash
# Cross-compile Flipendo for original Nintendo Switch and package Flipendo-Switch.nro.
# Requires Docker image devkitpro/devkita64. Does not touch the Switch 2 release tree.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_NAME="${SWITCH_BUILD:-build-switch}"
IMAGE="${DEVKITA64_IMAGE:-devkitpro/devkita64:20260219}"
LOG="$ROOT/${BUILD_NAME}.console.log"
DIAG="${FLIPENDO_SWITCH2_DIAG:-ON}"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
	echo "build-switch: docker image $IMAGE not found" >&2
	exit 1
fi

if [ ! -f "$ROOT/src/engine/CMakeLists.txt" ]; then
	git -C "$ROOT" submodule update --init src/engine
fi

if [ ! -f "$ROOT/third_party/turbo-switch-vulkan/lib/libvulkan.a" ]; then
	echo "build-switch: missing $ROOT/third_party/turbo-switch-vulkan/lib/libvulkan.a" >&2
	exit 1
fi

docker run --rm \
	--user "$(id -u):$(id -g)" \
	-e HOME=/tmp \
	-e SWITCH_BUILD="$BUILD_NAME" \
	-e FLIPENDO_SWITCH2_DIAG="$DIAG" \
	-v "$ROOT:$ROOT" \
	-w "$ROOT" \
	"$IMAGE" \
	bash tools/switch/docker-switch-build-inner.sh | tee "$LOG"

SWITCH_BUILD="$BUILD_NAME" bash "$ROOT/tools/switch/package-nro.sh"
echo "build-switch: packaged dist/switch/Flipendo-Switch.nro"
