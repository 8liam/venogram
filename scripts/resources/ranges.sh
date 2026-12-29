#!/bin/sh
# Usage: scripts/resources/ranges.sh OUTDIR BINARY   Puts the table of published address ranges in the app.
set -eu
cp "$(dirname "$0")/../../vitals/ranges.tsv" "$1/ranges.tsv"
