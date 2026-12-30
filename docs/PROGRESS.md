# Progress

- Phase: 3, build. Tasks 1 to 12 are done, see the results below. The look was redesigned after that and merged, see the next section
- Next: the orchestrator's review. A demo clip of 15.7 seconds has been filmed and is kept outside the repo
- Open problems: none known in the code. What could not be tested here is listed at the end of the results

## Release 0.1.0

To release: change `scripts/version.sh`, write `docs/releases/vX.Y.Z.md`, push, then push the tag `vX.Y.Z`. CI does the rest and refuses a tag that does not match the version.

Version 0.1.0 is published: https://github.com/8liam/venogram/releases/tag/v0.1.0. The published archive matches its checksum and opens on macOS 27.0.1.

The build job took 76 seconds with empty caches (run 52684594701) and 40 seconds with full ones (run 52684598325), one run each. Waiting for a free Mac took 5 and 12.5 minutes in those runs. When no Mac is free for about 22 minutes GitHub drops the job: start it again with `gh run rerun`.

In CI, macOS 26.7.3 on a virtual machine runs the tests and the data check, and opens the glass once without a permission. Nobody has seen the glass there. Process names no longer lose their middle when two lines are enough, see entry 51 in [DECISIONS.md](DECISIONS.md).

## Release 0.1.1: a live glass that can be pinned

A person tried the glass on Claude Code in a terminal and saw no reaction to a prompt. Entries 54 to 56 in [DECISIONS.md](DECISIONS.md) say why and what changed.

Published: https://github.com/8liam/venogram/releases/tag/v0.1.1. The published archive matches its checksum and opens on macOS 27.0.1.

Tested with a real Claude Code session behind `login` and `zsh` on a pseudo-terminal: with the glass pinned, a prompt made the vein to Anthropic and the process `claude` light up about a second later, 0 of 799 intervals missed. Every process and server that `lsof` listed for the session was known to the app. In an app with 74 processes and several sessions, `claude` is named now. In a window with a text field, keys and clicks reached the app under and beside the pinned glass. Not tested: Claude Code inside Terminal or Ghostty themselves, because both stopped at a permission prompt.

`pin`, `orbit`, `hold`, `clip`, `leave`, `life`, `reduced`, `menu` and `check-data.sh` passed again. `full`, `idle`, `rest`, `split`, `fallback`, `kill`, `stuck`, `welcome` and the tour were last run before this change.

## Redesign

The glass is now an angiogram, described in [DESIGN.md](DESIGN.md). Why, and what lost, is in [DECISIONS.md](DECISIONS.md), entries 40 to 50. `vitals` and `model` are unchanged, and so are the shims: none.

Measured on 2026-12-30 with the final build of the branch, on the machine described below.

| Check | Result |
|---|---|
| `scripts/test.sh` | 44 of 44, `blood lint` on both entry files 0 findings |
| `scripts/check-data.sh` | 11 of 11 |
| `check-screen.sh orbit` | 0 of 550 intervals missed. Frame 0.66 ms at the median, 1.63 ms at the 99th percentile |
| The same path over a real app with 96 processes, 114 files and 49 servers | 0 of 549. Frame 0.65 ms and 1.66 ms |
| `idle`, `rest` | 0 wakeups in 15 s, 0.01 percent of one core. `nettop` is gone 6 s after a look |
| `hold`, `pin`, `clip`, `reduced`, `fallback`, `leave`, `welcome`, `menu`, `kill`, `stuck`, `life` | Pass. The desktop is the same afterwards, pixel for pixel |
| `split`, `full` | 0 of 286, and 2 of 521 while another app goes full screen, which is the most the check allows |

The median frame went from 0.34 to 0.66 ms, because vessels take two more passes. The 99th percentile is unchanged. Repeated after the merge, all passed: the build in a fresh clone in 35 s with 44 of 44 tests and `check-data.sh`, `check-tour.sh` over five apps with 0 of 906 missed, and `orbit` with every CPU core busy with 0 of 550 missed.

## Results of the first look

These numbers are from before the redesign.

Measured on 2026-12-30 on the machine described below. The last full pass ran every check below from one fresh clone. Every on-screen run used the bundle, copied to `/tmp` and started with `open`, while no other program filled the GPU.

| Definition of done | Result | Evidence |
|---|---|---|
| A clean clone builds with one command | Yes | `scripts/build.sh` in a fresh clone in `/tmp`, compiler download included: 27 s. Also with Apple's Command Line Tools alone |
| Works over five real apps | Yes | `scripts/check-tour.sh`: a Chromium browser, two Electron apps, Terminal with child processes and Finder. 0 of 908 intervals missed, no crash, no permission |
| Holds the refresh rate | 0 of 550 intervals missed | `check-screen.sh orbit`, 9 s of movement at 60 Hz with the sampler and `nettop` running. A gap over 1.5 periods counts as missed. The first interval after opening is left out, because the display link is only starting then: it was 27 ms in this run. Frame 0.34 ms at the median, 1.56 ms at the 99th percentile. An earlier run with every CPU core busy: 0 of 550. Crossing two panels, `split`: 0 of 286. While another app goes full screen, `full`: 0 of 526, and 1 of 525 in an earlier run |
| Idle CPU | 0.01 percent of one core, 0 wakeups in 15 s | `check-screen.sh idle`, read from outside the process. `nettop` is gone 6 s after a look (`rest`) |
| Data matches `lsof` and `ps` | Yes, 11 of 11 | `scripts/check-data.sh`: child pids, files, socket ends, memory, CPU seconds, a `URLSession` connection |
| Quitting apps, closing windows, lost displays | No crash | `check-screen.sh leave`. The lost display is half of the real one, taken away while the glass is open |
| All tests pass | 51 of 51, lint 0 findings | `scripts/test.sh`, and again in CI from a fresh clone. No TODO, no invented data in the shipped packages, every menu entry and button is driven by a check |
| README explains, shows, lists limits | Pass | Updated in `cec523c`: the sentence, two pictures of the real app, every limit and untested item from [FACTS.md](FACTS.md) |

More checks, all passed: a hold opens the glass and a tap or typing does not, and the desktop is the same afterwards, pixel for pixel (`hold`). The pointer returns after `kill -9` (`kill`) and after the main thread hangs (`stuck`). Freezing, cards, both buttons, and clicks that reach only what they should (`freeze`). Sounds, at most 0.17 ms a call (`life`). Clips: H.264, 1080x1080, 60 frames a second (`clip`). Menu, save panel, settings after a restart, each hold key (`menu`). First launch, once only (`welcome`). Reduced motion (`reduced`). The drawn film without the private classes (`fallback`).

### When the GPU is full

During this work another program on the Mac rendered video and kept the GPU at 100 percent. In that state the glass misses frames, as every window does: 62 of 396 in one run. In the moments when that program paused, the glass over the real desktop took 11 percent of the GPU, WindowServer included.

### A glass that got stuck

Twice, on a Mac that had run out of memory, a frame never came back from WindowServer and the glass stayed on screen. It did not happen again in 113 runs made to provoke it. The app now waits 25 ms at most for a frame, and a guard thread ends the app after 3 seconds without one, which gives the pointer and the desktop back.

### Untested

- A second display, and unplugging a real one
- 120 Hz
- A physical press of the key. All presses were posted
- The sounds, judged by ear
- The look and the smoothness of the glass on any macOS but 27.0.1

## Added by the human after launch

Phase 4, only after the final review passes: make a promo video with https://github.com/anomalyco/bloodshot. Film the real app, using synthetic windows and test processes so nothing personal appears. The video stays local or in the private repo, since the brief forbids public uploads.

README and logo: launch a separate agent at the same moment as the implementer. It owns `README.md` and `docs/brand/` only, and the implementer does not edit them. Follow the format of https://github.com/anomalyco/blood (centred logo with light and dark versions, one-line pitch, link row, status warning, then sections). Draw an original, blood-themed logo; do not copy or adapt Blood's mark. Claim only what works at the time of writing. After the build passes review, run the agent again to update the README with real screenshots, measured numbers and limits, and keep it current after later changes.

## Working folder

`ROOT=/Volumes/predator/t3-offload/scratch/2026-12-29-venogram-self-orchestrating-build-you-415eb3a6`

- `$ROOT/BRIEF.md`: the original brief, word for word
- `$ROOT/tools/blood`: pinned compiler, 0.0.26
- `$ROOT/tools/blood-src`: matching source, tag v0.0.26, commit 5e39bf1df33b6f948a10ad29dc8060682bf0233d
- `$ROOT/venogram`: this repo

## Threads

| Role | Thread | Task | Model and effort |
|---|---|---|---|
| Orchestrator | 6ab0c6a9-e5c7-408a-b778-14b2415eb3a6 | | claude-opus-5-6, high |
| Researcher | thread:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A0b2b29c2-d9dc-466b-8600-4ff0bb11f9b7 | node:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A0b2b29c2-d9dc-466b-8600-4ff0bb11f9b7 | claude-opus-5-6, xhigh (confirmed by launch result) |
| Data scout | thread:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A4ff9f226-9a2f-47f9-b2be-17a17a131e6b | node:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A4ff9f226-9a2f-47f9-b2be-17a17a131e6b | claude-opus-5-6, medium |
| Implementer | mcp:launch:654b3b7768dc5ea68feb0cee38471487b4704de65d963b1ec38e4ec375cf47ba | | claude-opus-5-6, high (confirmed by launch result) |
| README and logo | mcp:launch:46aab201b8fc70c9cd3e7deed7b63e1cd0f679d43013c9b5b10d9cf949e14305 | | claude-opus-5-6, medium. Worktree branch `docs/readme` |

## Test machine

Apple M6, 32 GB, macOS 27.0.1 (26A434), Xcode 27.3, one 1920x1080 display at 60 Hz, scale 1.0. No second display, so unplugging one cannot be tested physically.
