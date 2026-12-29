#!/bin/sh
# Usage: scripts/with-build-lock.sh COMMAND...   Runs one build or test at a time across every clone and worktree on this Mac.
exec /usr/bin/lockf -k /tmp/venogram-build.lock "$@"
