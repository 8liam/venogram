#!/bin/sh
# Usage: scripts/check-open.sh   Opens the glass for 3 seconds and reads the app's log. For CI: it does not wait until nobody uses the Mac.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); work=$(mktemp -d /tmp/venogram-open.XXXXXX); trap 'rm -rf "$work"' EXIT
cp -R "$root/build/Venogram.app" "$work/"
defaults write dev.venogram.app welcomed -bool YES
open -g -n --stderr "$work/err" "$work/Venogram.app" --args --quiet --at 500 400 --seconds 3 --log "$work/log"
i=0; while [ ! -s "$work/log" ] && [ $i -lt 200 ]; do sleep 0.1; i=$((i+1)); done
defaults delete dev.venogram.app
[ -s "$work/log" ] || { echo "FAIL the app wrote no log"; cat "$work/err"; exit 1; }
sw_vers -productVersion; tr ' ' '\n' < "$work/log" | grep -E '^(opens|intervals|glass|filters|frame_ms_p50|frame_ms_p99|screen|ax|listen)=' || true
grep -q 'screen=false ax=false listen=false' "$work/log" && echo "PASS it opened without a permission"
