#!/bin/sh
# Usage: spikes/glass/run.sh OUT.png [glass|filters]   glass compares five kinds of glass, filters tries the private filters. Builds, signs ad hoc, runs for ten seconds, captures only the synthetic window.
# The bundle is built and run in the internal temp folder. A bundle that touches a file on an external
# disk makes macOS show a "removable volume" prompt, so nothing it opens may live there.
set -eu
here=$(cd "$(dirname "$0")" && pwd); out=${1:?output png}; which=${2:-glass}
build=$(mktemp -d /tmp/venogram-glass.XXXXXX); app="$build/GlassLab.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.glass</string><key>CFBundleName</key><string>GlassLab</string><key>CFBundleExecutable</key><string>GlassLab</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/><key>LSMinimumSystemVersion</key><string>26.0</string></dict></plist>
P
clang -fobjc-arc -O2 -mmacosx-version-min=26.0 "$here/$which.m" -o "$app/Contents/MacOS/GlassLab" -framework Cocoa -framework QuartzCore
codesign -s - -f "$app" 2>/dev/null
open -n "$app" --args backdrop; sleep 1
open -n "$app" --args lens "$build/glass.log"; sleep 1.5
top=390; [ "$which" = filters ] || top=260
screencapture -x -R "210,$top,1500,560" "$out"
cat "$build/glass.log"
