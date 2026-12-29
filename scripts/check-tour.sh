#!/bin/zsh
# Usage: BROWSER="Google Chrome" ELECTRON=Slack scripts/check-tour.sh   Looks into five or more real apps in turn.
# Opens fresh copies of a Chromium browser and an Electron app with empty profiles, a Terminal window that runs a child
# process, Calculator and Digital Color Meter, and ends only those copies. The log has counts and pids, no names. No
# picture is taken, because other windows may be visible. Refuses while Terminal runs, since its copy could not be told apart.
set -eu; setopt null_glob
root=${0:A:h:h}; run=/tmp/venogram-run; press=/tmp/venogram-stage/press; : ${BROWSER:?} ${ELECTRON:?}
! pgrep -x Terminal >/dev/null || { echo "SKIP Terminal is running"; exit 2; }
"$root/scripts/stage.sh"; until "$press" wait=0 >/dev/null; do sleep 2; done
# With QUIET_GPU=no it does not wait for other programs to leave the GPU.
load() { ioreg -r -d1 -c IOAccelerator | sed -n 's/.*"Device Utilization %"=\([0-9]*\).*/\1/p' | head -1; }
calm=0; tries=0; while [[ ${QUIET_GPU:-yes} = yes && $calm -lt 3 ]]; do if [ "$(load)" -lt 50 ]; then calm=$((calm+1)); else calm=0; fi; sleep 0.7; tries=$((tries+1)); [ $tries -lt 100 ] || { echo "SKIP another program fills the GPU"; exit 2; }; done
mkdir -p $run; tmp=$(mktemp -d /tmp/venogram-tour.XXXXXX); mkdir $tmp/web $tmp/home
python3 -c '
import http.server, sys, time
class Page(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.send_header("Content-Type", "text/html"); self.end_headers()
        if self.path == "/": self.wfile.write(b"<h1>Synthetic page</h1><script>for (let i = 0; i < 3; i++) fetch(\"/s\" + i).then(r => r.text())</script>"); return
        try:
            for _ in range(400): self.wfile.write(b"x" * 3000); self.wfile.flush(); time.sleep(0.1)
        except OSError: pass
    def log_message(self, *a): pass
s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Page); s.daemon_threads = True; print(s.server_address[1], flush=True); s.serve_forever()' > $tmp/port 2>/dev/null & web=$!
printf '#!/bin/sh\nyes | head -c 400000000000 | /usr/bin/wc -c &\nsleep 45\n' > $tmp/run.command; chmod +x $tmp/run.command; sleep 0.6
mains() { pgrep -f "Contents/MacOS/" | sort; }
mains > $tmp/before; defaults write dev.venogram.app welcomed -bool YES
finish() {
    mains > $tmp/after; local mine=()
    for p in $(comm -13 $tmp/before $tmp/after); do case $(ps -o comm= -p $p) in */$BROWSER.app/*|*/$ELECTRON.app/*|*/Terminal.app/*|*/Calculator.app/*|*/"Digital Color Meter.app"/*) mine+=($p) ;; esac; done
    kill $mine $web 2>/dev/null || true; pkill -f $tmp/run.command 2>/dev/null || true; sleep 1.5; for p in $mine; do kill -9 $p 2>/dev/null || true; done
    defaults delete dev.venogram.app 2>/dev/null || true; rm -rf $tmp
}
trap finish EXIT
flags=(--use-mock-keychain --no-first-run --no-default-browser-check --window-size=700,500)
open -g -n -a $BROWSER --args --user-data-dir=$tmp/web $flags --window-position=30,60 "http://127.0.0.1:$(cat $tmp/port)/"
open -g -n -a $ELECTRON --env HOME=$tmp/home --args --user-data-dir=$tmp/home/data $flags
open -g -n -a Terminal --args -ApplePersistenceIgnoreState YES; open -g -n -a Calculator; open -g -n -a "Digital Color Meter"; sleep 1.5; open -g -a Terminal $tmp/run.command; sleep 3
rm -rf $run/Venogram.app $run/log; cp -R $root/build/Venogram.app $run/
open -g -n $run/Venogram.app --args --log $run/log --quiet --tour --seconds 25; sleep 1; pid=$(pgrep -nx Venogram); ( sleep 29; kill -9 $pid ) >/dev/null 2>&1 & dog=$!
i=0; while kill -0 $pid 2>/dev/null && [ $i -lt 140 ]; do sleep 0.2; i=$((i+1)); done; kill $dog 2>/dev/null || true
sed -n 's/^stop=//p' $run/log | while read -r n a b rest; do echo "stop $n $(ps -o comm= -p ${a#pid=} | sed 's/.*\///') $rest"; done
apps=$(sed -n 's/^stop=[0-9]* pid=\([1-9][0-9]*\) .*/\1/p' $run/log | sort -u | wc -l | tr -d ' ')
all=$(sed -n 's/.*intervals=\([0-9]*\) .*/\1/p' $run/log)
# Without the first interval after opening: the display link is only starting then.
missed=$(sed -n 's/^missed_at//p' $run/log | tr ' ' '\n' | grep -v -c -e '^0.0$' -e '^$' || true)
[ $apps -ge 5 ] && echo "PASS tour of $apps apps" || echo "FAIL tour of $apps apps"
[ $missed -eq 0 ] && echo "PASS tour misses (0 of $all)" || echo "FAIL tour misses ($missed of $all)"
grep -q 'screen=false ax=false listen=false' $run/log && echo "PASS tour no permission held" || echo "FAIL tour no permission held"
