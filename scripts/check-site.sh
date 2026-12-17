#!/usr/bin/env bash
# Static checks on the landing page source (site/). Run from anywhere.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { echo "CHECK FAILED: $*" >&2; exit 1; }
has() { grep -Eqi -- "$1" "$2" || fail "$2: expected /$1/"; }
hasnt() { ! grep -Eqi -- "$1" "$2" || fail "$2: unexpected /$1/"; }

HTML=site/index.html CSS=site/style.css JS=site/main.js
for f in "$HTML" "$CSS" "$JS" site/fonts/font_1.ttf site/fonts/font_2.ttf; do
  [ -s "$f" ] || fail "$f missing"
done

# Keep Godot from importing/exporting the site (it lives inside the project folder).
[ -e site/.gdignore ] || fail "site/.gdignore missing"
[ -z "$(ls site/fonts/*.import 2>/dev/null)" ] || fail "site/fonts has Godot .import files"

# AC6 title and blurb
has '<h1>Seaquest</h1>' "$HTML"
has 'class="blurb"' "$HTML"
# AC7 frame sizing
has 'max-width: 960px' "$CSS"
has 'aspect-ratio: 16 / 9' "$CSS"
# AC8 only the poster is referenced before Play: no game/ URL in the markup or CSS
hasnt 'game/' "$HTML"
hasnt 'game/' "$CSS"
# AC9-AC11 states
has 'role="progressbar"' "$HTML"
has 'role="alert"' "$HTML"
has '<noscript>' "$HTML"
has "support WebGL" "$JS"
# AC12, AC13
has 'preventDefault' "$JS"
has 'ArrowUp' "$JS"
has '\.focus\(' "$JS"
# AC14
has 'Arrow keys or W/A/S/D to move, Space to fire\.' "$HTML"
# AC15
has 'https://github.com/linkrjr/seaquest-godot/releases/latest' "$HTML"
has 'href="https://github.com/linkrjr/seaquest-godot"' "$HTML"
# AC16
for img in screenshot screen1 screen2 screen3; do
  has "images/$img\.png" "$HTML"
  [ -s "images/$img.png" ] || fail "images/$img.png missing"
done
# AC17
has 'Best played with a keyboard' "$HTML"
has '@media \(hover: none\) and \(pointer: coarse\)' "$CSS"
# AC18
hasnt 'fullscreen|requestFullscreen' "$HTML"
hasnt 'fullscreen|requestFullscreen' "$JS"
# No CDNs, no root-absolute URLs
hasnt '(src|href)="//' "$HTML"
hasnt '(src|href)="/[^/]' "$HTML"
hasnt 'https?://[^"]*(cdn|googleapis|unpkg|jsdelivr)' "$HTML"
hasnt 'url\(["'"'"']?(https?:|/)' "$CSS"
node_ok=1
command -v bun >/dev/null 2>&1 && { bun build "$JS" --outfile /dev/null >/dev/null 2>&1 || node_ok=0; }
[ "$node_ok" = 1 ] || fail "$JS does not parse"

echo "landing page static checks passed"
