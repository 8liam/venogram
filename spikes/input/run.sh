#!/bin/sh
# Usage: spikes/input/run.sh   Prints the probe log. Nine seconds. Needs an idle keyboard and mouse.
set -eu
here=$(cd "$(dirname "$0")" && pwd); build=$(mktemp -d /tmp/venogram-input.XXXXXX); app="$build/InputLab.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.input</string><key>CFBundleName</key><string>InputLab</string><key>CFBundleExecutable</key><string>InputLab</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
clang -fobjc-arc -O2 -Wno-deprecated-declarations "$here/probe.m" -o "$app/Contents/MacOS/InputLab" -framework Cocoa -framework Carbon -framework QuartzCore
clang -O2 "$here/press.c" -o "$build/press" -framework ApplicationServices
codesign -s - -f "$app" 2>/dev/null
open -n "$app" --args "$build/log"; sleep 3; "$build/press" || true; sleep 7; cat "$build/log"
