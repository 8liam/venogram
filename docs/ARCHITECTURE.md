# Architecture

One process, three threads while the glass is open, none busy while it is shut. The main thread only draws and handles input. Everything that asks the kernel a question runs elsewhere.

## Packages

A Blood workspace with five members. This layout was checked, tested and built with Blood 0.0.26 before being written down.

```
package.blood          names venogram.main as the program that ships. No sources, not a member
workspace.blood        members: app, anatomy, vitals, model, lab. toolchain: "0.0.26"
model/                 plain types shared by the others. No access to anything
vitals/                libproc, nettop, names. Knows nothing of drawing
anatomy/               places, motion and instances from snapshots. Pure, no access to anything
app/                   AppKit, Metal, Core Text, AVFoundation, input, menu, settings. The entry is venogram.main
lab/                   not shipped: stage windows, a fixed frame for judging the look, the sound maker
scripts/               setup.sh, build.sh, test.sh, check-*.sh, resources/*.sh
```

`lab` may use `app`, but `app` must never depend on `lab`. A package that is not a dependency does not reach the binary, so nothing synthetic can ship. The packages in `spikes` are not members and still build alone. VERIFIED.

Write each `main` as `pub fn main() -> u8 { provide { ... } { ... } }`, with no `needs`. Blood refuses `needs` on the `main` of a workspace member that is not the root package.

Dependencies go one way: `app` uses `anatomy`, `vitals` and `model`. `anatomy` and `vitals` use only `model`. `anatomy` and `model` have `caps: []` and no `ffi`, so the compiler proves that they are pure.

All callbacks from Objective-C live in `app`, the root package. Blood allows `@c_fn` and `Unsafe` there without extra grants.

### Files

| File | Holds | Start from |
|---|---|---|
| `model/model.blood` | `Snapshot` and its parts, `Order`, `Note` | below |
| `vitals/kernel.blood` | libproc bindings and record decoding | `spikes/data/sys.blood` |
| `vitals/tree.blood` | Tree membership and attribution | `members` in the same file |
| `vitals/nettop.blood` | Line parser and stream reader | `spikes/data/flows.blood` |
| `vitals/names.blood` | Address to label, from `ranges.tsv` | `docs/notes/NAMES.md` |
| `vitals/sampler.blood` | The sampling loop and rates | `sampler` in `spikes/lens/main.blood`, `spikes/threads` |
| `anatomy/slots.blood` | Ranking, places, arrivals and departures | `docs/DESIGN.md` |
| `anatomy/motion.blood` | Springs, beats, easing | `spikes/lens/scene.blood` |
| `anatomy/frame.blood` | Instances for one frame | `Scene.build` in the same file |
| `anatomy/words.blood` | Shortening names, rates, sizes | `docs/DESIGN.md` |
| `app/objc.blood` | `Obj`, runtime calls, `ns()`, wake event | `spikes/lens/sys.blood` |
| `app/overlay.blood` | Panels, layers, per-display state | `spikes/lens/main.blood` |
| `app/backdrop.blood` | Private glass and its fallback | `spikes/lens/glass.blood` |
| `app/shader.blood`, `app/render.blood`, `app/text.blood` | Metal source, pipelines, label atlas | same names in `spikes/lens` |
| `app/input.blood` | Hold key, clicks, pointer, window lookup | `spikes/lens/desk.blood` |
| `app/clip.blood` | Clip and icon rendering off screen | `spikes/lens/clip.blood` |
| `app/sound.blood`, `app/menu.blood`, `app/settings.blood` | As named | `spikes/sound`, `spikes/menu` |
| `app/main.blood` | Start-up and the event loop | `spikes/lens/main.blood` |

## Types

```blood
pub enum Link { Root, Child, Responsible }
pub enum Label { ThisMac(str), YourNetwork, Overlay, Network(str), Bare }
pub enum Note { SystemOwned, Gone, FlowsLimited, HelpersElsewhere }

pub struct Proc { id: u64, parent: u64, pid: i32, name: str, path: str, link: Link, readable: bool, cpu: f64, memory: u64 }
pub struct File { id: u64, owner: u64, name: str, folder: str, path: str, quiet: bool }
pub struct Server { id: u64, owner: u64, label: Label, address: str, port: u32, proto: str, count: u32, sent: f64, got: f64 }
pub struct Snapshot { target: i32, seq: u64, at_ns: u64, flows_ready: bool, procs: Vec<Proc>, files: Vec<File>, servers: Vec<Server>, notes: Vec<Note> }

pub enum Order { Watch(i32), Rest, Quit }
```

Add `pub` to the fields that other packages read. `Proc.id` is the kernel's unique process id, not the pid. `File.id` and `Server.id` are 64 bit hashes of the owner's id with the path, or with protocol, address and port. `cpu` is a share of one core. `sent` and `got` are bytes a second. `quiet` marks files that are counted and not drawn.

## Threads

| Thread | Does | At rest |
|---|---|---|
| Main | AppKit loop, input, layout, encoding, commits | Blocked in `nextEventMatchingMask` with no end date |
| Sampler, a pool task | libproc, rates, names, building snapshots | Blocked in `orders.recv()` |
| Flow reader, a pool task | Runs `nettop` on a pseudo-terminal and parses it | Blocked in its own `recv()`, no `nettop` process |

All tasks live in one `scope` around the main loop. On quit the main thread sends `Quit`, cancels the scope's token and joins.

Channels, all `std.sync.Channel`:

- `orders`, main to sampler, capacity 8.
- `flow_orders`, sampler to flow reader, capacity 8.
- `flow_samples`, flow reader to sampler, capacity 2.
- `snapshots`, sampler to main, capacity 2. The sampler uses `try_send` and drops when full. The main thread takes everything waiting and keeps the newest.

The main thread never waits on a channel. It polls `snapshots` with `try_recv` once a frame.

### Sampling rhythm

- On `Watch(pid)`: a full snapshot at once, then CPU and memory every 250 ms, files and sockets every 500 ms, the whole process table every 1000 ms.
- The wait between samples is `orders.recv_timeout`, whose argument is in nanoseconds, so a new order is served within microseconds.
- The flow reader starts `nettop` on the first `Watch` and stops it 5 s after `Rest`. Until its first sample arrives, servers come from libproc sockets.
- CPU is the difference between two samples over the time between them. The first snapshot has no CPU, so take a second one 60 ms later.
- Read the unique id before and after the descriptor pass. If it changed, drop that process from the sample.

## A frame

1. The display link's method posts an application event, and the event loop returns. Nothing is drawn inside the callback.
2. Read the pointer, the key state and any waiting snapshot.
3. Every sixth frame, look up the window under the pointer.
4. `anatomy.step(dt)` and `anatomy.frame(...)` fill four reused arrays: links, dots, words, icon.
5. New strings are drawn into the atlas.
6. In one `CATransaction` with actions off: set the glass's position and scale, encode the frame into the next drawable, `commit`, `waitUntilScheduled`, `present`, commit the transaction.

The budget on this Mac is 16.7 ms. The spike used 0.35 ms at the median and 1.4 ms at the 99th percentile. Keep the 99th under 4 ms, which also fits 120 Hz.

No allocation storms: arrays have fixed capacity and are cleared, not rebuilt. Label strings are made when a value changes, not each frame. Core Foundation temporaries go in one autorelease pool per pass of the loop. Strings used as keys or modes are made once and retained.

## The glass

`Overlay` owns one entry per display: the panel, a container layer 548 points wide, the backdrop layer 500 wide inside it, and a Metal layer on top. The container's position and scale are the only things that change from frame to frame.

- A display is touched when the glass's square crosses its frame. Touched displays draw. Others have their panel ordered out.
- The display link comes from the panel under the pointer. When the pointer changes display, pause the old link and start the new one.
- Rebuild the entries on `NSApplicationDidChangeScreenParametersNotification`. If the glass is open, shut it first.
- Scale comes from the screen. The atlas belongs to a scale, so each distinct scale has its own.

`Backdrop.new` returns an `Option`. It checks for `CABackdropLayer`, `CAFilter` and `CAMeshTransform` by name, and for each filter object. Any gap means the fallback film.

## Opening and shutting

```
Shut -> Waiting        the key went down. Order Watch for the window under the pointer
Waiting -> Open        held for 120 ms and no other key was pressed
Waiting -> Shut        released early, or another key was pressed
Open -> Closing        released
Open -> Frozen         clicked
Frozen -> Closing      cross, hold key, or a click outside
Closing -> Shut        after 170 ms. Order the panels out, show the pointer, pause the link, order Rest
```

Represent this as one enum with the data each state needs, so that no state can hold a stale time.

- The key: a global monitor on `flagsChanged` only wakes the loop. The loop reads `CGEventSourceFlagsState` and compares device bits: right Option `0x40`, right Command `0x10`, left Control `0x01` with left Option `0x20`. No other modifier may be down.
- While open, read the flags each frame. This catches a release that the monitor missed.
- Another key: compare `CGEventSourceCounterForEventType` for key down with its value at the press.
- The display link does not fire while its window is hidden, so `Waiting` uses a dated wait.
- Panels take mouse events while open. While frozen, they take them only when the pointer is inside the disc, checked each frame. A global monitor on left mouse down sees clicks outside.

## Window to process

`windowNumberAtPoint:belowWindowWithWindowNumber:` with our panel's number, then `CGWindowListCopyWindowInfo` for that window when the number changes, and once a second otherwise. A window with a layer below 0 is the desktop, and one owned by the window server is the menu bar. Both count as no window. Our own pid is skipped. Never read `kCGWindowName`.

Any call may return nothing because the window closed or the app quit in between. That is a normal result: the anatomy leaves and the glass stays.

## Private and fragile parts

Each is looked up at run time, so that a missing one cannot stop the app from starting. For C functions use `dlsym` with an `@indirect` call, for classes `objc_getClass`.

| Part | Used for | Without it |
|---|---|---|
| `CABackdropLayer`, `CAFilter`, `CAMeshTransform` | The view through the glass | Drawn film |
| `_CGSDefaultConnection`, `CGSSetConnectionProperty` | Hiding the pointer | The pointer stays visible |
| `responsibility_get_pid_responsible_for_pid` | Finding XPC helpers | Children only, and the foot line says so |
| `nettop` output format | Connections and rates | libproc sockets, and the note about missing connections |

The lens spike links the C functions directly, which would stop the app from launching if one vanished. `spikes/lookup` shows the safe way: `dlsym` returned an address for a private function that exists, the call through it worked, and a made-up name returned 0. VERIFIED. `@indirect` calls need `std.Unsafe`, which `main` provides outside the other services.

## Shims

None of ours. The only C in the build is `pty.c` inside Blood's `pty` package. It exists because starting a process on a pseudo-terminal needs code between `fork` and `exec` that must not allocate.

## Files on disk

- Settings: `NSUserDefaults` under the bundle id `dev.venogram.app`. Keys: `holdKey`, `sound`, `welcomed`.
- Clips: only where the save panel says.
- Nothing else. No logs unless started with `--log`.

## Test hooks

Arguments for checks, documented in the README's development section. They never show synthetic data.

| Argument | Effect |
|---|---|
| `--log FILE` | Writes permission states, timings and counts at exit. Never names, paths or addresses |
| `--seconds N` | Quits after N seconds |
| `--orbit` | Opens the glass and moves it on a path without touching the pointer |
| `--at X Y` | Opens it at a place and holds it there |
| `--pid PID` | Looks at this process instead of the window under the glass |
| `--tour` | Visits the middle of up to eight windows of different apps, 3 s each |
| `--dump FILE` | Writes the last snapshot for `--pid` as tab separated rows, for the comparison with `lsof` and `ps` |
| `--clip FILE`, `--icon FILE` | Exports without a panel |
| `--fallback` | Pretends the private classes are missing |
| `--split` | Treats the display as two halves with a panel each, to test crossing displays on one |
| `--quiet` | No sound |
