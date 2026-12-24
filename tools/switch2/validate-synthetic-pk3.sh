#!/usr/bin/env bash
# Build host zipdir and pack testdata/synthetic-pk3. No game files.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD="${ZIPDIR_BUILD:-$ROOT/build-host-zipdir}"
OUT_DIR="${PK3_OUT_DIR:-$ROOT/build-host-zipdir}"
RESOURCES="$ROOT/testdata/synthetic-pk3"
PK3="$OUT_DIR/synthetic.pk3"

"$ROOT/tools/switch2/build-host-zipdir.sh" "$BUILD"
"$ROOT/tools/switch2/require-host-zipdir.sh" "$BUILD/zipdir"

python3 "$ROOT/tools/switch2/validate-synthetic-pk3.py" \
	--zipdir "$BUILD/zipdir" \
	--resources "$RESOURCES" \
	--output "$PK3"
