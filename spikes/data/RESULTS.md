# Data spikes: how to run, what they gave

Machine: Apple M6, macOS 27.0.1 (26A434), Blood 0.0.26, 2026-12-30. Run everything from this folder. `BLOOD=../../../tools/blood`.

| Spike | One-line run | Result |
|---|---|---|
| Build | `$BLOOD build vndata.main -o ./vndata` | ok |
| Snapshot | `./vndata snapshot PID` (counts only), add `--show` for rows | tree, CPU, memory, files, sockets |
| Check against `lsof` and `ps` | `./check.sh` | 7 of 7 PASS, exit 0 |
| Poll cost | `./vndata bench PID 100 0` | browser 1.2 ms, Electron 2.5 ms median (table in DATA.md) |
| User-space flows | `./vndata flows PID 5` | reads QUIC and TCP that libproc cannot see |
| Range table | `python3 ranges.py` | 8,981 rows, 273,266 bytes |
| Access limits | `python3 probes/limits.py` | own user: all calls work. Others: `EPERM` |
| Unique id | `python3 probes/unique_id.py` | flavour 17 answers for every process |
| Missed connections | `python3 -W ignore probes/short_connections.py 0.05` | 50 ms life, 500 ms poll: 6 of 60 seen |
| URLSession flow | `clang -fobjc-arc -framework Foundation probes/urlsession.m -o /tmp/h3 && /tmp/h3 https://github.com/robots.txt` | then `lsof -i -a -p PID` is empty while `nettop -L 1 -p PID` shows the flow |
| WebKit helpers | `clang -fobjc-arc -framework Cocoa -framework WebKit probes/webkit_no_window.m -o /tmp/wk` | run from an `.app` bundle with `open -g`. No window is created |
| NetworkStatistics keys | `clang -fobjc-arc -framework Foundation -F$SDK/System/Library/PrivateFrameworks -framework NetworkStatistics probes/networkstatistics_keys.m -o /tmp/ns && /tmp/ns` | prints key names and counts, no host name key |

`clang` needs `-isysroot` pointing at the Xcode SDK if `xcrun` cannot find one.

C and Objective-C are used only in `probes/`, to imitate apps (URLSession, WebKit) or to list a private framework's keys. Nothing in `probes/` is meant to ship. Python is used for test fixtures and the build-time range table. The data path itself (`sys.blood`, `flows.blood`) is Blood, plus the `pty.c` that ships inside Blood's own `pty` package.
