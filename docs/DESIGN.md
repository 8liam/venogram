# Design

One direction: an angiogram. A round, polished glass turns the window under it into black film lit from behind. The app's icon is the heart. Out of it grows one tree: bone-white vessels for what the app is, blood-red vessels for what leaves the Mac.

Pictures of the running app: [over a document](evidence/app-glass.png), [over a dark terminal](evidence/app-dark.png), [pinned with a card](evidence/app-card.png), [opening and closing](evidence/app-open-and-close.png), [a new file](evidence/app-new-file.png), [a clip frame](evidence/app-clip-frame.png). The three directions that were compared, drawn from the same invented data: [angiogram](evidence/direction-angiogram.png), [porcelain](evidence/direction-porcelain.png), [fundus](evidence/direction-fundus.png). Why this one won is in [DECISIONS.md](DECISIONS.md), entry 40.

Lengths are points. Colours are sRGB. Coordinates start at the middle of the glass, x to the right and y up. Times are in seconds from the moment the glass opens.

## Colours

| Name | Value | Use |
|---|---|---|
| Bone | `#F2EBDB` | Processes, files and their vessels |
| Blood | `#FF5433` | Servers, and in a deeper red their vessels |
| Snow | `#FAF5EB` | Names |
| Ash | `#B3B0AD` | Numbers of the app, folders, messages, the foot line |
| Rose | `#FFA88F` | Addresses and rates |
| Paper | `#F1EDE6` | Cards and buttons |
| Ink | `#1A1A1F` | Text on paper |
| Slate | `#595759` | Small print on paper |
| Clip background | `#1B1A18` | Behind the glass in a clip |

Colour is never the only sign. Files are pages on the left, processes are balls on top, servers are ringed ports on the right with an address below the name.

The Metal layer's colour space is sRGB, so wide displays do not oversaturate the red.

## Glass

- Diameter 580, radius 290. The outer 15 are the rim, and the film inside it has a radius of 275. The drawing area adds 30 on each side for the shadow.
- Two live views of the window lie below the drawing. The film's is blurred by 5 and turned into a dim grey, so that a white page becomes a fifth of white: headings and bars show as soft bands that move past, and never compete with a label. The rim's is almost sharp and keeps its colours, and a ring-shaped mesh squeezes the window together in it, as a polished edge does. That edge is what tells the eye that this is glass.
- Film light: a lamp behind the middle, night toward the edge, and a faint sheen at the upper left. Grain of 1.1 percent, changing 14 times a second.
- Rim light: a broad highlight at the upper left, a weaker one at the lower right, a dark line where the film starts, and a solid grey lip 2 wide at the outer edge.
- Shadow: black, alpha 0.42, 10 lower than the glass, gone within 26.
- Without the private classes the film is opaque and the rim is dark glass. A clip uses the same.

The exact form is `fs_lens` in `app/shader.blood`, and `app/backdrop.blood` has the two live views.

## Vessels

Every vessel is a tapering tube along a cubic curve. Where vessels touch they melt into one body, so branches grow out of a trunk that gets thicker with each of them. A tube is lit from the upper left, has a highlight along its ridge, and is darker in the fold between two of them.

| Vessel | Radius at the heart | At the tip |
|---|---|---|
| To a process | 9 | 2.6 |
| To a file | 8 | 1.4 |
| To a server, first connection | 8.5 | 1.8 |
| Each further connection | 4 | 1.7 |
| Twig | 1.9 | 0.5 |

All vessels start inside the heart. They sway sideways by up to 3 in a slow wave, less when they are shorter than 110.

A server has one strand for each connection, up to five. Strands leave the trunk together, spread, and meet at the port. Connections from one process to the same address and port share a server.

A twig stands for one item that is known and has no place: a file on the branches to the left, a process on the stems, a server on the branches to the right. Twigs are real counts, up to 50 files, 15 processes and 20 servers, and the foot line has the true numbers. They carry no label and no motion of their own.

## Type

SF Pro with fixed-width digits, from `monospacedDigitSystemFontOfSize:weight:`.

| Style | Size | Weight | Use |
|---|---|---|---|
| Title | 22 | 0.40 | App name |
| Head | 15 | 0.40 | First line of a card |
| Strong | 14 | 0.30 | Names of processes, files and servers |
| Body | 13 | 0.23 | CPU and memory, messages, buttons |
| Small | 11.5 | 0.23 | Folders, addresses, rates, cards, the foot line |

Behind each label on the film is a soft dark patch, alpha 0.50, with no visible edge. Text on paper has none. Labels sit on whole pixels. Names of files and servers longer than 20 characters lose their middle, `Library Cach...ervice`, and one that would still reach the rim or a neighbour is cut further. Use three full stops. A process name is whole on one line if it fits. If not, it gets two lines in Small, broken between words: `SetStore` over `UpdateService`. Only a name that fits neither way loses its middle.

## Layout

One tree that grows upward: files to the left, processes on top, servers to the right, the app's name below. Labels sit beyond the tips, so no vessel crosses one. Places are fixed and filled in order of rank. An item keeps its place until it leaves.

- Heart: the app icon in its own colours, 84 wide, at (0, -136). Its name is centred below it and CPU and memory below that: `CPU 22%  312 MB`. Both numbers are totals for the whole tree. CPU is a share of one core and can pass 100.
- With fewer than six items the heart is larger and higher, and moves down smoothly as more arrive: 116 wide at (0, -74) with almost nothing else, 128 wide at (0, 26) when it is alone.
- Processes, by worth, see below: (0, 200), (-84, 172), (84, 172), (-150, 138), (150, 138). The name is centred above the ball, on one line or two. The ball's radius is `7 + 9 * clamp(log2(1 + memory / 64 MB) / 5, 0, 1)`.
- Files, newest first: (-104, 8), (-90, 52), (-99, -36), (-82, 96), (-91, -80). Name and folder are right aligned and end 18 to the left.
- Servers, by rate and then by number of connections: the same places on the right. Name and detail are left aligned.
- What has no place is counted in Small, Ash text at (0, -251): `+4 processes  +31 files  +2 servers`. Leave out any part that is zero.

Which items get in:

- Processes that use the network come first, then busy ones, then those with an open connection, then the rest by memory. So `claude` in a terminal comes before its `login` and `zsh`. As a number: CPU as a share of one core, averaged over two seconds, plus `10 + log10(rate)` from 200 bytes a second on, or 0.05 for a connection that is idle. The rate falls slowly, to a third in 6 seconds, so that a chat stays in the picture between two answers.
- A process enters the picture when its worth beats the lowest shown one by half for one second. This stops flicker. One that begins to use the network waits 0.2 when the lowest does not use it, and so does a server that wakes up.
- Files under `/System`, `/usr`, `/Library/Apple`, `/private/var/db` and `/dev` are only counted.
- Listening sockets are not drawn. Loopback connections rank after all others.

## Depth and drift

The tree follows the glass on a critically damped spring with a rate of 4.6 per second, and never trails by more than 38. The heart takes 0.35 of the offset, files 0.90, processes 1.0 and servers 1.10. So the root holds and the tips swing, like a plant in water.

## Life

- Beat: each process has a double beat, strong then soft, at `0.55 + 2.1 * cpu` beats a second, where cpu is a share of one core, at most 1. Its strength is `min(1, 2.2 * cpu)`. On a beat the ball grows by up to 16 percent, or 6 for the heart, brightens, and sends out one short ring. Under 5 percent CPU there is no ring.
- Pulses: three for each strand. Bytes sent travel outward at 0.42 of the vessel a second, bytes received travel inward at 0.36. The vessel swells and brightens where a pulse passes. Brightness is `clamp(log10(1 + rate / 100) / 4, 0, 1)` with the rate in bytes a second. No traffic, no pulse.
- Waking: a vein at rest is thin and dim, and one with traffic is thick and bright. Between brightness 0.60 and 1.30 and thickness 0.80 and 1.75 it follows `clamp(log10(1 + rate / 150) / 2, 0, 1)`, up at once and down over about 2 seconds. Its port grows by up to 55 percent, and the stem and ball of the process that owns the connection brighten with it. With reduced motion only the brightness changes.
- New file: a white branch grows out of the trunk, its page flashes, sends one ring over 0.7 and settles in about 2 seconds.
- New server: a red branch grows out in 0.46 with a bright tip, then its port flashes and the label fades in.
- Gone: the vessel runs back to the heart in 0.25 while the label fades in 0.12. The place is free after that.

Between samples, motion continues from the last known rate. Nothing new is invented.

## Opening

The hold must last 0.12 before anything shows. Sampling starts at the press, so data is ready.

| Part | Starts | Lasts |
|---|---|---|
| Glass grows from nothing at the pointer | 0 | Spring of 17 per second, damping 0.74, about 0.35 with one small overshoot |
| Heart | 0.04 | 0.26, passes full size and settles |
| App name and numbers | 0.18 | 0.16 |
| Stems to processes, one after another | 0.10, then every 0.03 | 0.36, ball 0.26 later, name 0.30 later |
| Branches to files | 0.16, then every 0.03 | 0.34, page 0.26 later, name 0.28 later |
| Branches to servers | 0.20, then every 0.05 | 0.46, port 0.36 later, name 0.38 later |
| Twigs, one after another | 0.30 | 70 a second |

An item whose data comes later plays the same motion when it arrives.

## Closing

On release the vessels run back into the heart and the labels fade within 0.11. The glass shrinks by `1 - s^3` over 0.17 and is gone. Do not fade the glass, because the plain window shows through and looks muddy. Then the panel is ordered out, the pointer returns, and the desktop is exactly as it was.

## Moving to another window

When the window under the pointer has been a different one for 0.08, the old anatomy leaves as in closing, in 0.12, and the new one opens as above without the glass growing again.

## Pinning

A click while holding pins the glass where it is. The key can be let go, and the glass stays live while the person works in the app below it.

- The tree takes its full shape, so that the heart leaves room for a card. Everything else goes on as before: sampling, pulses, arrivals and sounds.
- A steady white ring, 2 wide, appears where the film meets the rim.
- The foot line says `Pinned, still live` for 2.5, then shows the counts again.
- The pointer returns. Two paper buttons, 104 by 34, sit left and right of the heart at (-136, -150) and (136, -150): `Save clip` with a down arrow and `Close` with a cross. The one under the pointer turns white.
- Resting on an item or its label for 0.10 lights it, its vessel and its owner to full and dims the rest to 0.20. A paper card 226 wide opens in a pocket beside the trunk, always on the side away from the item, so it hides neither the item nor the heart. Corner radius 11, padding 14. It fades in over 0.12. While the pointer rests on an item, every item keeps its place and only numbers change.
- Scrolling over the glass swaps the files or servers for the next five, on the side the pointer is on. When the pointer leaves the glass, the first five come back, because news arrives there.
- Close with the button or a press of the hold key. A click outside belongs to the app below and does not close it.
- If the app quits, the glass says so and stays.

What the card says:

| Item | Lines |
|---|---|
| Process | Name. Pid. CPU and memory. `Started by this app` or `Working for this app, according to macOS`. Path |
| File | Name. Full path, on two lines with its middle cut if it is longer. `Open in Renderer` |
| Server | Label. Address. Port and protocol. `3 connections from Networking`. Rates in and out. In small print, for a range label: `Amazon publishes this address range. Which service it is cannot be seen.` Always last, on its own: `Shows where it connects, not what it sends.` |

## Words in the glass

| Situation | Text | Where |
|---|---|---|
| No window under the pointer | `Move over a window` | Middle |
| Owned by the system | `Owned by the system.` and below it `macOS does not share its CPU, memory or files.` | Under the app's name |
| The app quit | `This app has quit`, then the tree leaves after 1.0 | In place of the CPU line |
| No connections, once `nettop` has answered | `No connections seen` | Right side, or below the text of a system app |
| No files | `No open files seen` | Left side. Never for a system app, whose files are unknown |
| `nettop` missing or changed | `Some connections cannot be seen on this version of macOS` | Right side, first free place |
| Helpers credited elsewhere | `Some helpers belong to another app` | Foot line for the first 2.0, then the counts |
| Server with no traffic | `idle` in place of the rate | Second line of the server |

Messages are Body, Ash, and start 104 from the middle. Never write "spying", "phoning home", "suspicious" or a grade.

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

When macOS asks for reduced motion, the glass fades its contents in over 0.12 at full size, vessels appear whole, the sway and the twigs' growth stop, nothing sends rings, and beats change brightness but not size.

## Clip

1080x1080, 60 frames a second, H.264, up to the last 8 seconds of the last look, starting with the glass opening if that is within reach. The glass fills the frame less 30 points of margin, on the clip background. `Venogram` in Small, Ash text at the lower right. The save panel says: `The clip shows names of processes, files and addresses. It does not show your windows.` The suggested name is `Venogram clip`, and the folder is the last one used.

## App icon

The glass itself, drawn by the app's own renderer: a rounded square of warm paper, the glass at 0.80 of its width, and a small tree that comes out of the lower rim, with three bone branches and two of blood. No text.
