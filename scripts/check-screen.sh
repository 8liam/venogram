#!/bin/sh
# Usage: scripts/check-screen.sh CHECK...   Runs on-screen checks one after another. Without a name it lists them.
# Every check covers the display with synthetic windows, waits until nobody has touched the Mac for 30 seconds, and has a
# watchdog. Pictures go to $SHOTS (default /tmp/venogram-shots), never into the repo. Build first with scripts/build.sh.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); run=/tmp/venogram-run; shots=${SHOTS:-/tmp/venogram-shots}
app="$run/Venogram.app"; press=/tmp/venogram-stage/press; bad=0; pid=; stage=
all="orbit idle fallback split hold kill"
[ $# -gt 0 ] || { echo "checks: $all"; exit 0; }
mkdir -p "$run" "$shots"; "$root/scripts/stage.sh"
# The app runs from /tmp, because one on an external disk makes macOS ask about removable volumes.
rm -rf "$app"; cp -R "$root/build/Venogram.app" "$run/"
say() { if [ "$2" = ok ]; then echo "PASS $1 ${3:-}"; else echo "FAIL $1 ${3:-}"; bad=1; fi; }
quiet() { i=0; until "$press" wait=0 >/dev/null; do sleep 2; i=$((i+1)); [ $i -lt 60 ] || { echo "SKIP the Mac is in use"; exit 2; }; done; }
stage() { open -g -n /tmp/venogram-stage/Stage.app --args "$1" solid; sleep 0.8; stage=$(pgrep -nx Stage); }
# start ARGS...: opens the app with a log and a watchdog for that one process.
start() { rm -f "$run/log"; open -g -n "$app" --args --log "$run/log" --quiet "$@"; i=0; pid=; while [ -z "$pid" ] && [ $i -lt 30 ]; do sleep 0.1; pid=$(pgrep -nx Venogram || true); i=$((i+1)); done; ( sleep 28; kill -9 "$pid" ) >/dev/null 2>&1 & dog=$!; }
finish() { i=0; while kill -0 "$pid" 2>/dev/null && [ $i -lt 280 ]; do sleep 0.1; i=$((i+1)); done; kill $dog 2>/dev/null || true; wait $dog 2>/dev/null || true; [ -s "$run/log" ] || { say "$1 wrote a log" no; return 1; }; }
get() { tr ' ' '\n' < "$run/log" | sed -n "s/^$1=//p" | head -1; }
is() { awk "BEGIN { exit !($1) }" && echo ok || echo no; }
shot() { screencapture -x -R"$2" "$shots/$1.png"; }
same() { python3 "$root/scripts/compare.py" "$1" "$2"; }
grants() { say "$1 no permission held" "$(grep -q 'screen=false ax=false listen=false' "$run/log" && echo ok || echo no)"; }

for check in "$@"; do quiet; case $check in
orbit)
    stage 13; start --orbit --seconds 9.4; finish orbit; grants orbit
    say "orbit no missed interval" "$(is "$(get missed) == 0 && $(get intervals) > 500")" "($(get missed) of $(get intervals), longest $(get gap_ms_max) ms)"
    say "orbit frame time" "$(is "$(get frame_ms_p99) < 4")" "(p50 $(get frame_ms_p50), p99 $(get frame_ms_p99) ms)"
    # The lookup starts after the frame is on its way, so it only has to end before the next one.
    say "orbit window lookup" "$(is "$(get lookup_ms_p99) < 12")" "(p50 $(get lookup_ms_p50), p99 $(get lookup_ms_p99) ms)"
    say "orbit names the stage" "$(grep -q "last_under pid=$stage layer=901" "$run/log" && echo ok || echo no)" ;;
idle)
    start --seconds 12; finish idle
    say "idle wakeups" "$(is "$(get wakes) == 0")" "($(get wakes) in $(get seconds) s)"
    say "idle CPU" "$(is "$(get cpu_percent) < 0.1")" "($(get cpu_percent)% of one core)" ;;
fallback)
    stage 7; start --at 500 420 --seconds 3 --fallback; sleep 1.2; shot fallback 200,360,600,600; finish fallback
    say "fallback draws its own film" "$(is "\"$(get live)\" == \"false\" && $(get frames) > 100")" "(see $shots/fallback.png)" ;;
split)
    # Half of the glass is on one panel and half on the other. Then the same without a seam.
    stage 12; start --at 960 540 --seconds 3 --split; sleep 1.4; shot split 660,240,600,600; finish split
    say "split two panels" "$(grep -q '960.0x1080.0.*960.0x1080.0' "$run/log" && echo ok || echo no)" "(see $shots/split.png)"
    start --orbit --seconds 5 --split; finish split; say "split crossing misses" "$(is "$(get missed) <= 1")" "($(get missed) of $(get intervals))" ;;
hold)
    # One hold opens it. A tap and a hold with typing do not. Afterwards the desktop is the same, pixel for pixel.
    stage 12; shot before 100,480,860,500; start --seconds 6; sleep 0.6
    "$press" down wait=1400 up wait=600 down wait=60 up wait=400 down wait=40 other wait=500 up >/dev/null; sleep 0.4; shot after 100,480,860,500; finish hold; grants hold
    say "hold opens once" "$(is "$(get opens) == 1 && $(get cancelled) == 2")" "(opened $(get opens), cancelled $(get cancelled))"
    say "hold leaves the desktop as it was" "$(same "$shots/before.png" "$shots/after.png")" ;;
kill)
    stage 8; start --seconds 6; sleep 0.8; "$press" down wait=900 up >/dev/null & sleep 0.7; hidden=$(/tmp/venogram-stage/pointer); kill -9 "$pid"; wait $! 2>/dev/null || true; sleep 0.6
    say "kill the pointer was hidden and came back" "$([ "$hidden" = hidden ] && [ "$(/tmp/venogram-stage/pointer)" = visible ] && echo ok || echo no)" "($hidden, then $(/tmp/venogram-stage/pointer))" ;;
*) echo "unknown check $check. Checks: $all"; exit 1 ;;
esac; [ -z "$stage" ] || kill "$stage" 2>/dev/null || true; stage=; done
exit $bad
