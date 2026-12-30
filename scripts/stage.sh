#!/bin/sh
# Usage: scripts/stage.sh   Builds /tmp/venogram-stage/Stage.app: a plain display with three synthetic windows, for pictures and clicks,
# and Full.app beside it, which takes a synthetic window full screen.
# Run it with: open -n /tmp/venogram-stage/Stage.app --args SECONDS [solid] [live [online]]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); app=/tmp/venogram-stage/Stage.app; full=/tmp/venogram-stage/Full.app; mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers" "$app/Contents/Resources" "$full/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>dev.venogram.lab.stage</string><key>CFBundleName</key><string>Stage</string><key>CFBundleExecutable</key><string>Stage</string><key>CFBundleIconFile</key><string>Stage</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
sed -e "s/Stage/Full/g; s/lab.stage/lab.full/; s/<key>LSUIElement<.key><true.>//" "$app/Contents/Info.plist" > "$full/Contents/Info.plist"
clang -fobjc-arc -O2 "$root/lab/stage/full.m" -o "$full/Contents/MacOS/Full" -framework Cocoa
clang -fobjc-arc -O2 "$root/lab/stage/stage.m" -o "$app/Contents/MacOS/Stage" -framework Cocoa -framework QuartzCore
"$app/Contents/MacOS/Stage" icon /tmp/venogram-stage/icon.png; sips -s format icns /tmp/venogram-stage/icon.png --out "$app/Contents/Resources/Stage.icns" >/dev/null
for name in Renderer Sync Thumbnails; do cp "$app/Contents/MacOS/Stage" "$app/Contents/Helpers/Stage Helper ($name)"; done
clang -O2 "$root/lab/stage/press.c" -o /tmp/venogram-stage/press -framework ApplicationServices
clang -O2 "$root/lab/stage/pointer.c" -o /tmp/venogram-stage/pointer -framework ApplicationServices
codesign -s - -f "$app" "$full" 2>/dev/null
