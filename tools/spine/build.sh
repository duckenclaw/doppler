#!/usr/bin/env bash
# Rebuild the Doppler Spine character end to end:
#   parts sheet -> styled part PNGs -> skeleton JSON -> .spine project ->
#   runtime export (json + atlas) -> preview GIFs.
# Needs python3 (Pillow, numpy, scipy) and Spine 4.3 with a CLI-capable licence.
set -euo pipefail
cd "$(dirname "$0")/../.."
SPINE="${SPINE:-/Applications/Spine.app/Contents/MacOS/Spine}"
ART=art/spine/doppler
run() { perl -e 'alarm 600; exec @ARGV' "$@" 2>&1 | grep -E "Complete|ERROR|WARNING" || true; }

python3 tools/spine/build_parts.py >/dev/null
python3 tools/spine/build_skeleton.py
rm -f "$ART/doppler.spine" "$ART"/preview/*.gif
run "$SPINE" -i "$ART/doppler.json" -o "$ART/doppler.spine" -r
run "$SPINE" -i "$ART/doppler.spine" -o "$ART/export" -e json+pack
run "$SPINE" -i "$ART/doppler.spine" -o "$ART/preview" -e tools/spine/export_gif.json
ls "$ART/export" "$ART/preview"
