# Handover: build Venogram

You are the implementer. This file is your whole brief. Work through the tasks until the definition of done is met. Do not ask anyone anything: every decision you need is here or in the files named here.

## The product

Venogram is X-ray glasses for your Mac. A venogram is an X-ray of your veins. This one shows the veins of your apps.

Hold a key and the pointer becomes a glass lens. Move it over any app window and, inside the glass, the window dissolves into what is happening within it:

- its process tree, pulsing with CPU use
- the files it has open, lighting up as they appear
- its live network connections, drawn as glowing veins running to each server

Release the key and the desktop is exactly as it was.

It is a native macOS app for Apple silicon, written in [Blood](https://github.com/anomalyco/blood).

The test for every decision: would a stranger watching a silent 15-second clip understand it at once and want it?

## Read first

1. This file.
2. [DESIGN.md](DESIGN.md): every size, colour, curve, time and word. It is the specification.
3. [ARCHITECTURE.md](ARCHITECTURE.md): packages, types, threads, states, test hooks. It is the plan of the code.
4. [DECISIONS.md](DECISIONS.md): what was chosen and why. Do not reopen these. Add yours at the end.
5. [RESEARCH.md](RESEARCH.md), [notes/DATA.md](notes/DATA.md) and [notes/NAMES.md](notes/NAMES.md): the evidence. Read a section when you reach its task.
6. [PROGRESS.md](PROGRESS.md) and the git log, to see what is already finished.
7. `spikes/lens`: a working glass in Blood. Look at [the picture](evidence/lens-light.png). That is the standard the product must meet with real data.

The Blood language guides come with the compiler: `$BLOOD guide`, `$BLOOD guide ownership`, `$BLOOD guide ffi`, `$BLOOD guide packages`, `$BLOOD guide concurrency`, `$BLOOD guide traps`. Read those five before writing code. `$BLOOD show NAME` and `$BLOOD map --sig NAME` look up anything in the standard library.

## Set up, build, test, run

Needs an Apple silicon Mac with macOS 26 or later and Xcode or its Command Line Tools (Clang 16 or later).

```sh
gh repo clone venogram && cd venogram      # your own private repo, so gh needs no owner
export BLOOD=$(scripts/setup.sh)
```

`scripts/setup.sh` exists and works. It downloads the pinned compiler named in `blood.lock` into `.tools/`, checks its SHA-256 and prints its path. It refuses an archive that does not match.

You write the rest in task 1. These are their contracts:

| Command | Does |
|---|---|
| `scripts/build.sh` | The one documented build command. Runs `setup.sh`, makes the sounds and icon, builds `build/Venogram.app`, signs it ad hoc |
| `scripts/test.sh` | Checks and tests everything that needs no screen |
| `scripts/check-data.sh` | Compares `--dump` with `lsof` and `ps` for a synthetic process |
| `scripts/check-screen.sh` | Runs the on-screen checks. Refuses unless the Mac has been idle for 30 s |
| `open build/Venogram.app` | Runs it |

The Blood commands inside them, all confirmed with 0.0.26:

```sh
$BLOOD pkg lock                              # after changing a package.blood
$BLOOD check app/main.blood                  # not `blood check` alone, see dead ends
$BLOOD test                                  # every member's tests, or `blood test anatomy`
$BLOOD --frozen build venogram.main -o build/Venogram.app/Contents/MacOS/Venogram
$BLOOD lint app/main.blood
```

To see the spike: `spikes/stage/build.sh && open -n /tmp/venogram-stage/Stage.app --args 20`, then `spikes/lens/run.sh orbit 9 private`.

## Proven facts

Each was run on macOS 27.0.1 from a signed bundle started with `open`, with Screen Recording, Accessibility and Input Monitoring all refused, unless it says otherwise. Numbers and methods are in RESEARCH.md.

1. Blood alone can do all of it: AppKit, Core Animation, Metal, Core Text, AVFoundation, run-time classes and blocks.
2. `CABackdropLayer` with `CAFilter` and `CAMeshTransform` shows and bends live window content. No pixel is read.
3. A global monitor on `flagsChanged` fires for right Option without a grant. Tested with posted events.
4. `windowNumberAtPoint` with `CGWindowListCopyWindowInfo` gives the right window, owner pid and bounds, in 0.4 to 0.65 ms.
5. The full look held 530 of 530 frames at 60 Hz with the sampler and `nettop` running in the same process. 0.35 ms of CPU a frame, 0.12 ms of GPU, 7.7% of one core in total.
6. The glass trails the pointer by 19 ms.
7. Shut, the app wakes 0 times in 12 s.
8. The panel shows over another app's full-screen Space.
9. After release, the display is pixel for pixel what it was.
10. A click during the hold reaches the glass and not the window below.
11. The pointer can be hidden from a background app and comes back even after `kill -9`.
12. A 5 second clip at 1080x1080 exports in about 1 s without a permission.
13. `AudioServicesPlaySystemSound` returns in 0.1 ms.
14. libproc gives everything needed for the person's own processes. `nettop` adds connections that libproc and `lsof` cannot see.
15. Private C functions can be found with `dlsym` and called through `@indirect`.

## Dead ends

Do not spend time on these.

- Apple's public glass at this size. It is a grey blur.
- `displacementMap`, `curves` and `zoom` on the backdrop. They hide the layer, tint it orange, or misplace it.
- A round mesh with one centre point. WindowServer draws spikes across the whole display. Keep the square grid squeezed onto the disc.
- Fading the glass out by opacity. Shrink it.
- `kCFRunLoopCommonModes` from a string. It never fires. Use `kCFRunLoopDefaultMode`.
- Waiting on the display link while its window is hidden. It does not fire. Use a dated wait.
- `presentedTime` for pacing. It is always 0 in this setup. Use the display link's timestamps.
- `NSSound`. `play` blocks for up to 126 ms.
- `CGEventSourceKeyState` for right Option. It does not report it. Use the flags.
- `pkg/ui` for the overlay. It cannot draw this scene or report a key release.
- `blood check` on the whole workspace once `app` uses `objc`. It refuses 8 functions inside Blood's own package. Check the entry file.
- `nettop` on a pipe. Output arrives in 16 KB blocks. Use a pseudo-terminal.
- Reverse DNS, WHOIS, or any lookup.
- The NetworkStatistics framework, Endpoint Security, packet capture.
- `AVAssetWriter` onto a file that exists. It fails at once. Write to a new temporary name, then move it into place.
- Attaching `lldb`. It opens a password dialog on the person's screen.

## Working beside others

You run the build. You may start up to two helper agents (Claude Opus 5.6, medium effort) for tasks 3 and 4 while you do task 2, each in its own worktree and with a complete brief. Do task 2 yourself. Helpers do not start agents of their own. You review and merge what they make.

- Build one at a time across all agents. Wrap every `blood build` and `blood test` in `scripts/with-build-lock.sh`, which you write in task 1 on top of `/usr/bin/lockf`.
- Only you use the screen, the pointer and the keyboard. On-screen checks run one after another.
- Checks that need neither the screen nor a build may run at the same time.
- The README agent also pushes to `main`. Run `git pull --rebase` before each push.

## Tasks

Do them in order of dependency. For each: write or update the check, build, run it for real, look at the picture, fix, commit, push, and update `docs/PROGRESS.md`.

Task 1 comes first and alone. Tasks 2, 3 and 4 touch different folders and can run at the same time. Tasks 5 to 9 all change `app/main.blood`, so do those one after another. Task 10 can run beside 6 to 9, and task 11 beside 7 to 9. Only one person at a time may build or use the screen.

Two rules keep parallel tasks from editing the same files. Task 1 declares every dependency, so `package.lock` does not change afterwards. A task that adds something to the app's Resources adds its own script in `scripts/resources/` and leaves `scripts/build.sh` alone.

### 1. Skeleton

Files: `workspace.blood`, every `package.blood`, `model/`, stubs in the other packages, `scripts/build.sh`, `scripts/test.sh`.

Create the five packages and the types in ARCHITECTURE.md. `anatomy` also gets the `Inst` and `Frame` types now: `Inst` is the 16 floats of `spikes/lens/scene.blood`, and `Frame` is its four arrays.

`scripts/build.sh` compiles, then runs each `scripts/resources/*.sh OUTDIR BINARY` in name order, then signs.

Put every selector the spikes use into `app/package.blood` now, so later tasks rarely touch it. The bundle has identifier `dev.venogram.app`, `LSUIElement` true, `LSMinimumSystemVersion` 26.0, version 0.1.0.

Check: in a fresh clone in `/tmp`, `scripts/build.sh` makes a bundle that opens, writes a log with `--log` and `--seconds 2`, and exits 0. `scripts/test.sh` passes. The log shows all three grants as false.

### 2. The glass

Files: `app/`, `lab/`. Needs 1.

Port the glass from `spikes/lens` into the structure in ARCHITECTURE.md: overlay, backdrop with fallback, renderer, atlas, hold key, window lookup, state machine, hidden pointer. The glass is empty of data in the app. `lab` depends on `app` and draws a fixed `Frame` through the app's renderer, marked `Synthetic data`, so the pipelines can be judged before the anatomy exists. This arrangement was built and run in a trial workspace.

`lab` has one `main` with subcommands, because a package can have only one: `lab look` is the fixed frame, `lab sounds DIR` comes in task 6. Copy the stage to `lab/stage/`. It is a test tool and may stay in Objective-C.

This is the part that matters most. Do not go on until it feels right: no late frame, no flash on opening, clean at the display's edges, over a menu bar, over a full-screen app.

Check, all through `scripts/check-screen.sh`:

- `--orbit --seconds 9`: no missed interval after the first, 99th percentile frame under 4 ms, window lookup under 1 ms.
- A hold of 1.4 s opens the glass. A 60 ms tap and a hold with F19 do not. Port `spikes/lens/press.c`.
- Captures of the stage before and after differ by 0.
- Over the stage in `solid` mode, the log names the stage's pid and layer.
- `--fallback` and `--split` runs give clean pictures. In `--split` the glass crosses the middle with no seam.
- `--seconds 12` without opening: 0 wakeups, CPU under 0.1% of one core.
- `kill -9` while open: the pointer is visible again.
- Pictures over a light and a dark window match the evidence pictures in everything but data.

### 3. The data engine

Files: `vitals/`, `scripts/check-data.sh`, `scripts/ranges.py`, `scripts/synthetic-app.py`, `scripts/resources/ranges.sh`. Needs 1.

Port `spikes/data`. Add what it lacks: unique ids, CPU from two samples, rates, grouping of connections, loopback peers, names from the range table, notes, the order channel, the `nettop` life cycle. The offsets and error codes are in notes/DATA.md.

Copy `ranges.py` to `scripts/ranges.py` and `ranges.tsv` to `vitals/`. Add the date it was made as its first line, as a comment. `scripts/resources/ranges.sh` puts the table in the app's Resources. The app never downloads it.

`scripts/synthetic-app.py` is the test process, taken from `spikes/data/check.sh`: a child, a busy loop, an open temporary file, loopback sockets. On a line of standard input it opens one more file and one more connection. Later tasks use it too.

Fixtures: recorded bytes from synthetic processes for each record type, and `nettop` output with invented names and the documentation addresses 192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24 and 2001:db8::/32.

Check:

- Unit tests over the fixtures: every record type, a cut-off record, an unknown `nettop` header, names with dots and spaces, IPv6, a reused pid, counters that go backwards, tree and responsible pid attribution, longest prefix wins.
- `scripts/check-data.sh` runs a synthetic process with a child, a file and sockets, and compares `--dump` with `lsof` and `ps`: child pids, files, socket ends, memory within 2 percent, CPU seconds within 0.05. Port `spikes/data/check.sh`.
- The same for a process that uses `URLSession` against a local server: the connection is in our dump.
- Resting: no `nettop` process 6 s after `Rest`, and no wakeups.

### 4. The anatomy

Files: `anatomy/`. Needs 1.

Places, ranking, arrivals, departures, motion and instances as in DESIGN.md. Start from `spikes/lens/scene.blood`. No clocks inside: time comes in as `dt`, so a run can be replayed for clips and tests.

Check, with `blood test anatomy`:

- An item keeps its place while others come and go.
- No label crosses the rim or another label with the longest allowed names in all places. Compute boxes from given text sizes.
- Counts at the foot add up to what is not drawn.
- Rates and names are shortened as in DESIGN.md.
- The same snapshots and times give the same instances.
- A process with `readable: false` never yields a number.
- 1,000 frames allocate nothing after the first.
- With no traffic a vein has no pulse.

### 5. Real data in the glass

Files: `app/main.blood`. Needs 2, 3 and 4.

Join them. Order `Watch` at the press, so data is there when the glass opens. Handle no window, system-owned windows, apps that quit, and moving between windows.

Check:

- `--pid` on a synthetic process: the picture shows its child, file and connection by name.
- `--tour --seconds 26` over the windows that are open: at least five different apps, among them a browser, an Electron app and a terminal with child processes. The log has counts only. No picture is saved, since these are the person's windows. If one of the three kinds is not open, start a fresh copy with a temporary profile, a page from a local server or a harmless command, and quit only that copy.
- No missed frame while touring.
- Closing the stage window and quitting the synthetic app under the glass: no crash, and the right words appear.

### 6. Life and sound

Files: `app/sound.blood`, `lab/sounds.blood`, `scripts/resources/sounds.sh`, `app/main.blood`, small fixes in `anatomy/`. Needs 5.

Opening, closing, moving between windows, reduced motion, the four sounds and the mute. Port `spikes/sound` to `lab sounds DIR`, which `scripts/resources/sounds.sh` runs at build time.

Check: a contact sheet of the opening and closing at the frames shown in [evidence/open-and-close.png](evidence/open-and-close.png), made from the app over the stage with a synthetic process that opens a file and a connection while it is watched. The log shows each sound call under 1 ms. Run with `--quiet` when a person is near.

### 7. Freezing

Files: `app/freeze.blood`, `app/main.blood`, `anatomy/card.blood`. Needs 6.

As in DESIGN.md, Freezing.

Check: a posted click over the stage in `solid` mode freezes the glass and the stage gets no click. A click outside closes it, and the stage gets that one. Hovering a file shows its full path. `Save clip` and `Close` both work. Unit tests cover the text of every card.

### 8. Clip export

Files: `app/clip.blood`, `app/main.blood`. Needs 5.

Keep the last 8 seconds of snapshots, target changes and glass offsets in a ring. Replay them through the anatomy into pixel buffers, off the main thread's frame loop, with the glass shut. Then the save panel.

Check: `--clip FILE` for a synthetic process gives an H.264 file, 1080x1080, 60 frames a second, with the expected frame count, read back with AVFoundation or `ffprobe`. The log shows no grant. The three middle frames look right.

### 9. First launch, menu, settings

Files: `app/menu.blood`, `app/settings.blood`, `app/main.blood`. Needs 8.

As in DESIGN.md. Settings survive a restart. The hold key can be changed and works at once.

Check: with a cleared settings domain the glass opens by itself once, and not on the second launch. Every menu item is driven through `performActionForItemAtIndex:`, as in `spikes/menu`, and its effect is in the log. Each hold key opens the glass with posted events. Clear only the domain `dev.venogram.app`.

### 10. Icon and bundle

Files: `app/icon.blood`, `scripts/resources/icon.sh`, and one line in `app/main.blood` for the argument, agreed with whoever has that file. Needs 5.

`--icon FILE` draws 1024 by 1024. `scripts/resources/icon.sh` turns it into an `.icns` with `sips` and `iconutil`.

Check: look at it at 1024, 128 and 32. The glass and the red veins are still clear at 32.

### 11. Demo script and facts for the README

Files: `docs/DEMO.md`, `docs/FACTS.md`. Needs 6.

Another agent owns `README.md` and `docs/brand/`. Do not edit either. Give it what it needs in `docs/FACTS.md`: the build command, measured numbers with their method, limits, untested items, the test hooks, and the paths of pictures it may use. Every picture shows synthetic windows only.

The limits must include: polling misses short events, system processes share little, about a quarter of servers show as bare addresses, private macOS parts may change, clips do not include the window, tested on macOS 27.0.1 only, second display and 120 Hz untested.

`docs/DEMO.md` is a shot list for a silent 15-second clip: a plain desktop, the hold, the glass opening over a document, a file lighting up, a new vein growing, a slide to a terminal, the freeze, the release, the plain desktop again.

### 12. Final check

Go through the definition of done in a fresh clone. Record each line's result in `docs/PROGRESS.md`, with numbers. Fix what fails and go through it again.

The orchestrator makes a promo video after this. It is not your task. It will film the real app over the `lab` stage and synthetic processes, so keep those easy to run.

## Definition of done

- A clean clone builds with one documented command.
- The app launches, and the lens works over at least five different real apps, including a browser, an Electron app and a terminal running child processes.
- Lens movement holds the display's refresh rate in a measured run. Record the method and the numbers, including any misses.
- Idle CPU use is close to zero when the lens is off. Record the figure.
- Data shown for a test process matches `lsof` and `ps`, checked by a script.
- An app quitting, a window closing, or a display being unplugged under the lens does not crash it. Mark anything you could not physically test.
- All tests pass. No placeholder data, dead buttons or TODOs in shipped paths.
- The README explains it in one sentence, shows it, and lists its limits.

Expected to stay UNTESTED on this Mac: a second display and unplugging it (test the code path with `--split` and by posting the screen change notification), 120 Hz, a physical key press if nobody is there, sound judged by ear. Say so in the README and PROGRESS.md. Do not claim them.

The orchestrator will clone the repo fresh and go through every line itself.

## Honesty rules for the product

- Show WHERE an app connects. Never claim to show what it sends.
- Say so when data is unavailable, off limits or possibly missed by polling.
- Show a bare IP when the name is unknown. Do not guess an owner.
- Never call an app malicious or "spying". Show facts.
- Everything stays on the Mac: no telemetry, account or server.
- Never ship fake data as if it were real.

## Autonomy rules

- Do not ask the human anything. Choose the option that best serves the clip test, record it in `docs/DECISIONS.md`, and continue.
- When stuck, try three genuinely different approaches. Then cut scope in the way that hurts the demo least, and record it.
- If Blood has a bug, make a minimal reproduction, work around it and record it. Do not file issues or open pull requests on other people's repos.
- Do not give time estimates or plan by calendar. Order work by dependency.
- Commit and push after every finished task, so no work can be lost. Use atomic conventional commits, `<type>(<scope>): <imperative summary>`, 72 characters at most, no emojis, no AI attribution. Never force-push or skip hooks.
- Keep `docs/PROGRESS.md` current: last finished task, next task, open problems. After any interruption, read it, `docs/DECISIONS.md` and the git log, then continue. Never redo finished work.
- Do not settle for a smaller version because the run is long.

## Hard limits

- The repo stays private. No public release, post, package or upload.
- Spend no money and create no accounts.
- Never disable SIP, Gatekeeper or other system protection, and never use sudo.
- Never bypass a macOS permission prompt. The core lens must work without one. If an optional feature needs one, build it, mark it UNTESTED and move on. As designed, no feature needs one.
- Do not read, log or commit the contents of the user's files, or credentials. Fixtures must be synthetic or scrubbed of names, paths and addresses.
- Change nothing outside the project folder except the tools the build needs.

If a hard limit or missing sign-in truly blocks a step, finish everything that does not depend on it, then report the single action needed.

## A person uses this Mac

- Before moving the pointer, posting a key or covering the screen, check that `CGEventSourceSecondsSinceLastEventType` is over 30 seconds. Posted events reset it, so wait again between runs.
- Keep each on-screen run under 30 seconds. Give every overlay run a watchdog that kills that one process. Put the pointer back.
- Do not quit, close or type into the person's apps. The only key to post besides the hold key is F19. Only post clicks over the stage in `solid` mode.
- Never save pictures of the person's windows in the repo. Take pictures over the stage. If one shows anything else, delete it at once.
- Build only when you need the result, one build at a time.
- Never write the person's name, email, home path or host name into code, docs, tests or logs.

## The permission trap

Programs started from a terminal inherit the terminal's Screen Recording, Accessibility and Input Monitoring grants. A test there proves nothing. "Needs no permission" counts only from the app bundle, started with `open`, with a log that shows `CGPreflightScreenCaptureAccess`, `AXIsProcessTrusted` and `CGPreflightListenEventAccess` as false while the feature works.

Two things put a dialog on the person's screen, so avoid both. A bundle that touches a file on an external disk causes a "removable volume" prompt: if the clone is on one, copy the built app to `/tmp` and keep its logs there before opening it. Attaching `lldb` causes a Developer Tools prompt. If a prompt appears anyway, do not click it. Stop your process and record it.

## Style

- Strong types, small units, explicit errors, no dead or duplicated code. State as enums with data, not flags.
- Named constants for every number from DESIGN.md, in the file that uses them.
- Comments say why, or what a reader cannot see. Public functions get one line.
- Prefer pure Blood. Any C must sit behind a Blood interface and have its reason in ARCHITECTURE.md.
- Docs in plain prose: no em dashes, straight quotes, sentence case headings.
