# Spikes: how to run them and what they gave

Machine: Apple M6, 32 GB, macOS 27.0.1 (26A434), one 1920x1080 display at 60 Hz and scale 1. Blood 0.0.26. Run on 2026-12-30 from the repo root, with `export BLOOD=$(scripts/setup.sh)`.

Every spike that shows something builds an ad hoc signed bundle in `/tmp` and starts it with `open`, so it does not inherit the terminal's permissions. The bundles log `CGPreflightScreenCaptureAccess`, `AXIsProcessTrusted` and `CGPreflightListenEventAccess`. All three were false in every run recorded here.

Run the on-screen spikes only when nobody is using the Mac. Start the stage first, so that no real window is in a picture.

| Spike | One-line run | Result |
|---|---|---|
| Stage: synthetic windows that cover the display | `spikes/stage/build.sh && open -n /tmp/venogram-stage/Stage.app --args 20` | Works. Add `solid` to make the windows take clicks |
| Lens, moving on a path | `spikes/lens/run.sh orbit 9 private` | 530 of 530 frames on time |
| Lens with the sampler and `nettop` in the same process | `EXTRA="nettop load=PID" spikes/lens/run.sh orbit 9 private` | 530 of 530 frames on time, 7.7% of one core in total |
| Lens at twice the resolution | `EXTRA=x2 spikes/lens/run.sh orbit 5 private` | 290 of 290 on time, GPU 0.33 ms a frame |
| Lens held still, with a picture | `EXTRA="540 500" spikes/lens/run.sh still 5 private /tmp/out.png 3.2` | `docs/evidence/lens-light.png` |
| Hold, tap and typing | `clang spikes/lens/press.c -framework ApplicationServices -o /tmp/press`, then `spikes/lens/run.sh hold 7 private & sleep 5; /tmp/press` | The hold opened the glass. The tap and the typing did not |
| Click while held | the same, with the stage in `solid` mode, `EXTRA=catch` and `/tmp/press click` | The glass got the click. The window below got 0 |
| Hidden pointer | `EXTRA=nocursor spikes/lens/run.sh still 4 private` | Hidden from a background app. Back after normal exit and after `kill -9` |
| Idle cost | `spikes/lens/run.sh idle 12 private` | 0 wakeups in 12 s, 7.7 ms of CPU including start-up |
| Clip export | `spikes/lens/run.sh clip 5 private`, result in `/tmp/venogram-lens/log.mp4` | 300 frames, H.264, 1080x1080, written in 0.99 s |
| Full-screen app | `spikes/fullscreen/run.sh /tmp/out.png` | The glass is visible over another app's full-screen Space. One late frame while the Space changed |
| Kinds of glass | `spikes/glass/run.sh /tmp/out.png` | All five show live content. Apple's public glass is a grey blur at this size |
| Private filters | `spikes/glass/run.sh /tmp/out.png filters` | `docs/evidence/glass-filters.png` |
| Key and window lookup, in Objective-C | `spikes/input/run.sh` | Which calls work without a grant, and what each costs |
| Menu bar item | `spikes/menu/run.sh` | `status item visible=true entries=4 callbacks ran=4` |
| Sound | `cd spikes/sound && $BLOOD build sound.main -o /tmp/vsound && mkdir -p /tmp/vwav && /tmp/vsound /tmp/vwav` | Four sounds made in Blood. `NSSound play` blocks for 9 to 126 ms, the system sound service for 0.08 to 0.14 ms. Played at volume 0 |
| Resting worker thread | `cd spikes/threads && $BLOOD build threads.main -o /tmp/vthreads && /tmp/vthreads` | 0.11 ms of CPU in 5 s. An order arrives after 7.5 microseconds |
| Private C functions found at run time | `cd spikes/lookup && $BLOOD build lookup.main -o /tmp/vlookup && /tmp/vlookup` | A real one is found and called. A made-up one gives 0 |
| Process data | see `spikes/data/RESULTS.md` | 7 of 7 checks against `lsof` and `ps`, rerun by the lens researcher |

Things that go wrong:

- A bundle that reads or writes on an external disk makes macOS show a "removable volume" prompt. Keep bundles and logs in `/tmp`.
- Never attach `lldb`. It opens a Developer Tools password dialog.
- `blood check` on a package that uses Blood's own `objc` package refuses 8 functions inside that package. Check the entry file instead: `blood check main.blood`. Builds are not affected.
- A workspace member other than the root may not have a `main` with `needs`. The lens spike uses the sampler in `spikes/data`, which has one, so `spikes/lens/build.sh` copies both into a workspace in `/tmp`.
- `nettop`, `load=PID` and the data spikes print counts only. `vndata snapshot PID --show` prints real paths and addresses, so do not paste its output anywhere.
