#!/usr/bin/env bash
# Runs inside devkitpro/devkita64. Cross-compile Flipendo for original Switch.
# Does not execute AArch64 binaries. Does not pack game files.
set -euo pipefail

ROOT="$(pwd)"
BUILD_NAME="${SWITCH_BUILD:-build-switch}"
DIAG="${FLIPENDO_SWITCH2_DIAG:-ON}"

git config --global --add safe.directory "$ROOT"
git config --global --add safe.directory "$ROOT/src/engine"
if git_common="$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null)"; then
	git config --global --add safe.directory "$git_common"
fi

source /opt/devkitpro/switchvars.sh
bash tools/apply_patches.sh --reset
bash tools/switch/apply-switch1-overlay.sh

if [ ! -f "$ROOT/third_party/turbo-switch-vulkan/lib/libvulkan.a" ]; then
	echo "build-switch: missing third_party/turbo-switch-vulkan/lib/libvulkan.a" >&2
	exit 1
fi

cmake_args=(
	-S src/engine
	-B "$BUILD_NAME"
	-G Ninja
	-DCMAKE_BUILD_TYPE=Release
	-DFLIPENDO_SWITCH1=ON
	-DFLIPENDO_SWITCH2_DIAG="$DIAG"
)

aarch64-none-elf-cmake "${cmake_args[@]}"
cmake --build "$BUILD_NAME" --target SurrealEngine -j"$(nproc)"

if [ ! -f "$BUILD_NAME/SurrealEngine.elf" ]; then
	echo "build-switch: missing $BUILD_NAME/SurrealEngine.elf" >&2
	exit 1
fi
if [ ! -f "$BUILD_NAME/SurrealEngine.pk3" ]; then
	echo "build-switch: missing $BUILD_NAME/SurrealEngine.pk3" >&2
	exit 1
fi

echo "build-switch: linked $BUILD_NAME/SurrealEngine.elf"
