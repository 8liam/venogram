# Architecture

One process with six threads, all asleep while the glass is shut. The main thread only draws and handles input. Everything that asks the kernel or WindowServer a slow question runs elsewhere.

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

| File | Holds |
|---|---|
| `model/model.blood` | `Snapshot` and its parts, `Order`, `Note` |
| `vitals/kernel.blood` | libproc bindings and record decoding |
| `vitals/tree.blood` | Tree membership and attribution |
| `vitals/nettop.blood` | Line parser and stream reader |
| `vitals/address.blood`, `vitals/names.blood` | Addresses, and address to label from `ranges.tsv` |
| `vitals/sampler.blood`, `vitals/dump.blood` | The sampling loop and rates, and a snapshot as rows |
| `anatomy/slots.blood` | Ranking, places, arrivals and departures, the shape of the tree |
| `anatomy/motion.blood` | Springs, beats, easing |
| `anatomy/draw.blood`, `anatomy/frame.blood` | Instances for one frame, and the arrays that hold them |
| `anatomy/words.blood`, `anatomy/card.blood` | Shortening names, rates and sizes, and the cards of a frozen glass |
| `anatomy/reel.blood` | The last 8 seconds of a look, to be played again |
| `app/objc.blood` | `Obj`, runtime calls, `ns()`, wake event |
| `app/overlay.blood`, `app/backdrop.blood` | Panels, layers and per-display state, and the private glass with its fallback |
| `app/shader.blood`, `app/render.blood`, `app/text.blood`, `app/picture.blood` | Metal source, pipelines, label atlas, drawing off screen |
| `app/input.blood`, `app/scout.blood` | Hold key, clicks and the window under a point, and the worker that finds owners, names and icons |
| `app/glass.blood`, `app/freeze.blood` | The states of the glass and one frame of it, and what the mouse does once it is frozen |
| `app/clip.blood`, `app/icon.blood` | Writing a video, and drawing the app icon |
| `app/sound.blood`, `app/menu.blood`, `app/dialogs.blood`, `app/settings.blood` | As named |
| `app/session.blood` | Menu choices, saving a clip and the first launch |
| `app/guard.blood` | Ends the app when the glass is stuck |
| `app/options.blood`, `app/stats.blood` | Arguments and measurements for checks |
| `app/main.blood` | Start-up, threads and the event loop |

`scripts/resources/` makes what the bundle holds besides the program: `icon.sh`, `ranges.sh` and `sounds.sh`.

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
| Scout, a pool task | Owner of a window, app name and icon | Blocked in `asks.recv()` |
| Cutter, a pool task | Plays a reel again and writes the clip | Blocked in `clips.recv()` |
| Guard, a pool task | Expects a sign of life twice a second while the glass is open | Blocked in `pulses.recv()` |

The guard exists because a frame is handed to WindowServer, and on a Mac that is out of memory that call was seen twice not to return. A glass that hangs over the desktop with the pointer hidden is the worst thing this app could do, so after 3 seconds of silence the guard ends the process. macOS then takes the panels away and shows the pointer. `scripts/check-screen.sh stuck` stops the main thread on purpose to test it.

All tasks live in one `scope` around the main loop. On quit the main thread sends `Quit`, cancels the scope's token and joins.

Channels, all `std.sync.Channel`:

- `orders`, main to sampler, capacity 8.
- `flow_orders`, sampler to flow reader, capacity 8.
- `flow_samples`, flow reader to sampler, capacity 2.
- `asks` and `finds`, main to scout and back, capacity 8 and 4.
- `clips`, main to cutter, capacity 1.
- `pulses`, main to guard, capacity 8.
- `snapshots`, sampler to main, capacity 2. The sampler uses `try_send` and drops when full. The main thread takes everything waiting and keeps the newest.

The main thread never waits on a channel, except to tell the guard that the glass is shut. It polls `snapshots` with `try_recv` once a frame.

### Sampling rhythm

- On `Watch(pid)`: a full snapshot at once, then CPU and memory every 250 ms, files and sockets every 500 ms, the whole process table every 1000 ms.
- The wait between samples is `orders.recv_timeout`, whose argument is in nanoseconds, so a new order is served within microseconds.
- The flow reader starts `nettop` once a press has lasted 120 ms and stops it 5 s after `Rest`. Until its first sample arrives, servers come from libproc sockets.
- CPU is the difference between two samples over the time between them. The first snapshot has no CPU, so take a second one 60 ms later.
- Read the unique id before and after the descriptor pass. If it changed, drop that process from the sample.

## A frame

1. The display link's method posts an application event, and the event loop returns. Nothing is drawn inside the callback.
2. Read the pointer, the key state and any waiting snapshot.
3. `anatomy.step(dt)` and `anatomy.frame(...)` fill seven reused arrays: bones, veins, marks, icon, words, plates and notes.
4. New strings are drawn into the atlas. Each label place has a cell of its own, so nothing is ever packed again.
5. In one `CATransaction` with actions off: set the glass's position and scale, encode the frame into the next drawable, `commit`, wait until it is scheduled, `present`, commit the transaction.
6. Every third frame, after the picture is on its way, look up the number of the window under the glass. A new number goes to the scout.

`waitUntilScheduled` has no limit, so step 5 reads the buffer's `status` instead, for 25 ms at most. When another program fills the GPU a frame can take longer than that, and it is left out.

The budget on this Mac is 16.7 ms. The app uses 0.66 ms at the median and 1.6 ms at the 99th percentile. Keep the 99th under 4 ms, which also fits 120 Hz.

No allocation storms: arrays have fixed capacity and are cleared, not rebuilt. Label strings are made when a value changes, not each frame. Core Foundation temporaries go in one autorelease pool per pass of the loop. Strings used as keys or modes are made once and retained.

## The glass

`Overlay` owns one entry per display: the panel, a container layer 640 points wide, two backdrop layers inside it, one for the film and one for the rim, and a Metal layer on top. The container's position and scale are the only things that change from frame to frame.

- A display is touched when the glass's square crosses its frame. Touched displays draw. Others have their panel ordered out.
- The display link comes from the panel under the pointer. When the pointer changes display, pause the old link and start the new one.
- Rebuild the entries on `NSApplicationDidChangeScreenParametersNotification`. If the glass is open, shut it first.
- Scale comes from the screen. The atlas belongs to a scale, so each distinct scale has its own.

`Renderer.paint` draws a frame in three passes. The first two add every vessel to a texture of densities, one for bones and one for veins, in half floats and with additive blending: `exp(0.6 * (radius - distance))`, and the same times radius, traffic and brightness. The third draws the glass: `fs_lens` takes the logarithm of a density, which is the depth below the surface of all vessels together, gets the slope from its neighbours, and lights it. Marks, icon, words, plates and notes follow in that pass. The two textures belong to the pane, and a clip or a picture has its own.

The sideways sway of a vessel is worked out twice, in the shader and in `Curve.at`, because twigs start on it. Change both together.

The film's backdrop is a square with round corners, blurred and dimmed. The rim's is a mesh of 120 by 5 quads that takes its view from up to 28 points further in and 8 further out. Before a panel is ordered out its layers are shrunk to nothing, see DECISIONS.md, entry 49.

`backdrop()` returns an `Option`. It checks for `CABackdropLayer`, `CAFilter` and `CAMeshTransform` by name, and for each filter object. Any gap means the fallback film.

## Opening and shutting

```
Shut -> Waiting        the key went down. Order Watch for the window under the pointer
Waiting -> Open        held for 120 ms and no other key was pressed
Waiting -> Shut        released early, or another key was pressed
Open -> Closing        released
Open -> Frozen         clicked
Frozen -> Closing      cross, hold key, or a click outside
Closing -> Shut        after 170 ms, or 450 ms towards the menu bar item. Order the panels out, show the pointer, pause the link, order Rest
```

Represent this as one enum with the data each state needs, so that no state can hold a stale time.

- The key: a global monitor on `flagsChanged` only wakes the loop. The loop reads `CGEventSourceFlagsState` and compares device bits: right Option `0x40`, right Command `0x10`, left Control `0x01` with left Option `0x20`. No other modifier may be down.
- While open, read the flags each frame. This catches a release that the monitor missed.
- Another key: compare `CGEventSourceCounterForEventType` for key down with its value at the press.
- The display link does not fire while its window is hidden, so `Waiting` uses a dated wait.
- Panels take mouse events while open. While frozen, they take them only when the pointer is inside the disc, checked each frame. A global monitor on left mouse down sees clicks outside.

## Window to process

`windowNumberAtPoint:belowWindowWithWindowNumber:` with our panel's number on the main thread, then `CGWindowListCopyWindowInfo` for that window on the scout when the number changes, and once a second otherwise. A window with a layer below 0 is the desktop, and one owned by the window server is the menu bar. Both count as no window. Our own pid is skipped. Never read `kCGWindowName`.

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

Arguments for checks. The README's development section links here. They never show synthetic data.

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
| `--reduced` | Reduced motion, whatever the Mac is set to |
| `--pick TAGS` | Chooses these entries of the menu, one a second |
| `--folder DIR` | Saves clips there without a panel |
| `--stall` | Stops the main thread for 20 s while the glass is open, to try the guard |
| `--unplug` | With `--split`: one half goes away while the glass is open, and the notice of changed displays is posted |
