#!/bin/bash
# Starts a synthetic process (child, open temp file, loopback TCP), then compares ./vndata with lsof and ps.
# Run: ./check.sh    Exit 0 = all match.
set -u
cd "$(dirname "$0")" || exit 2
T=$(mktemp -d /tmp/vndata.XXXXXX); R=$(cd "$T" && pwd -P)
/usr/bin/python3 - "$R" <<'PY' &
import socket,subprocess,sys,time
f=open(sys.argv[1]+"/open file.txt","w"); f.write("x"); f.flush()
l=socket.create_server(("127.0.0.1",0)); c=socket.create_connection(l.getsockname()); a,_=l.accept()
l6=socket.create_server(("::1",0),family=socket.AF_INET6); c6=socket.create_connection(l6.getsockname()[:2]); a6,_=l6.accept()
u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.connect(("127.0.0.1",9))
k=subprocess.Popen(["/bin/sleep","60"],close_fds=True)
open(sys.argv[1]+"/ready","w").close()
sum(i*i for i in range(20000000))
time.sleep(60)
PY
P=$!; trap 'pkill -P $P; kill $P 2>/dev/null; rm -rf "$T"' EXIT
for _ in $(seq 100); do [ -e "$T/ready" ] && break; sleep 0.1; done; sleep 3
kill -0 $P 2>/dev/null && [ -e "$T/ready" ] || { echo "FAIL synthetic process did not start"; exit 1; }
./vndata snapshot $P --show > "$T/ours"
lsof -nP -a -p $P > "$T/lsof"; ps -o pid=,ppid=,rss=,cputime= -p $P > "$T/ps"
fail=0; ok(){ if [ "$2" = "$3" ]; then echo "PASS $1 ($2)"; else echo "FAIL $1: ours=[$2] reference=[$3]"; fail=1; fi; }
ok "child pids" "$(awk -F'\t' '$1=="proc"&&$5~/Child/{print $2}' "$T/ours" | sort)" "$(pgrep -P $P | sort)"
ok "regular files" "$(awk -F'\t' -v p=$P '$1=="file"&&$2==p{print $4}' "$T/ours" | sort -u | shasum)" "$(lsof -nP -a -p $P -d '^txt,^cwd,^rtd' -Fftn | awk '/^f/{t=""} /^t/{t=$0} /^n/&&t=="tREG"{print substr($0,2)}' | sort -u | shasum)"
ok "open temp file seen" "$(grep -c "$R/open file.txt" "$T/ours")" 1
ours=$(awk -F'\t' -v p=$P '$1=="sock"&&$2==p{l=$6;r=$8; if(l~/:/)l="["l"]"; if(r~/:/)r="["r"]"; s=l":"$7; if($9>0)s=s"->"r":"$9; print $4" "s}' "$T/ours" | sort)
ref=$(awk '$8=="TCP"||$8=="UDP"{print $8" "$9}' "$T/lsof" | sort)
ok "socket count" "$(echo "$ours" | wc -l | tr -d ' ')" "$(echo "$ref" | wc -l | tr -d ' ')"
ok "socket endpoints" "$ours" "$ref"
o=$(awk -F'\t' -v p=$P '$1=="proc"&&$2==p{printf "%d",$7/1024}' "$T/ours"); r=$(awk '{print $3}' "$T/ps"); d=$((o-r)); d=${d#-}
[ $((d*100)) -le $((r*2)) ] && echo "PASS resident KiB within 2% ($o vs $r)" || { echo "FAIL resident $o vs $r"; fail=1; }
awk -F'\t' -v p=$P '$1=="proc"&&$2==p{print $6/1e9}' "$T/ours" > "$T/c"; awk '{split($4,a,":");print a[1]*60+a[2]}' "$T/ps" >> "$T/c"
awk 'NR==1{o=$1}NR==2{d=o-$1;if(d<0)d=-d;if(d<=0.05){printf "PASS cpu seconds (%.2f vs %.2f)\n",o,$1}else{printf "FAIL cpu %.2f vs %.2f\n",o,$1;exit 1}}' "$T/c" || fail=1
exit $fail
