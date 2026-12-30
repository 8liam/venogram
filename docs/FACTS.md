# Facts for the README

Everything here was measured or seen on the finished app, version 0.1.0. The machine: Apple M6, 32 GB, macOS 27.0.1, one 1920x1080 display at 60 Hz, scale 1. The numbers of the last full run, line by line, are in [PROGRESS.md](PROGRESS.md).

## In one sentence

Hold right Option and the pointer becomes a glass that shows what is alive inside the app under it: its processes, its open files and the servers it is connected to.

## Build and run

```sh
scripts/build.sh
open build/Venogram.app
```

Needs an Apple silicon Mac with macOS 26 or later and Apple's Command Line Tools. `build.sh` downloads the pinned Blood compiler into `.tools/` once and checks its SHA-256. Xcode is not used by the app's build. Tests: `scripts/test.sh`, no display needed.

If the clone is on an external disk, macOS asks about removable volumes when the app reads its resources. Copy the app elsewhere first: `cp -R build/Venogram.app /Applications/`.

## Use

- Hold right Option for a moment. The glass opens under the pointer. Let go and it is gone.
- Click while holding: the glass freezes and stays. Rest on a node to read its card, scroll to see more files or servers, save a clip, or close it with the cross, the key or a click outside.
- Menu bar: hold key (right Option, right Command, or Control and Option), sound, save the last look as a clip, what Venogram can see, quit.
- On the first launch the glass opens once by itself for 8 seconds.

## Measured

| What | Number | How |
|---|---|---|
| Display intervals missed while the glass moves | 0 of 550 | `scripts/check-screen.sh orbit`: gaps between display link timestamps, over 1.5 periods counts as missed, 9 s, sampler and `nettop` running. The first interval after opening is left out, it can take 27 ms |
| The same with a full tree | 0 of 549 | A real app with 96 processes, 114 files and 49 servers under the moving glass. 1.7 ms at the 99th percentile, the GPU 19 percent busy in one reading |
| The same over five real apps, with the first look | 0 of 908 | `scripts/check-tour.sh`. Not repeated since the redesign |
| The same with all CPU cores busy, with the first look | 0 of 550 | Another program at 1,160 percent CPU. Not repeated since the redesign |
| The same while another app goes full screen | 2 of 521 | `check-screen.sh full` |
| Main thread time for a frame | 0.66 ms median, 1.6 ms at the 99th percentile | Same run. The budget at 60 Hz is 16.7 ms |
| Idle CPU | 0.01 percent of one core | `scripts/cpu-share.py` reads the process's CPU time from outside, 7 s, after start-up |
| Wakeups of the main thread at rest | 0 in 15 s | Counted by the app |
| Desktop after closing | identical | Captures before and after, every pixel compared |
| Clip | H.264, 1080x1080, 60 frames a second, up to 8 s | `ffprobe` |
| Size of the app | about 3 MB | `build/Venogram.app` |
| Child pids, open files, sockets, memory, CPU time | match `lsof` and `ps` | `scripts/check-data.sh`, on a synthetic process |
| Permissions held | none | The bundle, started with `open`, logs Screen Recording, Accessibility and Input Monitoring as false while the glass works |

When another program keeps the GPU at 100 percent, every window on the Mac is drawn late and the glass is too: 62 of 396 intervals were missed in one such run.

## Limits, to be listed in the README

- It looks about twice a second. Files and connections that come and go between two looks are missed.
- It shows where an app connects, never what it sends.
- macOS shares little about system processes. The glass says so and prints no number for them.
- About a quarter of servers show as a bare address: 30 of 112 popular services in our test. Names come from a table of published address ranges, made on the date shown by "What Venogram can see" in the menu. Nothing is looked up online.
- A name such as `Amazon AWS network` says who owns the address, not which service answers there.
- The glass effect, the hidden pointer, the search for helpers and `nettop`'s output are private or undocumented parts of macOS that may change. If the glass effect is missing, a plain dark film is drawn. If `nettop` changes, the glass says that some connections cannot be seen.
- Clips show the anatomy on a dark background and never the window behind the glass.
- System dialogs and the login window lie above the glass.
- While another program fills the GPU the glass stutters.
- Tested on macOS 27.0.1 only.

## Untested

- A second display, and unplugging one. The code for crossing displays was run with one display split into two panels.
- 120 Hz displays. On this display a frame uses less than a tenth of the time that 120 Hz allows, at the median.
- A real finger on the key. All presses were posted by a program.
- The sounds, judged by ear.
- macOS 26, and any version but 27.0.1.

## Pictures that may be used

The real app over test windows. The glass shows real data about the test app, `Stage`, which `scripts/stage.sh` builds. Its files, helpers and windows are made for the purpose.

| File | Shows |
|---|---|
| [evidence/app-glass.png](evidence/app-glass.png) | The glass over a document: a tree out of the app's icon with four processes on top, four files on the left and four servers on the right. The best single picture |
| [evidence/app-new-file.png](evidence/app-new-file.png) | The moment a file is opened: its branch and page flash white |
| [evidence/app-new-vein.png](evidence/app-new-vein.png) | A moment later: a red branch grows toward a new server |
| [evidence/app-card.png](evidence/app-card.png) | Frozen, with the card of a server and the two buttons |
| [evidence/app-dark.png](evidence/app-dark.png) | Over a dark terminal window, an app with one helper, no files and no connections |
| [evidence/app-open-and-close.png](evidence/app-open-and-close.png) | Opening, a new file and a new vein, and closing, frame by frame |
| [evidence/app-clip-frame.png](evidence/app-clip-frame.png) | A frame of a saved clip |

The pictures `direction-*.png` are the three directions that were compared for the redesign, drawn from invented data. The older pictures in `evidence/` come from the prototypes and hold invented data too. Do not present any of them as the app.

The README was written for the first look and has not been changed with the redesign. Its pictures are replaced under the same names, but the texts beside them still describe blue lines and `CPU 43%`, and the card in `app-card.png` is now `Google network`, 8.8.4.4. The size in points, where it is named, is 580 instead of 500.

To make more: [DEMO.md](DEMO.md) explains the stage.

## Test hooks

`--log FILE`, `--seconds N`, `--orbit`, `--at X Y`, `--tour`, `--pid PID`, `--fallback`, `--split`, `--unplug`, `--reduced`, `--quiet`, `--clip FILE`, `--icon FILE`, `--dump FILE`, `--pick TAGS`, `--folder DIR` and `--stall` are arguments of the app. [ARCHITECTURE.md](ARCHITECTURE.md#test-hooks) says what each does. None of them shows invented data, and the log holds counts, timings and pids only.

- `scripts/test.sh`: all unit tests and type checks.
- `scripts/check-data.sh`: compares with `lsof` and `ps`.
- `scripts/check-screen.sh CHECK...`: on-screen checks. Without a name it lists them. They wait until nobody has touched the Mac for 30 seconds.
- `scripts/check-tour.sh`: looks into five or more real apps.
