#!/usr/bin/env bash
# Build SurrealEngine zipdir as a native Linux host tool.
# Usage: tools/switch2/build-host-zipdir.sh [build-dir]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD="${1:-$ROOT/build-host-zipdir}"
ENGINE="$ROOT/src/engine"

if [ ! -f "$ENGINE/Tools/Zipdir/Zipdir.cpp" ]; then
	echo "build-host-zipdir: src/engine submodule missing" >&2
	exit 1
fi

# zipdir sources live in the patched submodule working tree; contents match the pin.
cmake -S "$ROOT/src/cmake/host-zipdir" -B "$BUILD" -G Ninja \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_TOOLCHAIN_FILE= \
	-DCMAKE_C_COMPILER=/usr/bin/gcc \
	-DCMAKE_CXX_COMPILER=/usr/bin/g++ \
	-DENGINE_DIR="$ENGINE"
cmake --build "$BUILD" --target zipdir

"$ROOT/tools/switch2/require-host-zipdir.sh" "$BUILD/zipdir"
echo "build-host-zipdir: $BUILD/zipdir"
