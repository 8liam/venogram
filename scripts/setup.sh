#!/bin/sh
# Usage: scripts/setup.sh   Puts the pinned Blood compiler in .tools/ and prints its path.
# Reads version, asset and sha256 from blood.lock. Downloads once. Refuses an archive whose checksum differs.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
value() { sed -n "s/^$1=//p" "$root/blood.lock"; }
version=$(value version); tag=$(value tag); asset=$(value asset); sha=$(value sha256)
dir="$root/.tools/blood-$version"; bin="$dir/blood"
if [ ! -x "$bin" ]; then
  mkdir -p "$root/.tools"; tmp=$(mktemp -d "$root/.tools/download.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --retry 3 -o "$tmp/$asset" "https://github.com/anomalyco/blood/releases/download/$tag/$asset"
  got=$(shasum -a 256 "$tmp/$asset" | cut -d ' ' -f 1)
  [ "$got" = "$sha" ] || { echo "setup: checksum of $asset is $got, blood.lock says $sha" >&2; exit 1; }
  mkdir "$tmp/out"; tar -xzf "$tmp/$asset" -C "$tmp/out"
  # The compiler looks for std-store beside itself, so the two stay together.
  found=$(find "$tmp/out" -type f -name blood -perm +111 | head -1)
  [ -n "$found" ] && [ -d "$(dirname "$found")/std-store" ] || { echo "setup: $asset does not hold blood and std-store" >&2; exit 1; }
  rm -rf "$dir"; mv "$(dirname "$found")" "$dir"
fi
"$bin" --version | grep -q "$version" || { echo "setup: $bin is not version $version" >&2; exit 1; }
echo "$bin"
