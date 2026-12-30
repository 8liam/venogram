#!/bin/sh
# Usage: scripts/check-screen.sh CHECK...   Runs on-screen checks one after another. Without a name it lists them.
# Every check covers the display with synthetic windows, waits until nobody has touched the Mac for 30 seconds, and has a
# watchdog. The life and clip checks need ffmpeg. Pictures go to $SHOTS (default /tmp/venogram-shots), never into the repo. Build first with scripts/build.sh.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); run=/tmp/venogram-run; shots=${SHOTS:-/tmp/venogram-shots}
app="$run/Venogram.app"; press=/tmp/venogram-stage/press; bad=0; pid=; stage=; mute=--quiet; synthetic=
all="orbit full reduced idle rest fallback split hold kill stuck leave life pin clip menu welcome"
[ $# -gt 0 ] || { echo "checks: $all"; exit 0; }
mkdir -p "$run" "$shots"; "$root/scripts/stage.sh"
# The app runs from /tmp, because one on an external disk makes macOS ask about removable volumes.
rm -rf "$app"; cp -R "$root/build/Venogram.app" "$run/"
say() { if [ "$2" = ok ]; then echo "PASS $1 ${3:-}"; else echo "FAIL $1 ${3:-}"; bad=1; fi; }
# How busy the GPU is, in percent. Another program that fills it makes every window late, ours too.
gpu_load() { ioreg -r -d1 -c IOAccelerator | sed -n 's/.*"Device Utilization %"=\([0-9]*\).*/\1/p' | head -1; }
quiet() { i=0; until "$press" wait=0 >/dev/null; do sleep 2; i=$((i+1)); [ $i -lt 60 ] || { echo "SKIP the Mac is in use"; exit 2; }; done
    # Three calm readings in a row, because a program that renders pauses between its pictures.
    i=0; calm=0; while [ $calm -lt 3 ]; do if [ "$(gpu_load)" -lt 50 ]; then calm=$((calm+1)); else calm=0; fi; sleep 0.7; i=$((i+1)); [ $i -lt 120 ] || { echo "SKIP another program fills the GPU"; exit 2; }; done; }
stage() { open -g -n /tmp/venogram-stage/Stage.app --args "$1" solid; sleep 0.8; stage=$(pgrep -nx Stage); }
# start ARGS...: opens the app with a log and a watchdog for that one process, which first notes where it is stuck.
start() { rm -f "$run/log" "$run/err"; open -g -n --stderr "$run/err" "$app" --args --log "$run/log" $mute "$@"; i=0; pid=; while [ -z "$pid" ] && [ $i -lt 30 ]; do sleep 0.1; pid=$(pgrep -nx Venogram || true); i=$((i+1)); done; ( sleep 27; kill -0 "$pid" && sample "$pid" 1 -file "$shots/stuck.txt"; kill -9 "$pid" ) >/dev/null 2>&1 & dog=$!; ( while kill -0 "$pid"; do gpu_load; sleep 0.5; done ) >> "$run/gpu" 2>/dev/null & }
finish() { i=0; while kill -0 "$pid" 2>/dev/null && [ $i -lt 280 ]; do sleep 0.1; i=$((i+1)); done; kill $dog 2>/dev/null || true; wait $dog 2>/dev/null || true; [ -s "$run/log" ] || { say "$1 wrote a log" no; cat "$run/err"; return 1; }; }
# synthetic SHARE: a process with files and loopback connections. A line on descriptor 3 makes it open more of both.
synthetic() { rm -rf "$run/files" "$run/in"; mkfifo "$run/in"; "$root/scripts/synthetic-app.py" "$run/files" "$1" few < "$run/in" > /dev/null 2>&1 & synthetic=$!; exec 3> "$run/in"; while [ ! -e "$run/files/ready" ]; do sleep 0.1; done; }
# The same sounds with every sample at zero, so that a check at night wakes nobody. The calls cost the same.
silence() { python3 -c 'import sys
for p in sys.argv[1:]: b = open(p, "rb").read(); open(p, "wb").write(b[:44] + bytes(len(b) - 44))' "$app"/Contents/Resources/*.wav; codesign --force --sign - "$app" 2>/dev/null; }
# Pictures of our own windows alone, which works although the stage lies over them.
windows() { for id in $(/tmp/venogram-stage/pointer windows "$pid"); do screencapture -x -o -l"$id" "$1"; done; }
get() { tr ' ' '\n' < "$run/log" | sed -n "s/^$1=//p" | head -1; }
# Missed intervals, without the first one after opening: the display link is only starting then.
missed() { sed -n "s/^missed_at//p" "$run/log" | tr " " "\n" | grep -v -c -e "^0.0\$" -e "^$" || true; }
is() { awk "BEGIN { exit !($1) }" && echo ok || echo no; }
shot() { screencapture -x -R"$2" "$shots/$1.png"; }
same() { python3 "$root/scripts/compare.py" "$1" "$2"; }
grants() { say "$1 no permission held" "$(grep -q 'screen=false ax=false listen=false' "$run/log" && echo ok || echo no)"; }

# The first launch has its own check. Everywhere else it has already been.
settle() { defaults delete dev.venogram.app >/dev/null 2>&1 || true; [ "$1" = new ] || defaults write dev.venogram.app welcomed -bool YES; }
trap 'settle new' EXIT

# A check that fails while another program fills the GPU says nothing about ours, so it is repeated, three times at most.
crowded() { [ "$(sort -n "$run/gpu" | tail -1)" -ge 80 ]; }
for check in "$@"; do for try in 1 2 3; do quiet; settle old; : > "$run/gpu"; before=$bad; case $check in
orbit)
    stage 13; start --orbit --seconds 9.4; finish orbit; grants orbit
    say "orbit no missed interval" "$(is "$(missed) == 0 && $(get intervals) > 500")" "($(missed) of $(get intervals), longest $(get gap_ms_max) ms)"
    say "orbit frame time" "$(is "$(get frame_ms_p99) < 4")" "(p50 $(get frame_ms_p50), p99 $(get frame_ms_p99) ms)"
    # The lookup starts after the frame is on its way, so it only has to end before the next one.
    say "orbit window lookup" "$(is "$(get lookup_ms_p99) < 12")" "(p50 $(get lookup_ms_p50), p99 $(get lookup_ms_p99) ms)"
    say "orbit names the stage" "$(grep -q "last_under pid=$stage layer=901" "$run/log" && echo ok || echo no)" ;;
full)
    # The glass is up while another app goes full screen, which moves the display to a new Space.
    start --orbit --seconds 9; sleep 0.5; open -n /tmp/venogram-stage/Full.app --args 5; sleep 3.6; shot full 300,240,1200,800; finish full; grants full
    say "full crossing misses" "$(is "$(missed) <= 2 && $(get intervals) > 480")" "($(missed) of $(get intervals), longest $(get gap_ms_max) ms, see $shots/full.png)"
    i=0; while pgrep -x Full >/dev/null && [ $i -lt 60 ]; do sleep 0.1; i=$((i+1)); done ;;
reduced)
    # Nothing grows or swings: things only fade.
    synthetic 0.3; stage 11; rm -f "$shots/reduced.mov"; screencapture -x -v -V 8 -R176,336,648,648 "$shots/reduced.mov" & film=$!
    sleep 1.2; start --at 500 420 --seconds 3.6 --pid $synthetic --reduced; sleep 1.7; echo more >&3; finish reduced; wait $film; kill $synthetic; synthetic=; exec 3>&-
    say "reduced contact sheet" "$("$root/scripts/contact-sheet.py" "$shots/reduced.mov" "$shots/reduced.png" | cut -d' ' -f1)" "(reduced $(get reduced), see $shots/reduced.png)" ;;
idle)
    # Measured from the sixth second on: starting up is not rest.
    start --seconds 15; sleep 6; share=$("$root/scripts/cpu-share.py" "$pid" 7); finish idle
    say "idle wakeups" "$(is "$(get wakes) == 0")" "($(get wakes) in $(get seconds) s)"
    say "idle CPU" "$(is "$share < 0.05")" "($share% of one core over 7 s)" ;;
rest)
    # After a look the sampler rests: nettop ends within 6 seconds and nothing wakes the main thread.
    stage 6; start --seconds 11; sleep 0.6; "$press" down wait=1500 up >/dev/null; during=$(pgrep -P "$pid" nettop | wc -l); sleep 6; after=$(pgrep -P "$pid" nettop | wc -l); finish rest
    say "rest ends nettop" "$(is "$during == 1 && $after == 0")" "($((during)) while open, $((after)) six seconds later)"
    say "rest wakeups" "$(is "$(get wakes_at_rest) < 12")" "($(get wakes_at_rest) in all, with the key and the first press)" ;;
stuck)
    # The main thread stops for 20 seconds while the glass is open. The app must end itself, and the pointer come back.
    stage 12; start --seconds 11 --stall; sleep 0.8; "$press" down wait=6500 up >/dev/null & sleep 2; hidden=$(/tmp/venogram-stage/pointer); sleep 5
    say "stuck glass ends by itself" "$(kill -0 "$pid" 2>/dev/null && echo no || echo ok)" "($(cat "$run/err"))"; wait $! || true; kill $dog 2>/dev/null || true
    say "stuck gives the pointer back" "$([ "$hidden" = hidden ] && [ "$(/tmp/venogram-stage/pointer)" = visible ] && echo ok || echo no)" "($hidden, then $(/tmp/venogram-stage/pointer))" ;;
leave)
    # Under the open glass: the window it looks into closes, the process it looks into quits, a display goes away. It has to go on drawing, however busy the GPU is.
    stage 20; start --at 500 420 --seconds 5; sleep 2.4; kill "$stage"; finish leave; grants leave
    say "leave the window closes" "$(is "$(get frames) > 60 && \"$(sed -n 's/^last_under pid=\([0-9]*\).*/\1/p' "$run/log")\" != \"$stage\"")" "($(get frames) frames, then another window)"
    stage 14; synthetic 0.3; start --at 500 420 --seconds 5 --pid $synthetic; sleep 2.2; kill -9 $synthetic; synthetic=; sleep 0.7; shot quit 176,336,648,648; exec 3>&-; finish leave
    say "leave the app quits" "$(is "$(get frames) > 60")" "($(get frames) frames, see $shots/quit.png)"
    start --seconds 6 --split --unplug; sleep 0.8; "$press" down wait=2200 up wait=500 down wait=700 up >/dev/null; finish leave
    say "leave a display goes away" "$(is "$(get opens) == 2")$(grep -q '^displays= [^ ]* live' "$run/log" || echo no)" "(opened $(get opens) times, then one panel is left, pointer $(/tmp/venogram-stage/pointer))" ;;
life)
    # A look at a process that opens a file and a connection meanwhile, filmed and laid out frame by frame.
    silence; synthetic 0.3; stage 12; mute=; rm -f "$shots/life.mov"; screencapture -x -v -V 9 -R176,336,648,648 "$shots/life.mov" & film=$!
    sleep 1.2; start --at 500 420 --seconds 3.6 --pid $synthetic; sleep 1.7; echo more >&3; finish life; mute=--quiet; wait $film; kill $synthetic; synthetic=; exec 3>&-
    say "life contact sheet" "$("$root/scripts/contact-sheet.py" "$shots/life.mov" "$shots/life.png" | cut -d' ' -f1)" "(see $shots/life.png)"
    say "life sounds" "$(is "$(get loaded) == 4 && $(get played_open) == 1 && $(get played_close) == 1 && $(get played_vein) == 1 && $(get played_file) >= 1")" "(open $(get played_open), close $(get played_close), vein $(get played_vein), file $(get played_file))"
    say "life sound call" "$(is "$(get sound_call_ms_max) < 1")" "($(get sound_call_ms_max) ms at most)" ;;
pin)
    # Three pinned looks at a process. The first stays live: it is left alone while a file and a connection open, a key is typed and a click lands outside. They close with the cross, the key and by saving a clip. The glass is centred at 500,660.
    rm -rf "$run/saves"; mkdir "$run/saves"; synthetic 0.3; stage 27; start --seconds 24 --folder "$run/saves" --pid $synthetic; sleep 0.6
    "$press" move=500,660 down wait=1200 click up wait=500 shot="$shots/pinned.png" move=900,660 wait=100 click other wait=2600 shot="$shots/pinned-later.png" move=388,652 wait=400 shot="$shots/card-file.png" move=612,652 wait=400 shot="$shots/card-server.png" move=500,796 wait=400 shot="$shots/card-process.png" move=636,810 wait=300 shot="$shots/button.png" click wait=600 \
        move=500,660 down wait=900 click up wait=400 down wait=300 up wait=400 move=500,660 down wait=900 click up wait=900 move=364,810 wait=200 click wait=200 >/dev/null & hand=$!; sleep 4.2; echo more >&3; wait $hand; clicks=$(cat /tmp/venogram-stage/clicks.txt); finish pin; grants pin
    say "pin closes with the cross, the key and the clip button only" "$(is "$(get opens) == 3 && $(get pins) == 3")" "(opened $(get opens), pinned $(get pins))"
    say "pin leaves the click outside to the stage" "$([ "$clicks" = 900,420 ] && echo ok || echo no)" "($clicks)"
    say "pin shows what arrives" "$(is "$(get pinned_files) >= 1 && $(get pinned_servers) >= 1")" "($(get pinned_files) files, $(get pinned_servers) servers while pinned)"
    say "pin saves a clip from its button" "$([ -s "$run/saves/Venogram clip.mp4" ] && echo ok || echo no)" "($(get clip_frames) frames)" ;;
clip)
    # The last look at a process that opens a file and a connection meanwhile, written as a video while the glass is shut.
    rm -f "$run/clip.mp4"; synthetic 0.3; stage 6; start --clip "$run/clip.mp4" --seconds 4 --pid $synthetic; sleep 2; echo more >&3; finish clip; grants clip
    probe=$(ffprobe -v error -count_frames -select_streams v -show_entries stream=codec_name,width,height,r_frame_rate,nb_read_frames -of csv=p=0 "$run/clip.mp4"); n=$(get clip_frames)
    say "clip is H.264, 1080 by 1080, 60 frames a second" "$([ "$probe" = "h264,1080,1080,60/1,$n" ] && echo ok || echo no)" "($probe)"
    say "clip holds the whole look" "$(is "$n >= 205 && $n <= 225")" "($n frames)"
    for t in 0.10 1.4 3.3; do ffmpeg -v error -y -ss $t -i "$run/clip.mp4" -frames:v 1 "$shots/clip-$t.png"; done ;;
menu)
    # Every entry, picked as a click would. The stage hides the windows, which answer by themselves. The clip goes to a folder of ours.
    rm -rf "$run/saves"; mkdir "$run/saves"; stage 24; start --seconds 20 --folder "$run/saves" --pick 11,20,40,30,50; sleep 0.4
    "$press" down wait=1200 up >/dev/null; sleep 3.4; windows "$run/about.png"; sleep 2.6; windows "$run/save.png"; finish menu; grants menu
    say "menu picks every entry" "$(is "$(grep -c 'pressed=true' "$run/log") == 5")" "($(grep -c 'pressed=true' "$run/log") of 5)"
    say "menu saves the last look" "$([ -s "$run/saves/Venogram clip.mp4" ] && echo ok || echo no)" "($(get clip_frames) frames)"
    say "menu keeps the choices" "$(is "\"$(get key)\" == \"right-command\" && \"$(get sound)\" == \"false\"")" "(key $(get key), sound $(get sound))"
    # After a restart the chosen key opens the glass, and so does the next one at once.
    quiet; start --seconds 6 --folder "$run/saves" --pick 12; sleep 0.3; "$press" key=right-command down wait=500 up wait=1500 key=control-option down wait=500 up >/dev/null; finish menu
    say "menu each key opens the glass" "$(is "$(get opens) == 2 && \"$(get key)\" == \"control-option\" && \"$(get sound)\" == \"false\"")" "(opened $(get opens), key $(get key), sound $(get sound))" ;;
welcome)
    # After the first launch the glass opens once by itself, and never again.
    settle new; stage 24; start --seconds 11; sleep 4; screencapture -x "$shots/welcome.png"; finish welcome; grants welcome
    say "welcome opens by itself" "$(is "$(get opens) == 1 && $(get frames) > 480 && $(get frames) < 530")" "(opened $(get opens), $(get frames) frames)"
    start --seconds 3; finish welcome; say "welcome only once" "$(is "$(get opens) == 0")" "(opened $(get opens))"
    settle new; start --seconds 6; sleep 1.6; "$press" down wait=600 up >/dev/null; finish welcome; say "welcome ends with the first hold" "$(is "$(get opens) == 1 && $(get frames) < 200")" "($(get frames) frames)" ;;
fallback)
    stage 7; start --at 500 420 --seconds 3 --fallback; sleep 1.2; shot fallback 176,336,648,648; finish fallback
    say "fallback draws its own film" "$(is "\"$(get live)\" == \"false\" && $(get frames) > 100")" "(see $shots/fallback.png)" ;;
split)
    # Half of the glass is on one panel and half on the other. Then the same without a seam.
    stage 12; start --at 960 540 --seconds 3 --split; sleep 1.4; shot split 636,216,648,648; finish split
    say "split two panels" "$(grep -q '960.0x1080.0.*960.0x1080.0' "$run/log" && echo ok || echo no)" "(see $shots/split.png)"
    start --orbit --seconds 5 --split; finish split; say "split crossing misses" "$(is "$(missed) <= 1")" "($(missed) of $(get intervals))" ;;
hold)
    # One hold opens it. A tap and a hold with typing do not. Afterwards the desktop is the same, pixel for pixel.
    stage 12; shot before 100,336,860,648; start --seconds 6; sleep 0.6
    "$press" down wait=1400 up wait=600 down wait=60 up wait=400 down wait=40 other wait=500 up >/dev/null; sleep 0.4; shot after 100,336,860,648; finish hold; grants hold
    say "hold opens once" "$(is "$(get opens) == 1 && $(get cancelled) == 2")" "(opened $(get opens), cancelled $(get cancelled))"
    say "hold leaves the desktop as it was" "$(same "$shots/before.png" "$shots/after.png")" ;;
kill)
    stage 12; start --seconds 9; sleep 1.5; "$press" down wait=2200 up >/dev/null & sleep 1.5; hidden=$(/tmp/venogram-stage/pointer); kill -9 "$pid"; wait $! 2>/dev/null || true; sleep 0.6
    say "kill the pointer was hidden and came back" "$([ "$hidden" = hidden ] && [ "$(/tmp/venogram-stage/pointer)" = visible ] && echo ok || echo no)" "($hidden, then $(/tmp/venogram-stage/pointer))" ;;
*) echo "unknown check $check. Checks: $all"; exit 1 ;;
esac; [ -z "$stage" ] || kill "$stage" 2>/dev/null || true; stage=; [ -z "$synthetic" ] || kill "$synthetic" 2>/dev/null || true; synthetic=
[ $bad != "$before" ] && [ "$try" -lt 3 ] && crowded || break; bad=$before; echo "AGAIN $check: another program filled the GPU during that run"; done; done
exit $bad
