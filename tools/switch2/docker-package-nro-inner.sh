#!/usr/bin/env bash
# Runs inside ounce-devkit. Convert the linked SurrealEngine.elf to NRO.
# Does not execute AArch64 binaries. Uses original engine Resources only.
set -euo pipefail

ROOT="$(pwd)"
BUILD="${SWITCH2_BUILD:-$ROOT/build-switch2}"
DEPLOY="${SWITCH2_DEPLOY:-$ROOT/dist/switch2}"
ELF="$BUILD/SurrealEngine.elf"
PK3="$BUILD/SurrealEngine.pk3"
STAGE="$BUILD/nro-stage"
ROMFS="$STAGE/romfs"

source /opt/devkitpro/switch2vars.sh

ICON="$ROOT/tools/switch2/release-art/nro-icon.jpg"
SPLASH="$ROOT/tools/switch2/release-art/copyright-splash.bmp"

for tool in elf2nro nacptool aarch64-none-elf-strip; do
	command -v "$tool" >/dev/null || {
		echo "package-nro: missing $tool" >&2
		exit 1
	}
done

if [ ! -f "$ELF" ]; then
	echo "package-nro: missing $ELF — build SurrealEngine first" >&2
	exit 1
fi

if [ ! -f "$PK3" ]; then
	echo "package-nro: missing $PK3 — pack SurrealEngine.pk3 with host zipdir first" >&2
	exit 1
fi
if [ ! -f "$ICON" ]; then
	echo "package-nro: missing $ICON" >&2
	exit 1
fi
if [ ! -f "$SPLASH" ]; then
	echo "package-nro: missing $SPLASH" >&2
	exit 1
fi

# Refuse to package if the pk3 is not a zip of original engine Resources.
python3 - "$PK3" "$ROOT/src/engine/Resources" <<'PY'
import os, sys, zipfile
from pathlib import Path
pk3, resources = Path(sys.argv[1]), Path(sys.argv[2])
expected = set()
for dirpath, dirnames, filenames in os.walk(resources):
    for name in filenames:
        expected.add((Path(dirpath) / name).relative_to(resources).as_posix())
with zipfile.ZipFile(pk3) as zf:
    packed = {i.filename for i in zf.infolist() if not i.is_dir()}
if packed != expected:
    raise SystemExit(f"pk3 member mismatch missing={sorted(expected-packed)} extra={sorted(packed-expected)}")
print(f"pk3 members={len(packed)}")
PY

rm -rf "$STAGE"
mkdir -p "$STAGE" "$ROMFS/fonts" "$DEPLOY/fonts"

cp "$ELF" "$STAGE/SurrealEngine.elf"
aarch64-none-elf-strip -s "$STAGE/SurrealEngine.elf"

NACP_TITLE="${SWITCH2_NACP_TITLE:-Harry Potter}"
NRO_NAME="${SWITCH2_NRO_NAME:-Flipendo-Switch2.nro}"
nacptool --create "$NACP_TITLE" "cyberpunkych" "1.11" "$STAGE/SurrealEngine.nacp"

# Original SurrealEngine UI fonts. No HP1/HP2 game files.
cp "$ROOT/src/engine/Resources/noto/NotoSans-Regular.ttf" "$ROMFS/fonts/"
cp "$ROOT/src/engine/Resources/noto/NotoSansArmenian-Regular.ttf" "$ROMFS/fonts/"
cp "$ROOT/src/engine/Resources/noto/NotoSansGeorgian-Regular.ttf" "$ROMFS/fonts/"
cp "$ROOT/src/engine/Resources/noto/OFL.txt" "$ROMFS/fonts/"
cp "$PK3" "$ROMFS/SurrealEngine.pk3"
cp "$SPLASH" "$ROMFS/copyright-splash.bmp"

elf2nro "$STAGE/SurrealEngine.elf" "$STAGE/$NRO_NAME" \
	--icon="$ICON" \
	--nacp="$STAGE/SurrealEngine.nacp" \
	--romfsdir="$ROMFS"

python3 - "$STAGE/$NRO_NAME" <<'PY'
import sys
from pathlib import Path
data = Path(sys.argv[1]).read_bytes()
if data[0x10:0x14] != b"NRO0":
    raise SystemExit(f"not an NRO: magic={data[0x10:0x14]!r}")
print(f"NRO0 ok size={len(data)}")
PY

cp -f "$STAGE/$NRO_NAME" "$DEPLOY/$NRO_NAME"
cp -f "$PK3" "$DEPLOY/SurrealEngine.pk3"
cp -f "$ROMFS/fonts/NotoSans-Regular.ttf" "$DEPLOY/fonts/"
cp -f "$ROMFS/fonts/NotoSansArmenian-Regular.ttf" "$DEPLOY/fonts/"
cp -f "$ROMFS/fonts/NotoSansGeorgian-Regular.ttf" "$DEPLOY/fonts/"
cp -f "$ROMFS/fonts/OFL.txt" "$DEPLOY/fonts/"

(
	cd "$DEPLOY"
	sha256sum "$NRO_NAME" SurrealEngine.pk3 fonts/NotoSans-Regular.ttf \
		fonts/NotoSansArmenian-Regular.ttf fonts/NotoSansGeorgian-Regular.ttf \
		> SHA256SUMS
)

nro_sha="$(sha256sum "$DEPLOY/$NRO_NAME" | awk '{print $1}')"
nro_size="$(stat -c %s "$DEPLOY/$NRO_NAME")"
pk3_sha="$(sha256sum "$DEPLOY/SurrealEngine.pk3" | awk '{print $1}')"
pk3_size="$(stat -c %s "$DEPLOY/SurrealEngine.pk3")"

cat > "$DEPLOY/MANIFEST.txt" <<EOF
Flipendo Switch 2 deploy package
Generated: $(TZ=Europe/Moscow date -Iseconds)
NRO: $NRO_NAME
NRO SHA-256: $nro_sha
NRO size: $nro_size bytes
PK3: SurrealEngine.pk3
PK3 SHA-256: $pk3_sha
PK3 size: $pk3_size bytes
Resources: original SurrealEngine.pk3, Noto fonts, and the original copyright splash; no HP1/HP2 game files
Icon: tools/switch2/release-art/nro-icon.jpg
Native TTF: Noto copied into romfs and deploy/fonts; DejaVu is not bundled
EOF

echo "package-nro: $DEPLOY/$NRO_NAME"
echo "  size $nro_size"
echo "  sha256 $nro_sha"
ls -la "$DEPLOY" "$DEPLOY/fonts"
cat "$DEPLOY/SHA256SUMS"
