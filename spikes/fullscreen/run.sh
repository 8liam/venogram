#!/bin/sh
# Usage: spikes/fullscreen/run.sh OUT.png   Needs /tmp/venogram-lens/LensLab.app from spikes/lens/run.sh.
# Opens the overlay first, then takes a synthetic app full screen and captures its Space.
set -eu
here=$(cd "$(dirname "$0")" && pwd); app=/tmp/venogram-full/Full.app; lens=/tmp/venogram-lens/LensLab.app; log=/tmp/venogram-lens/full.log
mkdir -p "$app/Contents/MacOS"; rm -f "$log"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.full</string><key>CFBundleName</key><string>Full</string><key>CFBundleExecutable</key><string>Full</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>
P
clang -fobjc-arc -O2 "$here/full.m" -o "$app/Contents/MacOS/Full" -framework Cocoa; codesign -s - -f "$app" 2>/dev/null
open -n "$lens" --args orbit 9 "$log" private; sleep 0.5
open -n "$app" --args 5; sleep 4
# A crop, so that no notification of the person's can be in the picture.
screencapture -x -R 300,240,1200,800 "$1"; sleep 5; cat "$log"
