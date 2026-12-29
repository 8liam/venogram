#!/bin/sh
# Usage: BLOOD=path/to/blood spikes/lens/build.sh OUT   Builds the lens program.
# The lens uses the sampler in spikes/data. A path dependency needs both in one workspace, and a workspace member may
# not have a `main` that asks for services, as the one in spikes/data does. So the two are copied into a workspace in
# /tmp, and spikes/data stays a package that builds alone.
set -eu
here=$(cd "$(dirname "$0")" && pwd); src=/tmp/venogram-lens/src
rm -rf "$src"; mkdir -p "$src/lens" "$src/data"
cp "$here"/*.blood "$src/lens/"; cp "$here"/../data/*.blood "$src/data/"
printf 'Workspace { members: ["lens", "data"] }\n' > "$src/workspace.blood"
cd "$src"; "${BLOOD:-blood}" pkg lock >/dev/null; cd lens; "${BLOOD:-blood}" build lens.main -o "$1"
