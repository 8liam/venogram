# Data engine notes

Written for someone who has not seen the spikes. Labels: VERIFIED means run on the test Mac (Apple M6, macOS 27.0.1, build 26A434, 2026-12-30). SOURCED has a link. ASSUMED is neither. Spike code and run commands: `spikes/data/RESULTS.md`.

## The short version

1. For processes owned by the logged-in user, libproc gives tree, CPU, memory, files and sockets with no root and no prompt. VERIFIED.
2. libproc and `lsof` are blind to connections made by Apple's own networking stack. A plain `URLSession` HTTPS request, HTTP/2 or HTTP/3, shows zero sockets. VERIFIED. An engine built only on libproc would tell people that native Mac apps and WebKit apps connect to nothing.
3. `/usr/bin/nettop` sees those flows, with byte counts, without root or a prompt, and can be streamed once a second from Blood through a pseudo-terminal. VERIFIED. Use it as the network source while the lens is on.
4. Use `responsibility_get_pid_responsible_for_pid` plus the parent-pid tree to attribute helpers. VERIFIED on WebKit.
5. Polling misses short connections. A 50 ms connection was seen 6 times in 60 with a 500 ms poll. VERIFIED.

## Calls that work, and how failure looks

Tested over 798 processes: 527 own user, 167 root, 104 other system users. All VERIFIED (`probes/limits.py`).

| Call | Own user | Root or other user |
|---|---|---|
| `proc_listallpids` | lists every process | same |
| `proc_pidinfo` flavour 13 `PROC_PIDT_SHORTBSDINFO` | 64 bytes | 64 bytes, works |
| `proc_pidinfo` flavour 17 `PROC_PIDUNIQIDENTIFIERINFO` | 56 bytes | 56 bytes, works |
| `proc_pidpath` | path | path, works |
| `proc_pidinfo` flavours 2, 3, 4, 9 (task, BSD, cwd) | works | returns 0, errno `EPERM` |
| `proc_pidinfo` flavour 1 `PROC_PIDLISTFDS` | works | returns 0, errno `EPERM` |
| `proc_pid_rusage` | 0 | -1, errno `EPERM` |
| `sysctl` `KERN_PROCARGS2` | works | -1, errno `EINVAL`, not `EPERM` |
| `responsibility_get_pid_responsible_for_pid` | pid | -1, errno `EPERM` |

The split is clean: every call worked for all 527 own processes. For anyone else you get name, path, parent and uid, and nothing about CPU, memory or files. A process that exits mid-poll gives 0 with `ESRCH` (seen once). Treat any short return as "not available", never as zero.

Show the text "Owned by the system. macOS does not share its CPU, memory or files." for `EPERM`. Do not draw such a process as idle.

`proc_pidinfo` with flavour 1 returning 0 is ambiguous without errno: it can mean refused or gone. Check errno.

## Struct layouts

Measured with `offsetof` against the macOS 27.0 SDK. VERIFIED. Sizes in bytes, integers little-endian unless noted.

| Record | Call | Size | Fields (offset) |
|---|---|---|---|
| `proc_bsdshortinfo` | pidinfo 13 | 64 | pid 0, ppid 4, comm 16 (16 bytes, cut), uid 36 |
| `proc_uniqidentifierinfo` | pidinfo 17 | 56 | executable uuid 0, unique id u64 16, parent's unique id u64 24 |
| `proc_bsdinfo` | pidinfo 3 | 136 | pid 12, ppid 16, uid 20, name 64, open file count 96, start seconds u64 120, start microseconds u64 128 |
| `proc_taskinfo` | pidinfo 4 | 96 | resident 8, user 16, system 24, threads 84, running threads 88 |
| `rusage_info_v4` | `proc_pid_rusage` flavour 4 | 296 | user 16, system 24, resident 64, footprint 72, start 80, disk read 144, disk written 152 |
| `proc_fdinfo` | pidinfo 1, array | 8 each | fd i32 0, type u32 4 |
| `vnode_fdinfowithpath` | pidfdinfo 2 | 1200 | open flags 0, device 24, inode 32, vnode type 160 (1 = regular file), path 176 (1024 bytes) |
| `socket_fdinfo` | pidfdinfo 3 | 792 | type 176, protocol 180, family 184, kind 256, then below |
| `proc_vnodepathinfo` | pidinfo 9 | 2352 | cwd path 152 |

Inside `socket_fdinfo`: remote port 264 and local port 268 (big-endian u16 in the first two bytes), IP version flag 288 (1 = IPv4, 2 = IPv6), remote IPv6 296, remote IPv4 308, local IPv6 312, local IPv4 324, TCP state 344. Kind: 1 = UDP or raw IP, 2 = TCP, 3 = Unix, 6 = kernel control. TCP state: 1 listen, 4 established.

Descriptor types: 1 vnode, 2 socket, 3 shared memory, 4 semaphore, 5 kqueue, 6 pipe, 7 fsevents, 9 network policy, 10 channel. Type 10 is a private user-space network channel. It has no address.

CPU times are mach ticks, not nanoseconds. Multiply by `numer / denom` from `mach_timebase_info`. VERIFIED: after conversion the spike matched `ps` (0.92 s against 0.92 s). CPU percent is the difference between two polls over wall time.

Use footprint (rusage offset 72) for memory. It is the figure Activity Monitor calls Memory (ASSUMED). Resident size is what `ps` prints. The check script compares resident size.

Flavour 17 is in Apple's [private header](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/proc_info_private.h), where its size is marked as API (SOURCED), so the layout is unlikely to move.

## Matching `lsof` and `ps`

`spikes/data/check.sh` starts a process with a child, an open temp file, IPv4 and IPv6 loopback TCP pairs and a connected UDP socket. VERIFIED, 7 of 7 checks pass: child pids, regular files, the temp file, socket count (7), socket endpoints, resident size (10,816 KiB in both), CPU seconds.

One difference to know about: `lsof` also lists mapped files (`txt` rows: the executable and its libraries). `PROC_PIDLISTFDS` lists only open descriptors. Compare with `lsof -d '^txt,^cwd,^rtd'`. Files that an app opens, reads and closes between polls are not seen by either.

## Network flows that libproc cannot see

Each row was a test program or a separate-profile headless browser making one request. VERIFIED.

| Client | libproc | `lsof -i` | NetworkStatistics framework, no entitlement | `nettop` |
|---|---|---|---|---|
| `URLSession`, HTTP/2 over TCP | nothing, one channel descriptor | nothing | nothing | `tcp4 Established` |
| `URLSession`, HTTP/3 | nothing, one channel descriptor | nothing | nothing | `quic4` |
| `WKWebView` app, in `com.apple.WebKit.Networking` | nothing, one channel | not run | not run | `tcp4` |
| Chromium, TCP | address and port | not run | not run | same flow |
| Chromium, QUIC | connected UDP, remote port 443 | not run | not run | not run |
| BSD sockets (Python) | address and port | same | not run | not run |

So Chromium browsers, Electron apps, Node and command-line tools show up in libproc. Safari, WebKit views and native apps using Apple's networking mostly do not.

On this Mac at test time the difference was small, because its traffic was mostly Electron, Node and command-line tools: 160 own-user flows with a remote end in each source, 3 flows only in `nettop`, across 2 processes. A Mac running Safari and Mail would differ more (ASSUMED).

If only libproc is available, a type 10 descriptor is a hint that there are flows you cannot see. Say "this app also uses a private network channel" and do not print zero connections.

### Why the private framework is not enough

`NetworkStatistics.framework` loads and streams flows without an entitlement. It gave 257 flows with byte counts, round-trip time, pid and effective pid. VERIFIED. But it listed only own-user BSD-socket flows in the tests above, missed the user-space ones, and carried no host name. It adds nothing that `nettop` lacks except faster callbacks.

`nettop` holds the entitlement `com.apple.private.network.statistics` (VERIFIED with `codesign -d --entitlements -`). We cannot sign with it: private entitlements are reserved for Apple (ASSUMED, not tried).

### Reading `nettop`

Command: `/usr/bin/nettop -L 0 -n -x -s 1 -J interface,state,bytes_in,bytes_out`

- `-n` stops name lookups. Always pass it. `-x` gives raw numbers.
- On a pipe the output is held back in 16 KiB blocks. On a pseudo-terminal each sample arrives on time, at 1.02, 2.02, 3.02 s. VERIFIED. Use Blood's `pty` package. It contains `pty.c`, which ships with Blood.
- Output contains no escape codes in this mode. VERIFIED.
- Each sample starts with a header line `,interface,state,bytes_in,bytes_out,`. Then `process name.PID,,,rx,tx,` followed by that process's flows: `tcp4 LOCAL:port<->REMOTE:port,en1,Established,rx,tx,`. Process names can contain spaces and dots, so take the pid after the last dot. IPv6 uses a dot before the port. Listening ends show `*:*`.
- Byte counts are running totals per flow. Subtract the previous sample to get a rate. That drives the pulse of each vein.
- It also lists flows for root and other users (8 flows from 5 such processes in one sample). VERIFIED. libproc cannot do that.
- It works when started by an ad hoc signed `.app` opened through LaunchServices, with no prompt. VERIFIED.
- If our app is killed with `kill -9`, `nettop` exits by itself. VERIFIED.
- One second is the smallest interval tried. Shorter ones are untested.

Risk: this is a text format from an Apple tool and could change. Check the header line at start. If it differs, fall back to libproc sockets and say "Some connections cannot be seen on this version of macOS".

Merge rule: key flows by pid, protocol, local end and remote end. Take the address set from `nettop`, and use libproc sockets for the first frame, since they arrive in milliseconds and `nettop` needs up to about 0.2 s for its first sample.

## Process tree and attribution

Of 525 own-user processes, 426 had pid 1 as parent. Parent walking alone loses all XPC services: 77 of 77 running XPC services had parent pid 1. VERIFIED.

| Method | Result |
|---|---|
| Parent pid | Right for ordinary children: shells, Electron helpers, Node. Finds no XPC services |
| Responsible pid | Attributed 68 of the 426 launchd children to another process. All three WebKit helpers went to their app |
| Bundle path | Only 3 of those 68 live inside the responsible app's bundle. Too weak to use alone |

Examples, all VERIFIED:

- A Chromium browser: 5 descendants by parent, 13 by responsibility. The extra ones are system services working for it: Metal compiler, video encoder and decoder, audio sandbox helper.
- An Electron app: 68 by parent, 87 by responsibility. Most of the extra 19 are command-line tools that are no longer below the app in the parent tree (ASSUMED: their parent exited). Two are system services.
- A WebKit test app: 0 by parent, 4 by responsibility, and its one connection belonged to `com.apple.WebKit.Networking`.
- A terminal: one descendant was not in the responsible set, so responsibility alone is not enough either.

Recommended rule, implemented in `sys.blood` as `members`:

1. Start with the window's owner pid.
2. Add descendants by parent pid. Never walk through pid 1.
3. Add every process whose responsible pid is the owner.
4. Keep the reason for each: `Child` or `Responsible`.

Labels to show:

- `Child`: "Started by this app".
- `Responsible`: "Working for this app, according to macOS".
- Processes shared by many apps, such as the window server or `mDNSResponder`: leave them out and do not guess a share. They are root or other-user processes, so responsibility returns -1.

Known limits, VERIFIED unless marked:

- A program started from a terminal counts the terminal as responsible, and so do its XPC services. A WebKit test program run from a shell had its three helpers attributed to the shell's app, not to itself. Its lens would miss them. Say "macOS credits these helpers to another app" only if you detect that case: the window owner's own responsible pid is not itself.
- An app started directly by another app's process can appear as a child of it. If a child has its own window, stop the walk there (design choice, untested).
- WebKit content processes: responsibility names the app, but not which tab or window. Do not claim a tab.
- The function is private, exported from libSystem, and links from Blood without a shim. About 1.2 microseconds a call. If it is missing on a later macOS, fall back to parent walking and say helpers may be missing.

## Cost

Blood release build, 100 rounds back to back, about 800 processes on the machine. VERIFIED (`./vndata bench PID 100 0`).

| Target | Processes | Descriptors | Snapshot median | Snapshot 95th |
|---|---|---|---|---|
| Small app | 1 | 6 | 1.1 ms | 1.9 ms |
| Terminal | 6 | 50 | 0.9 ms | 1.8 ms |
| Chromium browser | 14 | 162 | 1.2 ms | 1.9 ms |
| Electron app | 100 | 1,312 | 2.5 ms | 4.7 ms |

About 1 ms of each is the whole-machine table pass (0.8 to 1.1 ms median), needed to find new helpers. The rest is per process and per descriptor.

CPU at a steady rate, as a share of one core. Each round does the table pass twice, so these are upper bounds. VERIFIED.

| Target | 250 ms | 500 ms | 1000 ms |
|---|---|---|---|
| Chromium browser | not run | 0.67% | not run |
| Electron app | 2.35% | 1.06% | 0.49% |

`nettop`, one instance, about 250 flows, share of one core over 10 s after a 4 s settle. VERIFIED.

| Options | CPU |
|---|---|
| `-s 1` | 3.1% |
| `-s 2` | 2.9% |
| `-s 1` with two `-p` filters | 1.3% |

Starting `nettop` costs about 0.35 s of CPU for a single sample, so do not launch it per poll. With several copies running at once the figure rose to 9%.

## Recommended intervals

| Work | When the lens is on | Lens off |
|---|---|---|
| CPU and memory of tree members | 250 ms | never |
| Files and sockets of tree members | 500 ms | never |
| Whole-machine table (new helpers) | 1000 ms, and on target change | never |
| `nettop` stream | 1 s samples, start on key press, stop 5 s after release | not running |

Run all of it off the main thread: a 4.7 ms poll is 28% of a 60 Hz frame. Between samples, animate from the last known rate and do not invent new pulses. Lens off means no polling at all, which gives the near-zero idle figure.

Do not filter `nettop` with `-p`: the filter is fixed at launch, and the target changes as the cursor moves.

## What polling misses

60 loopback connections, one every 150 ms, watched by pollers at four rates. VERIFIED (`probes/short_connections.py`).

| Connection life | 100 ms poll | 250 ms | 500 ms | 1000 ms | `nettop` 1 s |
|---|---|---|---|---|---|
| 50 ms | 32 | 13 | 6 | 4 | 6 |
| 500 ms | 60 | 60 | 59 | 30 | 31 |

Put this in the product: "Short connections can come and go between looks". Files opened and closed quickly have the same problem. Endpoint Security would report every event but needs an entitlement from Apple and root ([Apple documentation](https://developer.apple.com/documentation/endpointsecurity)), so it is out (SOURCED for the framework, requirement ASSUMED from memory).

## Pid reuse

Pids go up to 99,999 ([xnu `PID_MAX`](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/proc_internal.h), SOURCED) and then start again. The test Mac's unique process counter was past 15.6 million, so its pids had wrapped more than 150 times since boot. VERIFIED.

Key every process by the unique id from flavour 17 (offset 16), not by pid. It worked for all 807 processes, every user, with no duplicates. VERIFIED. Read it before and after the descriptor pass. If it changed, throw the sample away. This also prevents a CPU spike or negative delta when a pid is reused. The current spike does not do this yet: `sys.blood` returns the start time only.

## Not tested

- Fast user switching and a second logged-in user.
- A sandboxed or notarised build. The design assumes an unsandboxed app (ASSUMED: the App Sandbox would block these calls).
- Behaviour on macOS versions other than 27.0.1.
- `nettop` with a VPN or a content filter active.
