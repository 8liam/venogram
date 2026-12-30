<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/lockup-dark.svg">
  <img src="docs/brand/lockup-light.svg" alt="Venogram" width="420">
</picture>

**X-ray glasses for your Mac.**

[Get started](#get-started) · [Use](#use) · [Limits](#what-it-can-and-cannot-see) · [Measurements](#measurements) · [How it works](#how-it-works)

</div>

<p align="center">
  <img src="docs/evidence/app-glass.png" alt="A round glass over a document window. Inside it the window is dark film, and a tree grows out of the icon of an app called Stage, with CPU 40% and 29 MB below. Pale branches reach four processes at the top and four open files on the left. Red branches reach the Fastly, GitHub, Google and Cloudflare networks on the right, each with an address." width="600">
</p>

<p align="center"><sub>Venogram over a test window. The glass shows real data about our own test app, Stage, whose files and helpers were made for the picture. Long process names, like the one cut in the middle here, are now shown whole when one or two lines are enough.</sub></p>

> [!WARNING]
> **Venogram is an early version, 0.1.1, tested by eye on one Mac with macOS 27.0.1.**
> On macOS 26.7.3, only automatic checks in a virtual machine have run.
> It relies on private parts of macOS, so a system update may break some of it. See [what is untested](#untested).

Hold right Option and the pointer becomes a glass that shows what is alive inside the app under it: its processes, its open files and the servers it is connected to. The window turns to black film, and a tree grows out of the app's icon: pale branches for what the app is, red ones for its connections. Let go and the glass is gone.

- **Processes, at the top.** The app's helpers, pulsing with CPU use. Total CPU and memory are below the app's name.
- **Open files, on the left.** Each new file flashes white as its branch grows in.
- **Live connections, on the right.** A red branch grows to each server. It gets thick and bright with traffic, with pulses for bytes sent and received.
- **No permissions.** It works without Screen Recording, Accessibility or Input Monitoring.
- **Local.** There is no account, server or telemetry, and addresses are never looked up online.

## Get started

You need an Apple silicon Mac with macOS 26 or later.

### Download

1. Get the zip from the [latest release](https://github.com/8liam/venogram/releases/latest), open it and move Venogram to Applications.
2. Open Venogram. macOS blocks the first launch, because the app is signed ad hoc and not notarized by Apple.
3. In System Settings, Privacy & Security, choose Open Anyway. You need to do this once.

On the first launch, the glass opens once by itself for 8 seconds. After that, Venogram waits in the menu bar.

### Build from source

You also need Apple's Command Line Tools, but not Xcode. From a clone of this repository, run:

```sh
scripts/build.sh
open build/Venogram.app
```

The first build downloads the pinned [Blood](https://github.com/anomalyco/blood) compiler into `.tools/` and checks its SHA-256.

If the clone is on an external disk, macOS asks about removable volumes when the app reads its resources. To avoid that, copy the app to your internal disk before you open it:

```sh
cp -R build/Venogram.app /Applications/
open /Applications/Venogram.app
```

## Use

| To | Do this |
|---|---|
| Look inside an app | Hold right Option for a moment with the pointer over its window |
| Close the glass | Let go |
| Pin it | Click while holding, then let go. It stays open and live while you type and click in the app |
| Read about a process, file or server | Pin the glass and rest the pointer on it |
| See more files or servers | Pin the glass and scroll |
| Close a pinned glass | Press the hold key or click `Close`. A click outside goes to the app below and leaves the glass open |
| Save a clip | Click `Save clip` on a pinned glass to keep up to the last 8 seconds. This also closes the glass. You can also save the last look from the menu bar |

From the menu bar you can also change the hold key to right Command, or to Control and Option, and turn the sound on or off.

To see what Claude Code connects to, pin the glass over its terminal and send it a prompt. Within about a second, the process `claude` and the vein to `Anthropic network` light up. The glass shows that they exchange data, never what is sent.

<p align="center">
  <img src="docs/evidence/app-card.png" alt="A pinned glass with a pale card for one server. The card reads: GitHub network, 185.199.108.153, port 443, TCP, 1 connection from Stage, in idle, out idle. It adds that GitHub publishes this address range, that the service cannot be seen, and that Venogram shows where the app connects, not what it sends. The branch to that server is lit and the rest of the tree is dimmed. Two buttons read Save clip and Close, and a line at the bottom reads Pinned, still live." width="600">
</p>

<p align="center"><sub>A pinned glass with the card of a server, over the same test app. The rest of the tree is dimmed.</sub></p>

## What it can and cannot see

- **It shows where an app connects, never what it sends.**
- **It misses short events.** It looks about twice a second. Files and connections that come and go between two looks are missed.
- **System processes share little.** The glass says so and prints no number for them.
- **Some servers have no name.** In a test of 112 popular services, 30 showed as a bare address. Names come from a table of published address ranges that ships with the app. "What Venogram can see" in the menu shows the date it was made.
- **A name is the network, not the service.** `Amazon AWS network` says who owns the address, not which service answers there.
- **It uses private or undocumented parts of macOS that may change.** These are the glass effect, the hidden pointer, the search for helpers and the output of `nettop`. If the glass effect is missing, Venogram draws a plain dark film. If `nettop` changes, the glass says that some connections cannot be seen.
- **Clips leave out the window.** They show the processes, files and connections on a dark background, never the window behind the glass.
- **System dialogs and the login window lie above the glass.**
- **The glass stutters while another program fills the GPU.**
- **It has been tested by eye on macOS 27.0.1 only.** For macOS 26, GitHub Actions runs the tests and the data check on 26.7.3 in a virtual machine, and opens the glass there once. Nobody has seen how the glass looks there.

### Untested

- A real second display, and unplugging one. The code for crossing displays was run with one display split in two.
- 120 Hz displays.
- A physical press of the hold key. A program posted every press in the tests.
- The sounds, judged by ear.
- Claude Code inside Terminal or another terminal app. It was tested in a real session on a pseudo-terminal, without a terminal app around it.
- How the glass looks and how smoothly it moves on macOS 26, and anything on versions other than 26.7.3 and 27.0.1.

## Measurements

Measured with version 0.1.0 on an Apple M6 with 32 GB, macOS 27.0.1 and one 1920x1080 display at 60 Hz.

| What | Result | Conditions |
|---|---|---|
| Display intervals missed while the glass moves | 0 of 550 | 9 seconds, collecting data at the same time |
| The same with a full tree | 0 of 549 | A real app with 96 processes, 114 files and 49 servers |
| The same over five real apps | 0 of 906 | The glass visits each app in turn |
| The same with all CPU cores busy | 0 of 550 | 12 busy processes on 12 cores, 0 percent idle |
| The same while another app goes full screen | 2 of 521 | One run |
| The same with the GPU at 100 percent | 62 of 396 | One run, with another program filling the GPU |
| Main thread time for a frame | 0.66 ms median, 1.6 ms at the 99th percentile | Same run as the first row. A frame at 60 Hz lasts 16.7 ms |
| CPU at rest | 0.01 percent of one core | Over 7 seconds, after start-up |
| Main thread wakeups at rest | 0 | Over 15 seconds |
| Desktop after the glass closes | Identical | Every pixel compared before and after |

A gap longer than 1.5 display intervals counts as missed. The count leaves out the first interval after the glass opens, which can take 27 ms. The run with the GPU at 100 percent was made before the glass was redesigned.

Child processes, open files, sockets, memory and CPU time matched `lsof` and `ps` for a test process. A clip is H.264 video at 1080x1080 and 60 frames a second, up to 8 seconds long. The app is about 3 MB.

## How it works

1. **The key.** macOS tells the app when a modifier key changes. If another key is pressed as you start to hold, the glass stays shut. The app can tell that a key was pressed, but not which one.
2. **The window.** macOS reports which window is under the glass and which process owns it.
3. **The glass.** Private macOS layers blur and darken the live window for the film, and bend it at the rim. macOS draws it, so the app never reads the pixels on your screen.
4. **The data.** The system library `libproc` gives processes, files and sockets. Apple's `nettop` adds byte counts and the connections that `libproc` cannot see.
5. **The tree.** Metal draws the processes, files and connections on top of the film.

The main thread draws and handles input, and other threads collect the data. When the glass is shut they all sleep, and `nettop` stops a few seconds after a look. If the glass hangs, a guard ends the app after 3 seconds, which brings back the pointer and the desktop.

[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) describes the threads, the private parts and what happens without them.

## Development

Venogram is written in Blood, at the version pinned in [`blood.lock`](blood.lock).

| Command | Does |
|---|---|
| `scripts/build.sh` | Builds and signs `build/Venogram.app` for local use |
| `scripts/test.sh` | Runs the type checks and unit tests, with no display needed |
| `scripts/check-data.sh` | Compares the app's data with `lsof` and `ps`, after a build |
| `scripts/check-screen.sh` | Lists the on-screen checks. Add names to run them |
| `scripts/check-tour.sh` | Looks into five or more real apps. The script's header shows how to run it |

The on-screen checks take over the display. They wait until nobody has touched the Mac for 30 seconds. The app also has [arguments for testing](docs/ARCHITECTURE.md#test-hooks).

| Path | Contents |
|---|---|
| [`app/`](app/) | The app: windows, drawing, input, menu and clips |
| [`anatomy/`](anatomy/) | Layout and motion inside the glass |
| [`vitals/`](vitals/) | Processes, files, connections and network names |
| [`model/`](model/) | Types shared by the other packages |
| [`lab/`](lab/) | Test windows and tools that do not ship in the app |
| [`docs/`](docs/) | [Design](docs/DESIGN.md), [research](docs/RESEARCH.md), [decisions](docs/DECISIONS.md) and [measured facts](docs/FACTS.md) |
| [`spikes/`](spikes/README.md) | Prototypes from before the app |

## Licence

Venogram is [MIT licensed](LICENSE).
