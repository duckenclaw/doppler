#!/usr/bin/env bash
# Rebuild a Spine character end to end:
#   parts sheet -> styled part PNGs -> skeleton JSON -> .spine project ->
#   runtime export (json + atlas) -> preview GIFs.
# Usage: tools/spine/build.sh [<character>|all]   (default: all = every tools/spine/*_parts.py)
# Needs python3 (Pillow, numpy, scipy) and Spine 4.3 with a CLI-capable licence.
set -euo pipefail
cd "$(dirname "$0")/../.."
SPINE="${SPINE:-/Applications/Spine.app/Contents/MacOS/Spine}"
run() { perl -e 'alarm 900; exec @ARGV' "$@" 2>&1 | grep -E "Complete|ERROR|WARNING" || true; }

build() {
  local c="$1" art="$PWD/art/spine/$1"   # absolute: Spine resolves -o relative to the project
  echo "== $c"
  python3 "tools/spine/${c}_parts.py" >/dev/null
  python3 "tools/spine/${c}_rig.py"
  rm -f "$art/$c.spine" "$art"/preview/*.gif
  run "$SPINE" -i "$art/$c.json" -o "$art/$c.spine" -r
  run "$SPINE" -i "$art/$c.spine" -o "$art/export" -e json+pack
  run "$SPINE" -i "$art/$c.spine" -o "$art/preview" --set "skeleton=$c" -e "$PWD/tools/spine/export_gif.json"
  # Only export/ is runtime data; keep Godot from importing sources and previews.
  for d in images preview source; do if [ -d "$art/$d" ]; then touch "$art/$d/.gdignore"; fi; done
}

case "${1:-all}" in
  all) for p in tools/spine/*_parts.py; do c=$(basename "$p" _parts.py); build "$c"; done ;;
  *) build "$1" ;;
esac
