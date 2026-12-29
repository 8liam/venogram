# Design

One direction: an X-ray film seen through thick glass. The window turns into a cold blue negative of itself, and the app's inside glows on top. Blue is the app. Red is what leaves it.

The look exists and runs in `spikes/lens`. Where this file and the spike differ, this file wins. Pictures: [over a light window](evidence/lens-light.png), [over a dark window](evidence/lens-dark.png), [on a desktop](evidence/lens-on-desktop.png), [opening and closing](evidence/open-and-close.png), [clip frame](evidence/clip-frame.png). The data in them is synthetic.

Lengths are points. Colours are sRGB. Coordinates start at the heart, x to the right and y up. Times are in seconds from the moment the glass opens.

## Colours

| Name | Value | Use |
|---|---|---|
| Bone | `#80E0FF` | Process nodes and the links between them |
| Paper | `#A8DBED` | File nodes and filaments |
| Vein | `#FF3D2B` | Connections |
| Vein light | `#FFDBCC` | Added on the vein's centre line, pulses and growing tip |
| Server | `#FF8061` | Server nodes |
| Cool text | `#E6FAFF` | App, process and file names |
| Muted text | `#80BDD4` | CPU and memory line, folders, notes |
| Warm text | `#FFE6DB` | Server names |
| Soft text | `#FAA894` | Addresses and rates |
| Heart halo | `#1A5266` | Behind the app icon, alpha 0.9 |
| Film | `#010407` | The dark in the glass |
| Clip background | `#04070A` | Behind the glass in a clip |

Set the Metal layer's colour space to sRGB, so wide displays do not oversaturate the red.

## Glass

- Diameter 500, radius 250. The drawing area adds 24 on each side for the shadow.
- What lies behind is magnified 1.05 times in the middle and pressed together at the rim. For a point at radius r (0 to 1), the glass shows the window at `r * 0.95 * (1 - 0.135 * r^6)`. Use a 28 by 28 mesh.
- Filters on the backdrop, in order: `gaussianBlur` radius 1; `luminanceCurveMap` values 0, -0.4, 1.9, 0 and amount 1; `colorMatrix` with rows (0.126, 0.248, 0.046), (0.240, 0.472, 0.088), (0.285, 0.560, 0.105).
- Film over that: alpha 0.70 out to 0.62 of the radius, falling to 6 percent of that at 0.97. In fallback mode the alpha is 0.92.
- Rim: a bright line 1.1 from the edge, strongest at the upper left, with a weaker one at the lower right. A soft sheen between 0.82 and 0.99 of the radius. Red, green and blue lines at 2.6, 3.8 and 5.0 from the edge, faint, for dispersion.
- Shadow: black, alpha 0.40, 7 lower than the glass, gone within 19.
- Film grain of 1.4 percent, changing 14 times a second.

The fragment shader `fs_lens` in `spikes/lens/shader.blood` is the exact form of the last four points.

Everything drawn inside the glass passes through the same bend, so veins curve at the rim as the window does. Labels move with their node and are not bent. They sit on whole pixels.

## Type

SF Pro with fixed-width digits, from `monospacedDigitSystemFontOfSize:weight:`.

| Style | Size | Weight | Use |
|---|---|---|---|
| Title | 17 | 0.40 | App name |
| Strong | 12.5 | 0.30 | File and server names |
| Body | 12 | 0.23 | Process names, the CPU and memory line, messages |
| Small | 10.5 | 0.23 | Folders, addresses, rates, notes |

Behind each label is a soft dark patch, alpha 0.58, with no visible edge. Names longer than 20 characters lose their middle: `Library Cach...ervice`. Use three full stops.

## Layout

Fixed places, filled in order of rank. An item keeps its place until it leaves.

- Heart: the app icon, 58 wide, at (0, 4). It is shown half as film and half in its own colours. Name centred 50 below the heart's centre, CPU and memory 66 below. Both numbers are totals for the whole tree: `CPU 22%  312 MB`. CPU is a share of one core and can pass 100.
- Processes, by CPU: (26, 74), (22, -98), (-28, 117), (-26, -140), (14, 160), (36, -165). Name centred below the node, its box 19 plus the radius lower. Radius is 3.4 plus up to 3.4 for memory: `3.4 + 3.4 * clamp(log2(1 + memory / 64 MB) / 5, 0, 1)`.
- Files, newest first: y of 34, -14, 82, -62, 128, -112. x is `-0.62 * sqrt(178^2 - y^2)`. Name and folder are right aligned and end 10 to the left of the node.
- Servers, by rate and then by number of connections: y of -6, -58, 46, -110, 100. x is `0.496 * sqrt(178^2 - y^2)`. Name and detail are left aligned and start 11 to the right.
- What does not fit is counted in Small, muted text at the foot of the glass: `+4 processes  +31 files  +2 servers`, centred, with its box 222 below the heart. This is the foot line. Leave out any part that is zero.

Links: heart or parent to process, Bone, width 1.05. Process to file, Paper, width 0.55. Process to server, Vein, 1.55 for the first strand and 0.85 for the rest. All are cubic curves. Files and servers leave the process sideways and arrive sideways, with control points 0.55 of the horizontal distance away, at least 12 and at most 52 for files or 46 for servers. Every link drifts sideways by up to 2 points in a slow wave, less on links shorter than 110.

A vein has one strand per connection, up to five. Connections from one process to the same address and port share a vein.

Which items get in:

- A process enters the picture when its CPU, averaged over two seconds, beats the lowest shown one by half for one second. This stops flicker.
- Files under `/System`, `/usr`, `/Library/Apple`, `/private/var/db` and `/dev` are only counted.
- Listening sockets are not drawn. Loopback connections rank after all others.

## Depth and drift

The anatomy follows the glass on a critically damped spring with a rate of 4.6 per second, and never trails by more than 58. While it trails, files shift by 0.90 of the offset and servers by 1.08, which gives depth.

## Life

- Beat: each process has a double beat, strong then soft, at `0.55 + 2.1 * cpu` beats a second, where cpu is a share of one core, at most 1. Its strength is `min(1, 2.2 * cpu)`. On a beat the node grows by up to 18 percent, or 5 for the heart, brightens, and sends out one ring. Under 5 percent CPU there is no ring.
- Pulses: three per vein. Bytes sent travel outward at 0.50 of the vein a second, bytes received travel inward at 0.42. Brightness is `clamp(log10(1 + rate / 100) / 4, 0, 1)` with the rate in bytes a second. No traffic, no pulse.
- New file: its node flashes white, sends one ring over 0.7 and settles in about 2 seconds.
- New server: the vein grows out from its process in 0.46, then the node flashes and the label fades in.
- Gone: the link runs back to its process in 0.25 while the label fades in 0.12. The place is free after that.

Between samples, motion continues from the last known rate. Nothing new is invented.

## Opening

The hold must last 0.12 before anything shows. Sampling starts at the press, so data is ready.

| Part | Starts | Lasts |
|---|---|---|
| Glass grows from nothing at the pointer | 0 | Spring of 17 per second, damping 0.74, about 0.35 with one small overshoot |
| Heart | 0.04 | 0.26, passes full size and settles |
| App name and numbers | 0.18 | 0.16 |
| Links to processes, one after another | 0.10, then every 0.03 | 0.20, node 0.14 later, name 0.24 later |
| Files | 0.18, then every 0.02 | 0.30, node and name 0.22 later |
| Servers | 0.24, then every 0.05 | 0.46, node and name 0.34 later |

The picture is complete by 0.8. An item whose data comes later plays the same motion when it arrives.

## Closing

On release the links run back and the labels fade within 0.11. The glass shrinks by `1 - s^3` over 0.17 and is gone. Do not fade the glass, because the plain window shows through and looks muddy. Then the panel is ordered out, the pointer returns, and the desktop is exactly as it was.

## Moving to another window

When the window under the pointer has been a different one for 0.08, the old anatomy leaves as in closing, in 0.12, and the new one opens as above without the glass growing again.

## Freezing

A click while holding freezes the glass where it is. The key can be let go.

- Motion slows to 0.12 of its speed over 0.40. Sampling stops.
- A steady white ring, 1.5 wide at alpha 0.85, appears 5 inside the rim.
- The foot line says `Frozen 14:02:07`.
- The pointer returns. Two round buttons, 28 wide, sit near the lower rim, at (-140, -167) and (140, -167): a down arrow for `Save clip` and a cross for `Close`. Their names appear in Small text on hover.
- Resting on a node or label for 0.10 lights its links to full and dims the rest to 0.35. A card 250 wide opens beside it, inside the glass: background `#04090F` at 0.94, a 1 point Bone line at 0.25, corner radius 10, padding 12. It fades in over 0.12.
- Scrolling over the glass swaps the files or servers for the next six or five, on the side the pointer is on.
- Close with the cross, a press of the hold key, or a click outside the glass.

What the card says:

| Item | Lines |
|---|---|
| Process | Name. Pid. CPU and memory. `Started by this app` or `Working for this app, according to macOS`. Path |
| File | Name. Full path, middle cut to two lines. `Open in Renderer` |
| Server | Label. Address, port and protocol. `3 connections from Networking`. Rates in and out. For a range label: `This address is in a range Amazon publishes. Venogram cannot see which service it is.` Always last: `Shows where it connects, not what it sends.` |

## Words in the glass

| Situation | Text | Where |
|---|---|---|
| No window under the pointer | `Move over a window` | Middle |
| Owned by the system | `Owned by the system.` and below it `macOS does not share its CPU, memory or files.` | Under the heart's name |
| The app quit | `This app has quit`, then the anatomy leaves after 1.0 | In place of the CPU line |
| No connections, once `nettop` has answered | `No open connections seen` | Right column |
| `nettop` missing or changed | `Some connections cannot be seen on this version of macOS` | Right column, first free place |
| Helpers credited elsewhere | `Some helpers belong to another app` | Foot line for the first 2.0, then the counts |
| Vein with no traffic | `idle` in place of the rate | Second line of the server |

Messages are Body, Muted. In the right column they are Small and broken into lines of at most 22 characters, 13 apart, starting 108 to the right of the heart. Never write "spying", "phoning home", "suspicious" or a grade.

Labels for servers: `This Mac` with the process at the other end, `Your network`, `Private overlay or carrier network`, `Amazon AWS network`, or the bare address. The address and rate are on the second line: `198.51.100.7  4 KB/s`. When the first line is already the address, the second line is the port: `port 443  4 KB/s`. Rates have at most three digits: `850 B/s`, `4 KB/s`, `1.2 MB/s`. Under 50 bytes a second it is `idle`.

## Sound

Four quiet tones, made in Blood at build time from the partials in `spikes/sound/main.blood` and stored as 48 kHz, 16 bit, mono WAV.

| Sound | When | Tones in Hz | Length | Peak |
|---|---|---|---|---|
| Open | The glass appears | 1318.5, 1979, 3514 and 98 rising | 0.42 | -16 dB |
| Close | Release | 987.8, 1482 and 123, all falling | 0.24 | -20 dB |
| Vein | A server appears after 0.9 | 659.3 and 1321 | 0.30 | -27 dB |
| File | A file appears after 0.9 | 2093 and 3140 | 0.09 | -31 dB |

At most one Vein sound every 0.25 and one File sound every 0.15. Nothing sounds for items that were there at opening. Sound is on at first launch and has one switch in the menu.

## Menu bar

The symbol `waveform.path.ecg` as a template image. The menu:

1. `Hold right Option over a window` (greyed, and follows the chosen key)
2. `Hold key`, with a submenu: `Right Option`, `Right Command`, `Control and Option`
3. `Sound`, with a tick
4. `Save last look as a clip...` (greyed until the glass has been open once)
5. `What Venogram can see...`
6. `Quit Venogram`

There is a line between 1 and 2, between 4 and 5, and between 5 and 6. Item 5 opens a plain alert with this text:

> Venogram shows processes, open files and connections that macOS shares about your own apps. It looks about twice a second, so files and connections that come and go quickly can be missed. It shows where an app connects, never what it sends. Networks are named from a table made on (date). Nothing leaves this Mac.

## First launch

No window and no tour. The glass opens by itself at the pointer, over whatever is there, with the real data of that window. The foot line says `Hold right Option to look inside`. It stays for 8 seconds or until the key is held once. If it closes on its own, it shrinks towards the menu bar item instead of the pointer. This happens once.

## Reduced motion

When macOS asks for reduced motion, the glass fades its contents in over 0.12 at full size, links appear whole, waves stop, and beats change brightness but not size.

## Clip

1080x1080, 60 frames a second, H.264, up to the last 8 seconds of the last look, starting with the glass opening if that is within reach. The glass fills the frame less 24 points of margin, on the clip background. `Venogram` in Small, muted text at the lower right. The save panel says: `The clip shows names of processes, files and addresses. It does not show your windows.` The suggested name is `Venogram clip`, and the folder is the last one used.

## App icon

The glass itself, drawn by the app's own renderer: a rounded square in `#04070A` to `#0B1A24` from top to bottom, the glass at 0.80 of the width, the heart as a plain Bone rounded square, two Bone links up and down, and three veins to the right. No text.
