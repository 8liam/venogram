#!/bin/sh
# EXTRA=mark draws a magenta marker for the external capture check.
# Usage: BLOOD=path/to/blood spikes/lens/run.sh MODE SECONDS GLASS [SHOT.png [DELAY [RECT]]]
#   MODE orbit moves the lens on a synthetic path and leaves the real cursor alone. follow uses the real cursor.
#   GLASS private or none. Prints the app's own log. The bundle runs from the internal temp folder.
set -eu
here=$(cd "$(dirname "$0")" && pwd); build=/tmp/venogram-lens; app="$build/LensLab.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.lens</string><key>CFBundleName</key><string>LensLab</string><key>CFBundleExecutable</key><string>LensLab</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/><key>LSMinimumSystemVersion</key><string>26.0</string><key>NSHighResolutionCapable</key><true/></dict></plist>
P
"$here/build.sh" "$app/Contents/MacOS/LensLab"
codesign -s - -f "$app" 2>/dev/null
rm -f "$build/log" "$build/log.mp4"   # AVAssetWriter refuses a file that exists
open -n "$app" --args "$1" "$2" "$build/log" "$3" ${EXTRA:-}
sleep 0.3; pid=$(pgrep -nx LensLab || true)
# Watchdog for this process only: a hung overlay covers the display.
[ -z "$pid" ] || ( sleep $(( ${2%.*} + 4 )); kill "$pid" ) >/dev/null 2>&1 &
if [ -n "${4:-}" ]; then sleep "${5:-2}"; screencapture -x ${6:+-R "$6"} "$4"; fi
i=0; while [ ! -f "$build/log" ] && [ $i -lt $(( ${2%.*} * 5 + 20 )) ]; do sleep 0.2; i=$((i+1)); done; cat "$build/log" || echo "no log: the app hung or crashed and was killed"
