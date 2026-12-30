#!/bin/sh
# Usage: scripts/package.sh   Puts build/Venogram.app in a zip in dist/, with its SHA-256 beside it. Needs a build.
set -eu
cd "$(dirname "$0")/.."; name="Venogram-$(scripts/version.sh)-macos-arm64.zip"
codesign --verify --strict build/Venogram.app
rm -rf dist; mkdir dist
ditto -c -k --norsrc --keepParent build/Venogram.app "dist/$name"
# The app must come out as it went in, signature included.
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
ditto -x -k "dist/$name" "$out"; codesign --verify --strict "$out/Venogram.app"
cd dist; shasum -a 256 "$name" > "$name.sha256"; cat "$name.sha256"
