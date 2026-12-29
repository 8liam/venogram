#!/bin/sh
# Usage: scripts/test.sh   Checks and tests everything that needs no screen.
set -eu
cd "$(dirname "$0")/.."; BLOOD=$(scripts/setup.sh)
"$BLOOD" pkg fetch
# Entry files, not the whole workspace: a workspace check refuses functions inside Blood's own objc package.
for entry in app/main.blood lab/main.blood; do scripts/with-build-lock.sh "$BLOOD" check "$entry"; done
scripts/with-build-lock.sh "$BLOOD" test
