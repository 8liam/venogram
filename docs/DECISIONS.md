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

Changed by entry 46. Considered: a colour per type of item, a colour per provider. Cold blue is what the app is: processes and files. Hot red is what leaves it: connections. A stranger can read that in a silent clip. Red here means blood, not danger, and nothing in the text says otherwise.

## 9. Files on the left, processes down the middle, servers on the right

Changed by entry 40: processes are on top, and all of it is one tree. Considered: a radial tree, a force layout. A force layout moves when nothing happened. Fixed places give the same app the same picture, and left to right reads as a flow.

## 10. One glass size, 500 points

Replaced by entry 45: 580 points. Considered: a size setting, scaling with the display. 500 points fits two 20 character columns and the tree. A setting would double the layout testing for little gain.

## 11. Strands count connections, pulses show bytes

Considered: decorative branching veins, random pulses. Every visible thing must be true. A vein has one strand per connection, up to five. Pulses move outward for bytes sent and inward for bytes received, and their brightness follows the rate. A vein with no traffic is still.

## 12. libproc for processes and files, `nettop` for connections

Considered: libproc alone, `lsof`, the private NetworkStatistics framework, Endpoint Security. libproc and `lsof` cannot see connections made through Apple's networking stack, so Safari would appear to connect to nothing. NetworkStatistics misses the same flows without an entitlement. Endpoint Security needs root and an entitlement. libproc sockets fill the first frames until `nettop` answers.

## 13. No lookups of any kind for names

Considered: reverse DNS as an option. It tells a resolver what the person's apps talk to and named the real service for 4 of 112 hosts. Labels come from a bundled table of published ranges, always with the word "network" and the address beside it.

## 14. Text is drawn by Core Text into one shared texture

Considered: text layers over the glass. Text layers cannot sit under the rim light, fade with the rest or appear in a clip.

## 15. Instances go to Metal with `setVertexBytes`

Considered: a ring of shared buffers. A frame has fewer than 250 instances of 64 bytes. Batches of 64 fit in the 4 KB limit, need no synchronisation and no raw pointers.

## 16. Shader source is compiled at launch

Considered: a precompiled library. It needs the Metal toolchain at build time, which a clean Mac with only Command Line Tools may lack (ASSUMED). Compiling takes 1 to 95 ms once, before the first hold.

## 17. System sounds, not `NSSound`

Considered: `NSSound`, `AVAudioEngine`. `NSSound` stalls the main thread for up to 126 ms. An audio engine keeps a thread awake. The system sound service returns in 0.1 ms and runs elsewhere. It has no volume control, so loudness is set in the WAV files.

## 18. Clips show the anatomy on dark film

Considered: recording the screen. The clip is drawn again from recorded samples at 1080x1080 and 60 frames a second. It never contains the window behind the glass, so it also never leaks what was on screen. File names, process names and addresses do appear, and the save panel says so.

## 19. The data freezes with the glass

Changed by entry 54.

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

## 25. Slow questions go to a worker, called the scout

Considered: asking for the owner and icon on the main thread, as the spike did. WindowServer took up to 9 ms and an icon up to 80 ms. The main thread now asks only for a window number, after its frame is on the way, so the lookup has to end before the next frame. The check asks for a 99th percentile under 12 ms instead of 1 ms for that reason.

## 26. `nettop` starts 120 ms into a press

Considered: starting it at the press. Every use of right Option for typing would have started a process. libproc shows the first servers until `nettop` answers.

## 27. A sixth place for processes, and file or server names cut by width too

Changed by entry 45: five places. The rest holds. Considered: five places and 20 characters only. Browsers and Electron apps have many helpers. Twenty wide letters can still cross the rim, so a label that does not fit is cut further. Files that several processes hold open are drawn once, and parts of the app's own bundle rank last.

## 28. Short names in the glass, full names on the card

Considered: the full names everywhere. `Amazon AWS network` with an address and a rate does not fit beside a vein. A helper called `Name Helper (Renderer)` is drawn as `Renderer`. The card has every name in full.

## 29. A rate that is not known yet is left blank

Considered: `idle` until the first sample. `idle` would be a claim about traffic that nobody has measured.

## 30. The hold key shows a window's app, and nothing below or above

Considered: looking at menus, panels and the Dock too. The tour and the lookup take ordinary windows, layer 0, for real apps. Anything else is shown as no window or as owned by the system.

## 31. No card until the pointer has moved after the click

Considered: showing the card at once. The click lands on something almost always, and a card would cover the picture that was just frozen. Buttons act when the mouse button comes up, as everywhere on the Mac.

## 32. A clip records what the glass was told, not what it drew

Considered: keeping pictures. The reel holds snapshots, steps and window changes for 8 seconds and plays them again, so a clip has 60 frames for each second even if the display missed some. Recording ends when the glass freezes or closes. The file gets its name only when it is complete, and Finder shows it.

## 33. The first glass leaves the pointer alone

Considered: the same glass as with the key. Nobody asked for it, so the pointer stays visible, clicks go to the app below, and the glass keeps wholly on the display. It closes toward the menu bar item in 0.45 s, long enough for the eye to follow. Holding the key turns it into an ordinary look.

## 34. Focus goes back after a dialog

Considered: leaving Venogram in front. The app has no window of its own, so after an alert or the save panel the app that was in front is brought back.

## 35. The icon is drawn with a smaller glass

Still so, with the tree of entry 40 on paper. Considered: the glass at its real 500 points. Lines of 1 point vanish at 32 pixels. The icon uses the same renderer with a glass of radius 108, so lines and nodes are thicker.

## 36. A stuck glass ends the app

Considered: waiting for WindowServer. Twice on a Mac that was out of memory a frame never came back and the glass stayed on screen. See the guard in ARCHITECTURE.md. It did not happen again in 113 runs made to provoke it, so the cause is known only from the system log, which named a display fence that timed out.

## 37. Checks wait for a free GPU

Considered: measuring at any time. With all CPU cores busy the glass misses no frame. When another program keeps the GPU at 100 percent, every window on the Mac is late, this one too. The checks note GPU load, repeat a failed run only if the load passed 80 percent, and print each failure.

## 38. Sound checks use silent files

Considered: playing the tones. The same calls run with every sample at zero, so a check at night wakes nobody.

## 39. The stage can be a small app of its own

Considered: drawing invented data for the demo. With `live` the stage starts helpers, opens files and holds connections, so pictures and the demo show the real app reading real facts about a test app. `online` asks five public web servers for one small file a second, because only then do network names appear. Their addresses are the same worldwide, so a picture does not tell where it was taken. Nothing of this reaches the app that ships.

## 40. The look is an angiogram: one tree out of the app's icon

This replaces the blue negative film of the first version, which read as a dark effect with small text on it. Three directions were drawn as real pictures from the same invented data, each over a light document and a dark window, with much and with almost nothing to show. The pictures are [angiogram](evidence/direction-angiogram.png), [porcelain](evidence/direction-porcelain.png) and [fundus](evidence/direction-fundus.png).

- Angiogram, chosen: black film lit from behind, bone-white and blood-red vessels growing upward out of the app's icon. It looks like the thing the app is named after, so a stranger reads "inside the body of this app" without a word. It has the strongest contrast over a white page, where most windows are. All growth goes one way, so labels sit beyond the tips and no vessel crosses one, and the growth itself tells the story in a silent clip.
- Porcelain lost: a light disc with navy and crimson vessels around an icon in the middle. It reads as an infographic or an octopus, almost vanishes on a white page, and vessels leave in all directions, so they cross names.
- Fundus lost: amber tissue like the back of an eye. It reads as an eyeball or a planet, red on orange is weak, and it fights with the colours of app icons.

## 41. Two live views: a dim film and a clear bent rim

Considered: one view with a strong bend and a negative, as before. The negative of a page competes with every label that lies on it. Now the film shows the window as a dim, soft shade, and only the polished rim shows it plain, sharp and bent. The rim alone is enough to say "glass over a live window", and labels stay readable over anything. The film is round by its corner radius and not by a mesh: at the joints of a mesh WindowServer leaves single bright pixels, which were invisible on the old look and glittered on black. Content is no longer bent at the rim, because none reaches it.

## 42. Vessels melt into each other

Considered: drawing each vessel as a line, as before. Each vessel is added to a texture of densities, and the glass then finds one surface in it and lights it. Trunks thicken by themselves where branches join, without any layout code for it. The cost is two textures as large as the glass. The numbers are in [FACTS.md](FACTS.md).

## 43. All vessels start at the app, not at the process that owns them

Considered: files and servers hanging from their helper process, and helpers from their parent, as before. With several owners the lines crossed each other and the names. The owner is still shown, on the card and by lighting its stem when an item is pointed at. Links between processes are no longer drawn: a card says whether the app started a process or macOS credits it to the app.

## 44. Twigs stand for what has no place

Considered: only the count at the foot. A browser with 200 files looked the same as an editor with six. One twig for one item keeps the rule that everything visible is true. There are at most 50 for files, 15 for processes and 20 for servers, and the foot line keeps the true numbers, because nobody counts twigs.

## 45. Glass of 580 points, larger type, five places for each kind

This replaces entries 10 and 27. Type of 12 points was too small for a clip that is watched on a phone. Names are 14 now and the app's name 22, which needs a larger glass and room between rows. Six rows would need smaller type, and the sixth process or file was rarely one that anybody looked for. The leash of entry 7 is 38 points instead of 58, because labels now reach nearer to the rim.

## 46. Shape as well as colour

This changes entry 8: bone and blood replace cold blue and hot red. Red against blue-white is not visible to everybody, so each kind also has its own side and its own mark: pages on the left, balls on top, ringed ports on the right.

## 47. The tree fits what there is

Considered: the same places with one item as with fifteen. An app with one helper left most of the glass black. With fewer than six items the icon is larger and nearer to the middle, and an app that shows nothing is a large icon with a sentence. A side without items says so.

## 48. Frozen: paper cards in two pockets

Considered: a dark card beside the item, as before. A dark card on black film is hard to see, and beside the item it covered neighbours. Cards and buttons are paper, the one bright area in the picture. A card always opens on the side away from its item and beside the trunk, so it hides neither the item nor the heart. The note about address ranges is shorter: `Amazon publishes this address range. Which service it is cannot be seen.`

## 49. The glass is shrunk to nothing before its panel goes

WindowServer kept a panel with the two live views on the display for a quarter of a second after it was ordered out, as a dot that stood still. `Overlay.hide` now shrinks the layers first. Frames of a recording end with the glass gone on time.

## 50. The stage has an icon

Considered: the blank icon that macOS gives a bundle without one. The heart is the largest thing in the glass, so in pictures of the test app it was a pale placeholder. `scripts/stage.sh` draws a plain document icon.

## 51. A long process name gets two lines

Considered: the middle cut out, as before, and moving long names to the top place. `SetStore...vice` tells nobody what the process is, although the glass has the room, and a place shows rank. Now a name that is too wide for its place is broken between words into two smaller lines. The old limit of 20 characters is gone for processes, so the top place shows `SetStoreUpdateService` whole.

## 52. One CI job with two caches

Considered: a job for each check. Every macOS job waits for a machine and restores the compiler, while all compiling together is short. The compiler has a cache that changes with `blood.lock`. Packages and compiled code have a second one that starts from the last run. A push that only changes documents runs nothing. Releases are made from a tag by the same job, so nothing is released that was not tested.

## 53. The repo is public, for its CI and releases

The human asked for a release through GitHub Actions and allowed a public repo if that is needed. It was: GitHub did not start macOS jobs in the private repo, and standard runners are free for public repos. Before that, every file and message of the whole history was searched for names, addresses, paths and keys, and every picture was looked at. Nothing private was found.

The app is signed ad hoc, because notarization needs a paid Apple account, so macOS asks once before it opens a downloaded copy.

## 54. A click pins a live glass

This replaces entry 19. A person asked what Claude Code in a terminal connects to when it gets a prompt, and the glass did not react. It could not: typing needs the key let go, which shuts the glass, and a clicked glass had stopped looking. Now a clicked glass goes on. To read a card, items must hold still, so they keep their places while the pointer rests on one, and only numbers change. A click outside no longer closes it, because the person clicks and types in the app below. The clip has the last 8 seconds up to `Save clip`, without the buttons.

Considered: a second gesture for a live glass beside the frozen one. Two kinds of staying are hard to explain, and nobody needs the still one when the pointer holds items still.

The cost: a pinned glass draws 60 frames a second and `nettop` runs until it is closed.

## 55. Traffic wakes a vein

Considered: pulses alone, as before. A server that sends text at 1 KB/s looked almost like an idle one, and in a chat all connections are open before the prompt, so nothing new grew. The change from thin and dim to thick and bright is seen from the corner of the eye. It is measured traffic only: an idle vein never wakes.

## 56. Who uses the network is named first

Considered: by CPU alone, as before. Then, `claude` was not among the named processes of an app with 67, because it waits for its server most of the time, and in a terminal `login` and `zsh` ranked beside it. The question people ask is what connects, so the processes that do come first.
