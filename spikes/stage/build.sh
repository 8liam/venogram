#!/bin/sh
# Usage: spikes/stage/build.sh   Builds /tmp/venogram-stage/Stage.app. Run it with: open -n /tmp/venogram-stage/Stage.app --args SECONDS
set -eu
here=$(cd "$(dirname "$0")" && pwd); app=/tmp/venogram-stage/Stage.app; mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.stage</string><key>CFBundleName</key><string>Stage</string><key>CFBundleExecutable</key><string>Stage</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
clang -fobjc-arc -O2 "$here/stage.m" -o "$app/Contents/MacOS/Stage" -framework Cocoa -framework QuartzCore
codesign -s - -f "$app" 2>/dev/null
