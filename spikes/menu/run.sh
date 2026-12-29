#!/bin/sh
# Usage: BLOOD=path/to/blood spikes/menu/run.sh   Shows a menu bar item for about three seconds and prints what its actions did.
set -eu
here=$(cd "$(dirname "$0")" && pwd); app=/tmp/venogram-menu/MenuLab.app; log=/tmp/venogram-menu/log; mkdir -p "$app/Contents/MacOS"; rm -f "$log"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.menu</string><key>CFBundleName</key><string>MenuLab</string><key>CFBundleExecutable</key><string>MenuLab</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
(cd "$here" && "${BLOOD:-blood}" build menu.main -o "$app/Contents/MacOS/MenuLab"); codesign -s - -f "$app" 2>/dev/null
open -g -n "$app" --args "$log"; i=0; while [ ! -f "$log" ] && [ $i -lt 40 ]; do sleep 0.2; i=$((i+1)); done; cat "$log"
