#!/bin/sh
# Usage: scripts/check-data.sh   Compares what the app sees of synthetic processes with lsof and ps. Needs a build. Uses no screen.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); work=$(mktemp -d /tmp/venogram-data.XXXXXX); real=$(cd "$work" && pwd -P)
# The app runs from /tmp, because one on an external disk makes macOS ask about removable volumes.
cp -R "$root/build/Venogram.app" "$work/"; app="$work/Venogram.app"
mkfifo "$work/stdin"; "$root/scripts/synthetic-app.py" "$real/files" 0.3 < "$work/stdin" & one=$!
exec 3> "$work/stdin"
python3 -c '
import http.server, sys, time
class Slow(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers()
        for _ in range(40): self.wfile.write(b"x" * 500); self.wfile.flush(); time.sleep(0.25)
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), Slow); print(s.server_address[1], flush=True); s.serve_forever()' > "$work/port" 2>/dev/null & web=$!
trap 'exec 3>&-; kill -CONT $one 2>/dev/null; kill $one $web ${two:-} 2>/dev/null; wait 2>/dev/null; rm -rf "$work"' EXIT
clang -fobjc-arc -framework Foundation "$root/lab/stage/urlsession.m" -o "$work/urlsession"
i=0; while [ ! -s "$work/port" ] || [ ! -e "$work/files/ready" ]; do sleep 0.1; i=$((i+1)); [ $i -lt 100 ] || { echo "FAIL synthetic process did not start"; exit 1; }; done
port=$(cat "$work/port"); "$work/urlsession" "http://127.0.0.1:$port/" 2>/dev/null & two=$!
sleep 1.5
open -g -n -W "$app" --args --dump "$work/two.tsv" --pid $two --seconds 3 --log "$work/log2" &
other=$!
open -g -n -W "$app" --args --dump "$work/live.tsv" --pid $one --seconds 2.8 &
live=$!
open -g -n "$app" --args --dump "$work/one.tsv" --pid $one --seconds 5 --log "$work/log"
# Nothing may change between our look and theirs, so the process is stopped before the last look.
sleep 4.5; kill -STOP $one
i=0; while [ ! -s "$work/log" ] && [ $i -lt 60 ]; do sleep 0.1; i=$((i+1)); done; wait $other $live
/usr/sbin/lsof -nP -a -p $one > "$work/lsof"; ps -o pid=,ppid=,rss=,cputime= -p $one > "$work/ps"; pgrep -P $one | sort > "$work/children"
python3 -I - "$work" $one $port <<'P'
import sys, re
work, pid, port = sys.argv[1], sys.argv[2], sys.argv[3]
rows = [l.rstrip("\n").split("\t") for l in open(f"{work}/one.tsv")]
bad = 0
def check(name, ok, detail=""):
    global bad; bad += not ok; print("PASS" if ok else "FAIL", name, detail)
proc = {r[1]: r for r in rows if r[0] == "proc"}
check("child pids", sorted(p for p, r in proc.items() if "Child" in r[2]) == open(f"{work}/children").read().split(), f"({len(proc) - 1})")
def end(a, p): return f"[{a}]:{p}" if ":" in a else f"{a}:{p}"
ours_files = sorted({r[2] for r in rows if r[0] == "file" and r[1] == pid})
lsof = [l.split(None, 8) for l in open(f"{work}/lsof")][1:]
theirs_files = sorted({l[8].strip() for l in lsof if l[4] == "REG" and l[3] not in ("txt", "cwd", "rtd")})
check("open files", ours_files == theirs_files, f"({len(ours_files)} and {len(theirs_files)})")
check("the draft is among them", any(f.endswith("/files/draft notes.txt") for f in ours_files))
ours = sorted(f"{r[2]} {end(r[4], r[5])}" + (f"->{end(r[6], r[7])}" if r[7] != "0" else "") for r in rows if r[0] == "sock" and r[1] == pid)
theirs = sorted(f"{l[7]} {l[8].split()[0]}" for l in lsof if l[7] in ("TCP", "UDP"))
check("socket ends", ours == theirs, f"({len(ours)} and {len(theirs)})")
_, _, rss, cpu = open(f"{work}/ps").read().split(); m, s = cpu.split(":"); cpu = int(m) * 60 + float(s)
mine, resident = int(proc[pid][3]) / 1e9, int(proc[pid][4]) / 1024
check("resident memory within 2 percent", abs(resident - int(rss)) <= int(rss) * 0.02, f"({resident:.0f} and {rss} KiB)")
check("CPU seconds within 0.05", abs(mine - cpu) <= 0.05, f"({mine:.2f} and {cpu:.2f})")
live = [l.rstrip("\n").split("\t") for l in open(f"{work}/live.tsv")]
shown = [r for r in live if r[0] == "shown" and r[1] == pid]
check("CPU share near the 0.3 it asks for", shown and 0.1 < float(shown[0][2]) < 0.6, f"({shown[0][2] if shown else 'none'})")
servers = [r for r in rows if r[0] == "server"]
linked = {l.split("->")[1] for l in ours if "->" in l}
check("servers shown match the sockets", {end(r[2], r[3]) for r in servers} == linked, f"({len(servers)} and {len(linked)})")
check("rates are measured", any(float(r[5]) > 100 for r in live if r[0] == "server"))
two = [l.rstrip("\n").split("\t") for l in open(f"{work}/two.tsv")]
check("a URLSession connection is seen", any(r[0] == "server" and r[2] == "127.0.0.1" and r[3] == port for r in two))
log = open(f"{work}/log").read()
check("no permission was held", all(f"{k}=false" in log for k in ("screen", "ax", "listen")))
sys.exit(bad > 0)
P
