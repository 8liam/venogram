#!/bin/sh
# Usage: scripts/resources/sounds.sh OUTDIR BINARY   Makes the four sounds with the lab tool.
set -eu
cd "$(dirname "$0")/../.."; BLOOD=${BLOOD:-$(scripts/setup.sh)}
scripts/with-build-lock.sh "$BLOOD" --frozen build lab.main -o build/lab
build/lab sounds "$1"
chmod 644 "$1"/*.wav
