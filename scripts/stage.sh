#!/bin/sh
# Usage: scripts/stage.sh   Builds /tmp/venogram-stage/Stage.app: a plain display with three synthetic windows, for pictures and clicks.
# Run it with: open -n /tmp/venogram-stage/Stage.app --args SECONDS [solid]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); app=/tmp/venogram-stage/Stage.app; mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.stage</string><key>CFBundleName</key><string>Stage</string><key>CFBundleExecutable</key><string>Stage</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
clang -fobjc-arc -O2 "$root/lab/stage/stage.m" -o "$app/Contents/MacOS/Stage" -framework Cocoa -framework QuartzCore
clang -O2 "$root/lab/stage/press.c" -o /tmp/venogram-stage/press -framework ApplicationServices
clang -O2 "$root/lab/stage/pointer.c" -o /tmp/venogram-stage/pointer -framework ApplicationServices
codesign -s - -f "$app" 2>/dev/null
