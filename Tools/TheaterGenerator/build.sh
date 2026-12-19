#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h}/../.."
DEST="$ROOT/GranCine/Resources/Theater"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

: "${ROOM_TEXTURE:=4096}"
: "${SEAT_TEXTURE:=1024}"
: "${BAKE_SAMPLES:=128}"
export ROOM_TEXTURE SEAT_TEXTURE BAKE_SAMPLES

blender -b --factory-startup --python "${0:A:h}/generate_theater.py" -- "$WORK" >"$WORK/blender.log" 2>&1 || {
  tail -40 "$WORK/blender.log"
  exit 1
}

mkdir -p "$DEST"
cp "$WORK/Room.usdz" "$WORK/Seat.usdz" "$WORK/layout.json" "$DEST/"
sips -s format jpeg -s formatOptions 88 "$WORK/room_bake.png" --out "$DEST/room_bake.jpg" >/dev/null
sips -s format jpeg -s formatOptions 90 "$WORK/seat_bake.png" --out "$DEST/seat_bake.jpg" >/dev/null
ls -lh "$DEST"
