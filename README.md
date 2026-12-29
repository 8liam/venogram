<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/lockup-dark.svg">
  <img src="docs/brand/lockup-light.svg" alt="Venogram" width="420">
</picture>

**X-ray glasses for your Mac.**

[Get started](#get-started) · [Use](#use) · [Limits](#what-it-can-and-cannot-see) · [Measurements](#measurements) · [How it works](#how-it-works)

</div>

<p align="center">
  <img src="docs/evidence/app-glass.png" alt="A round glass over a document window. In the middle is the icon of an app called Stage, with CPU 43% and 29 MB. Blue lines link it to four processes and four open files. Red lines run to the Cloudflare, Google, GitHub and Fastly networks, each with an address." width="600">
</p>

<p align="center"><sub>Venogram over a test window. The glass shows real data about our own test app, Stage, whose files and helpers were made for the picture.</sub></p>

> [!WARNING]
> **Venogram is an early version, 0.1.0, tested on one Mac with macOS 27.0.1.**
> It relies on private parts of macOS, so a system update may break some of it. See [what is untested](#untested).

Hold right Option and the pointer becomes a glass that shows what is alive inside the app under it: its processes, its open files and the servers it is connected to. Let go and the glass is gone.

- **Processes.** The app and its helpers, pulsing with CPU use, with total CPU and memory.
- **Open files.** Each new file flashes white as it appears.
- **Live connections.** A red vein runs to each server, with pulses for bytes sent and received.
- **No permissions.** It works without Screen Recording, Accessibility or Input Monitoring.
- **Local.** There is no account, server or telemetry, and addresses are never looked up online.

## Get started

You need an Apple silicon Mac with macOS 26 or later and Apple's Command Line Tools. The build does not need Xcode. From a clone of this repository, run:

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

On the first launch, the glass opens once by itself for 8 seconds. After that, Venogram waits in the menu bar.

## Use

| To | Do this |
|---|---|
| Look inside an app | Hold right Option for a moment with the pointer over its window |
| Close the glass | Let go |
| Freeze it | Click while holding |
| Read about a process, file or server | Freeze the glass and rest the pointer on its node |
| See more files or servers | Freeze the glass and scroll |
| Close a frozen glass | Press the hold key, click the cross or click outside |
| Save a clip | Use the arrow button on a frozen glass, or the menu bar to save the last look |

From the menu bar you can also change the hold key to right Command, or to Control and Option, and turn the sound on or off.

<p align="center">
  <img src="docs/evidence/app-card.png" alt="A frozen glass with a card for one server. The card reads: Cloudflare network, 104.16.124.96, port 443, QUIC, 1 connection from Stage, in 3 KB/s, out 456 B/s. It adds that Venogram cannot see which service it is, and shows where the app connects, not what it sends." width="600">
</p>

<p align="center"><sub>A frozen glass with the card of a server, over the same test app.</sub></p>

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
- **It has been tested on macOS 27.0.1 only.**

### Untested

- A real second display, and unplugging one. The code for crossing displays was run with one display split in two.
- 120 Hz displays.
- A physical press of the hold key. A program posted every press in the tests.
- The sounds, judged by ear.
- macOS 26, and every other version except 27.0.1.

## Measurements

Measured with version 0.1.0 on an Apple M6 with 32 GB, macOS 27.0.1 and one 1920x1080 display at 60 Hz.

| What | Result | Conditions |
|---|---|---|
| Display intervals missed while the glass moves | 0 of 550 | 9 seconds, collecting data at the same time |
| The same over five real apps | 0 of 908 | The glass visits each app in turn |
| The same with all CPU cores busy | 0 of 550 | Another program at 1,160 percent CPU |
| The same while another app goes full screen | 0 of 526 and 1 of 525 | Two runs |
| The same with the GPU at 100 percent | 62 of 396 | One run, with another program filling the GPU |
| Main thread time for a frame | 0.34 ms median, 1.6 ms at the 99th percentile | Same run as the first row. A frame at 60 Hz lasts 16.7 ms |
| CPU at rest | 0.01 percent of one core | Over 7 seconds, after start-up |
| Main thread wakeups at rest | 0 | Over 15 seconds |
| Desktop after the glass closes | Identical | Every pixel compared before and after |

A gap longer than 1.5 display intervals counts as missed. The count leaves out the first interval after the glass opens, which can take 27 ms.

Child processes, open files, sockets, memory and CPU time matched `lsof` and `ps` for a test process. A clip is H.264 video at 1080x1080 and 60 frames a second, up to 8 seconds long. The app is about 3 MB.

## How it works

1. **The key.** macOS tells the app when a modifier key changes. If another key is pressed as you start to hold, the glass stays shut. The app can tell that a key was pressed, but not which one.
2. **The window.** macOS reports which window is under the glass and which process owns it.
3. **The glass.** A private macOS layer bends and tints the live window. macOS draws it, so the app never reads the pixels on your screen.
4. **The data.** The system library `libproc` gives processes, files and sockets. Apple's `nettop` adds byte counts and the connections that `libproc` cannot see.
5. **The veins.** Metal draws the processes, files and connections on top of the glass.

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
