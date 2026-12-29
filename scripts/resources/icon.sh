#!/bin/sh
# Usage: scripts/resources/icon.sh OUTDIR BINARY   Lets the app draw its own icon and puts it in the app in every size.
set -eu
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; set="$work/Venogram.iconset"; mkdir "$set"
"$2" --icon "$work/icon.png"
for size in 16 32 128 256 512; do
    sips -z $size $size "$work/icon.png" --out "$set/icon_${size}x$size.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$work/icon.png" --out "$set/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns "$set" -o "$1/Venogram.icns"
