# Decisions

Each entry: what was chosen, what else was considered, why. Evidence is in [RESEARCH.md](RESEARCH.md). Add new entries at the end and never renumber.

## 1. Pure Blood with our own thin bindings

Considered: `pkg/ui`, an Objective-C shim. `pkg/ui` cannot draw the scene, bend a disc or report a key release. A shim turned out to be unnecessary: every call works from `extern service`. The only outside pieces are Blood's own `objc` package, for blocks, and `pty`, which contains the C file that ships with Blood.

## 2. The private backdrop is the main look, a drawn film is the fallback

Considered: Apple's public glass, `NSVisualEffectView`, asking for Screen Recording. Public glass at 500 points is a grey blur, and a prompt on first launch would lose the person. The private classes are looked up by name at launch. If any is missing, or the app is started with `--fallback`, the film is drawn at 0.92 opacity and everything else stays the same. The cost: the app cannot go in the Mac App Store, which is not a goal, and Apple can remove the classes.

## 3. The app never asks for a permission

Considered: Screen Recording for clips that include the window, Accessibility for more keys. Nothing planned needs either. The brief allows asking at first export. That is not needed, because clips are drawn again from the data.

## 4. Hold right Option

Considered: a function key, Fn, a hotkey with a letter, double tap. Modifier changes are the only key events that reach a background app with no grant. Right Option is under the thumb of the hand that is often on the trackpad, and few shortcuts use it. Settings offer right Command, and Control with Option, for keyboards or people that need them. Holding takes 120 ms, so typing an accented letter never opens the glass.

## 5. The glass takes clicks while it is held open

Considered: full click-through, which the brief lists. The person needs a way to freeze the glass, and clicks are the only button left that needs no permission. The pointer is always at the centre of the glass, so a click means "this one". When the glass is shut the panel is ordered out, so nothing is in the way.

## 6. The pointer is hidden while the glass is open

Considered: leaving it in the middle. It covers the app icon and spoils the idea that the pointer became a lens. The two private calls are looked up at run time. If they are missing the pointer stays visible.

## 7. The anatomy hangs in the window and drifts after the glass

Considered: fixed to the glass, fixed to the window. Fixed to the glass looks like a sticker on the pointer. Fixed to the window makes people hunt for the content. A critically damped spring with a 58 point limit gives both: move, and the glass slides over something that stays behind. Stop, and it settles in the middle.

## 8. Two colours carry the meaning

Considered: a colour per type of item, a colour per provider. Cold blue is what the app is: processes and files. Hot red is what leaves it: connections. A stranger can read that in a silent clip. Red here means blood, not danger, and nothing in the text says otherwise.

## 9. Files on the left, processes down the middle, servers on the right

Considered: a radial tree, a force layout. A force layout moves when nothing happened. Fixed places give the same app the same picture, and left to right reads as a flow.

## 10. One glass size, 500 points

Considered: a size setting, scaling with the display. 500 points fits two 20 character columns and the tree. A setting would double the layout testing for little gain.

## 11. Strands count connections, pulses show bytes

Considered: decorative branching veins, random pulses. Every visible thing must be true. A vein has one strand per connection, up to five. Pulses move outward for bytes sent and inward for bytes received, and their brightness follows the rate. A vein with no traffic is still.

## 12. libproc for processes and files, `nettop` for connections

Considered: libproc alone, `lsof`, the private NetworkStatistics framework, Endpoint Security. libproc and `lsof` cannot see connections made through Apple's networking stack, so Safari would appear to connect to nothing. NetworkStatistics misses the same flows without an entitlement. Endpoint Security needs root and an entitlement. libproc sockets fill the first frames until `nettop` answers.

## 13. No lookups of any kind for names

Considered: reverse DNS as an option. It tells a resolver what the person's apps talk to and named the real service for 4 of 112 hosts. Labels come from a bundled table of published ranges, always with the word "network" and the address beside it.

## 14. Text is drawn by Core Text into one shared texture

Considered: text layers over the glass. Text layers cannot sit under the rim light, bend, fade with the rest or appear in a clip.

## 15. Instances go to Metal with `setVertexBytes`

Considered: a ring of shared buffers. A frame has fewer than 150 instances of 64 bytes. Batches of 64 fit in the 4 KB limit, need no synchronisation and no raw pointers.

## 16. Shader source is compiled at launch

Considered: a precompiled library. It needs the Metal toolchain at build time, which a clean Mac with only Command Line Tools may lack (ASSUMED). Compiling takes 1 to 95 ms once, before the first hold.

## 17. System sounds, not `NSSound`

Considered: `NSSound`, `AVAudioEngine`. `NSSound` stalls the main thread for up to 126 ms. An audio engine keeps a thread awake. The system sound service returns in 0.1 ms and runs elsewhere. It has no volume control, so loudness is set in the WAV files.

## 18. Clips show the anatomy on dark film

Considered: recording the screen. The clip is drawn again from recorded samples at 1080x1080 and 60 frames a second. It never contains the window behind the glass, so it also never leaks what was on screen. File names, process names and addresses do appear, and the save panel says so.

## 19. The data freezes with the glass

Considered: a pinned glass that keeps updating. To inspect something it must hold still. Sampling stops at the click, motion slows to 12 percent so it still looks alive, and the glass says when it was frozen.

## 20. No launch at login, no update check, no size or theme settings

Considered: all four. None helps the clip, and each adds a surface to test. Quit and reopen is enough for a first version.

## 21. Several packages, pure where possible

Considered: one package. The scene layout and the parsers are pure, so they get fast tests without a display. It also lets several people work without touching the same files.

## 22. Shown as "macOS does not share this", never as zero

Considered: hiding items that cannot be read. A system process with no numbers looks idle if the glass prints 0. The glass states the reason instead.

## 23. A root package that only names the entry

Considered: no root `package.blood`, as ARCHITECTURE.md had it. Blood refuses `std.sys.Host` to a program whose package another member depends on, and `lab` depends on `app`. A two-line `package.blood` at the root with `entry: "venogram.main"` lifts that. It has no sources and is not a member.

## 24. One person builds all of it

Considered: two helper agents for the data engine and the anatomy, which the handover allows. The interfaces were already settled in one head, and builds and the screen are shared, so helpers would mostly wait.
