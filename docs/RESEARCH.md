# Research

Labels: VERIFIED means a program was run on the test Mac and gave this result. SOURCED means it was read in the file or page named. ASSUMED means neither.

Test Mac: Apple M6, 32 GB, macOS 27.0.1 (26A434), Xcode 27.3, one 1920x1080 display at 60 Hz and scale 1. Runs are from 2026-12-30. Commands are in [spikes/README.md](../spikes/README.md). The three source notes with full tables are [notes/DATA.md](notes/DATA.md), [notes/NAMES.md](notes/NAMES.md) and [notes/COMPETITION.md](notes/COMPETITION.md).

## Short answers

| Question | Answer | Label |
|---|---|---|
| Can the overlay be written in Blood alone? | Yes. AppKit, Core Animation, Metal, Core Text and AVFoundation all work with no Objective-C file | VERIFIED |
| Can the glass bend what is behind it without Screen Recording? | Yes, live, through a private WindowServer backdrop layer | VERIFIED |
| Can holding a key open it without a permission prompt? | Yes, with a modifier key | VERIFIED with posted events |
| Can it find the window and its owner without a permission? | Yes | VERIFIED |
| Does it hold 60 frames a second? | Yes. 530 of 530 frames on time with all data collection running | VERIFIED |
| Does it cost anything when closed? | 0 wakeups in 12 s | VERIFIED |
| Can it export a clip without a permission? | Yes, but without the window behind the glass | VERIFIED |
| Is all the data available without root? | For the person's own processes, yes. For system processes, only names and parents | VERIFIED |
| Can servers be named locally? | A network can be named for about three quarters of popular services. The service itself cannot | VERIFIED |
| Does the same thing exist already? | None was found in three searches | SOURCED |

## The permission trap

A program started from a terminal inherits the terminal's grants, so a test there proves nothing. Every "no permission" claim below comes from an ad hoc signed bundle with its own identifier, started with `open`, that logged `CGPreflightScreenCaptureAccess`, `AXIsProcessTrusted` and `CGPreflightListenEventAccess` as false while the feature worked. VERIFIED for the glass, the key, the window lookup, the click, the hidden pointer, `nettop` and the clip export.

## A. Blood

Version 0.0.26, tag `v0.0.26`, commit `5e39bf1df33b6f948a10ad29dc8060682bf0233d`. The archive checksum in `blood.lock` equals the line in the release's own `SHA256SUMS.txt`. `scripts/setup.sh` downloads and checks it, and refuses a changed checksum. VERIFIED.

What works, all VERIFIED in `spikes/lens`:

- `extern service` with `@objc("selector:")` and `@objc_class("Class")` calls any Objective-C API. A one-field `@repr(transparent)` struct over `u64` is enough as an object handle. Use `Option` of it for nullable results.
- Structs go by value with `move`, out parameters with `mut`, flat arrays with `@ptr`.
- A class can be built at run time with `objc_allocateClassPair` and `class_addMethod`. The method body is a Blood function marked `@c_fn("name")`, whose address comes from `@c_symbol("name")`. The name must also be in `ffi.symbols`.
- Blocks come from `@objc_block("repeatable")` with Blood's `objc` package. This is the only reason to depend on that package.
- Metal shaders compile from a string at launch in 1 to 2 ms when cached by the system, 52 and 95 ms on first sight of a new shader.
- A pool thread can sample while the main thread runs the AppKit loop inside the same `scope`. Snapshots cross on a `std.sync.Channel`.
- Binary size is about 340 KB. Builds take 1 to 3 s.

What to know:

- Every selector, class and C symbol must be listed in `ffi.symbols` in `package.blood`. `blood check` does not notice a missing one. `blood build` does.
- Math is in `std.f64`. `Vec.remove` can fail, so give it a fallback with `??`.
- A run loop mode string must be `kCFRunLoopDefaultMode`. Core Foundation matches `kCFRunLoopCommonModes` by address, so a string with the same text never fires. VERIFIED: the display link was silent until the mode changed.
- `blood check` for a whole workspace refuses 8 functions inside the `objc` package. The package README says to check the entry file instead. VERIFIED.
- `blood fmt` does not exist yet. `blood lint` does.

Packages read and not used:

| Package | Why not |
|---|---|
| `pkg/ui` | It has overlay windows, but its canvas is limited to 256 strokes and 128 triangles, its glass covers a whole window, and its hotkeys report the press only, not the release. SOURCED from `pkg/ui` |
| `pkg/motion` | Pure and good. The lens needs two springs and one cubic, which are 15 lines. SOURCED |
| `pkg/audio` | Pure and good. Four short tones need 30 lines. SOURCED |

## B. The lens

### Window

One borderless, non-activating `NSPanel` the size of the display, transparent, level 1000, with the collection behaviour `canJoinAllSpaces | stationary | ignoresCycle | fullScreenAuxiliary`. The panel never moves. Inside it one layer holds the glass, and each frame sets that layer's position. VERIFIED:

- It shows over the desktop, over other apps, and over another app's full-screen Space ([evidence](evidence/lens-fullscreen.png)).
- After release the display is pixel for pixel what it was. The largest difference between captures before and after was 0 of 255.
- With `ignoresMouseEvents` on, clicks pass through. With it off, a click made while the glass was open reached the glass, and the window below got none.

Across displays: UNTESTED. The Mac has one display. The design uses one panel per display, because a window cannot span displays when each has its own Spaces (ASSUMED).

### Hold key

| Approach | Result from a clean bundle |
|---|---|
| `NSEvent` global monitor for `flagsChanged` | Fires for right Option press and release, key code 61, flag bit `0x40`. No prompt. VERIFIED with posted events |
| `CGEventSourceFlagsState` polled | Shows the same bit, 5 to 7 ns a call. VERIFIED |
| `CGEventSourceKeyState(61)` | Did not report the modifier. VERIFIED |
| Carbon `RegisterEventHotKey` | Registers, but no event arrived for a posted F19. VERIFIED, not needed |

The monitor wakes the app, then the app reads the flag state. This costs nothing at rest. Holding for 120 ms opens the glass, a 60 ms tap does not, and another key pressed during the wait cancels it. `CGEventSourceCounterForEventType` for key presses detects that other key without seeing which one it was. VERIFIED, three gestures, one opening.

A physical key press is UNTESTED, because nobody was there to press one. Events were posted at the HID level, which is the entry point real keys use (SOURCED: the event tap comment in the SDK header `CoreGraphics/CGEvent.h`). The comment in `AppKit/NSEvent.h` says key-related events reach a global monitor only for trusted apps (SOURCED). That holds for key presses. It did not hold for `flagsChanged`.

### Window under the pointer

`[NSWindow windowNumberAtPoint:belowWindowWithWindowNumber:]` with our own window number skips the overlay and any window that ignores the mouse. `CGWindowListCopyWindowInfo` for that one number gives owner pid, layer and bounds. VERIFIED: over a synthetic window it returned the right pid, layer and size. The pair takes 0.40 to 0.65 ms, so call it 10 times a second, not every frame. Window titles are not read, since they need Screen Recording (SOURCED).

### Glass

| Kind | Result |
|---|---|
| `NSGlassEffectView`, clear and regular | Live, no permission. At 260 to 400 points it is a muddy grey blur with nothing legible. VERIFIED |
| `NSVisualEffectView` behind the window, with a round mask | Live, no permission, plain blur. VERIFIED |
| `CABackdropLayer` with `CAFilter` and `CAMeshTransform` | Live, sharp, no permission. True refraction, and any window turns into a glowing blue negative. VERIFIED |
| Drawn film only | No view of the window. Always works. VERIFIED |

The third is private API. It is the difference between a grey disc and X-ray glasses, so it is the main look, and the drawn film is the fallback. The app never reads a pixel: WindowServer does the work.

The chain that works on both light and dark windows is Gaussian blur of radius 1, then `luminanceCurveMap` with values 0, -0.4, 1.9, 0, then a `colorMatrix` tint. The curve sends flat black and flat white both to dark, so only edges and type glow. Pictures: [light window](evidence/lens-light.png), [dark window](evidence/lens-dark.png), [filter grid](evidence/glass-filters.png).

Dead ends, all VERIFIED:

- `displacementMap` on the backdrop, through a mask image and through a named sublayer: the layer vanishes both times.
- The `curves` filter: orange cast.
- The backdrop's `zoom` property: content shrinks and moves.
- A round mesh whose centre is one point: WindowServer drew spikes across the whole display until the app was killed. Use a square grid squeezed onto the disc, where every cell keeps a real area.
- `cornerRadius` does not clip a layer that has a mesh. The mesh itself is the disc.
- A bend stronger than 1/(power + 1) turns back on itself and mirrors the text at the rim.
- Fading the layer's opacity: the unfiltered window shows through and looks muddy. Shrink the glass instead.

### Pacing

The position, the backdrop and the Metal picture change in one `CATransaction` with `presentsWithTransaction`, so they never separate.

Two methods. Inside: gaps between `CADisplayLink` timestamps, a gap over 1.5 periods counts as missed, and a commit after the target time counts as late. Outside: a second program recorded the display with ScreenCaptureKit and found a marker at the centre of the glass in each frame.

| Run | Frames on time | Missed | CPU per frame, median and 99th | GPU median |
|---|---|---|---|---|
| Full look, moving, sampler and `nettop` running | 530 of 530 | 0 | 0.35 and 1.40 ms | 0.12 ms |
| Full look, moving, sampler only | 531 of 531 | 0 | 0.32 and 1.50 ms | 0.12 ms |
| Full look at twice the resolution | 290 of 290 | 0 | 0.34 and 4.16 ms | 0.33 ms |
| Over a full-screen app, during the Space change | 528 of 529 | 1, 36 ms | 0.36 and 1.93 ms | 0.12 ms |
| The same, second run from a fresh copy | 530 of 530 | 0, with 2 late commits | not kept | not kept |
| Plain glass, following the pointer | 510 of 510 | 0 | 0.34 and 0.82 ms | 0.03 ms |

Outside check: 295 frames in 4.90 s where 294 were expected, no gap. Following the pointer: 359 frames in 5.97 s where 358 were expected, no gap, and the glass trailed the pointer by 19 ms. VERIFIED on the plain glass.

`presentedTime` returns 0 for drawables presented in a transaction, so it cannot be used to measure pacing here. VERIFIED.

Process CPU while open: 4.0% of one core for the glass, 7.7% with the sampler and `nettop` reader. VERIFIED. Heap allocations made by Blood after warm-up were between 0 and 45 in a whole run. VERIFIED.

120 Hz is UNTESTED. The 99th percentile frame of 1.4 ms fits in 8.3 ms.

### Idle

With the panel ordered out and the display link paused, the app blocks in `nextEventMatchingMask`. In 12 s it woke 0 times and used 7.7 ms of CPU including start-up. A worker thread waiting on a channel used 0.11 ms in 5 s. VERIFIED. The display link fires only while its window is on screen, so the hold delay needs a timed wait. VERIFIED the hard way.

### Pointer

`CGDisplayHideCursor` works from a background app after setting the private connection property `SetsCursorInBackground`. Another program saw the pointer as hidden. It came back on normal exit and after `kill -9`. VERIFIED.

### Clip export

The scene is drawn again into pixel buffers and written with `AVAssetWriter`: 300 frames at 1080x1080, H.264, in 0.99 s, from the clean bundle. VERIFIED ([frame](evidence/clip-frame.png)). The window behind the glass is missing, because reading it needs Screen Recording.

### Sound

Four tones are made in Blood and written as WAV. `NSSound play` blocked the main thread for 9 to 126 ms, which would drop frames as the glass opens. `AudioServicesPlaySystemSound` took 0.08 to 0.14 ms. VERIFIED with silence. How the tones sound to a person is UNTESTED.

### Menu bar

`NSStatusItem` with a menu, ticks and actions works in Blood. VERIFIED through AppKit's own action path. The menu was not opened on screen.

## C. Data

Full tables in [notes/DATA.md](notes/DATA.md). The points that shape the product:

- For the person's own processes, libproc gives tree, CPU, memory, files and sockets with no prompt. For others it gives name, path, parent and user only. VERIFIED over 798 processes.
- Connections made through Apple's networking stack do not appear in libproc or `lsof`. They do appear in `/usr/bin/nettop`, with byte counts. VERIFIED by the data scout, and again by the orchestrator with a separate test.
- `nettop` streams once a second through a pseudo-terminal, from the clean bundle, beside the running glass. It exits with the app. VERIFIED again here: one child, stream ended cleanly, none left.
- XPC services are found by responsible pid, ordinary children by parent pid. Both are needed. VERIFIED.
- A snapshot of an app with 100 processes takes 2.5 ms at the median, and up to 12.4 ms beside the glass. It must not run on the main thread. VERIFIED.
- Polling misses short connections: a 50 ms connection was seen 6 times in 60 at one poll every 500 ms. VERIFIED.
- Pids are reused. Key processes by the kernel's unique id. VERIFIED that every process has one.

The scout's seven checks against `lsof` and `ps` were rerun here and passed. VERIFIED.

## D. Names

Full policy in [notes/NAMES.md](notes/NAMES.md). Look nothing up. Use loopback, private ranges and a bundled table of ranges that providers publish, 8,981 rows. The table named a network for 82 of 112 popular services. Reverse DNS named the actual service for 4 of 112, and every query tells a resolver what the person's apps talk to. VERIFIED. Expect a bare address for about one popular service in four.

## E. Similar products

See [notes/COMPETITION.md](notes/COMPETITION.md). Others show the same facts in a table, a map or a menu. None found puts them on the window. The nearest are ProcessSpy, where a click on a window opens a table, and NetMute, which uses the name "App X-Ray" for a privacy grade. SOURCED from their pages. None was run.

So: spend the effort on the hold, the dissolve and the release. Ask for nothing on first launch. Do not add blocking, history, alerts or grades. Do not use the words "App X-Ray" as a feature name.

## Still ASSUMED or UNTESTED

None of these is needed for the core lens on this Mac.

| Item | State |
|---|---|
| A physical press of the hold key | UNTESTED, posted events only |
| Password fields with secure input | ASSUMED that the key may not register there. The glass then stays shut |
| Second display, and unplugging one | UNTESTED, no second display |
| 120 Hz and scale 2 displays | UNTESTED on a real one. Cost at scale 2 was measured |
| macOS versions other than 27.0.1 | UNTESTED. The private classes are looked up by name and may be missing |
| Sound judged by ear | UNTESTED |
| Memory figure equals Activity Monitor's | ASSUMED that both use the footprint |
| `nettop` with a VPN or content filter | UNTESTED |
