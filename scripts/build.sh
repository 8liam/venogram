#!/bin/sh
# Usage: scripts/build.sh   Builds build/Venogram.app: compiler, program, sounds, icon, range table, ad hoc signature.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
BLOOD=$(scripts/setup.sh); export BLOOD
app="$root/build/Venogram.app"; bin="$app/Contents/MacOS/Venogram"; res="$app/Contents/Resources"
rm -rf "$app"; mkdir -p "$app/Contents/MacOS" "$res"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.venogram.app</string>
<key>CFBundleName</key><string>Venogram</string>
<key>CFBundleExecutable</key><string>Venogram</string>
<key>CFBundleIconFile</key><string>Venogram</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$(scripts/version.sh)</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
"$BLOOD" pkg fetch
scripts/with-build-lock.sh "$BLOOD" --frozen build venogram.main -o "$bin"
for step in scripts/resources/*.sh; do [ -e "$step" ] || continue; "$step" "$res" "$bin"; done
xattr -cr "$app"; codesign --force --sign - "$app" 2>/dev/null
echo "$app" 2>/dev/null
