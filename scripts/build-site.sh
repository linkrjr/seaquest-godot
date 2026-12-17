#!/usr/bin/env bash
# Exports the Godot Web preset and assembles the Pages site into build/site/.
# Run from anywhere; uses $GODOT_BIN (default: godot).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT_BIN="${GODOT_BIN:-godot}"

rm -rf build/web build/site
mkdir -p build/web build/site/game build/site/images

# Import resources, then export. Any failure stops the script (set -e).
"$GODOT_BIN" --headless --path "$ROOT" --import
"$GODOT_BIN" --headless --path "$ROOT" --export-release "Web" "$ROOT/build/web/index.html"

test -f build/web/index.html || { echo "Web export did not produce build/web/index.html" >&2; exit 1; }

cp -R site/. build/site/
cp -R build/web/. build/site/game/
cp images/*.png build/site/images/

echo "Site assembled in build/site/"
