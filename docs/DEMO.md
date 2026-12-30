# Demo

Shot list for a silent clip of 15 seconds. Someone who has never heard of Venogram should understand it by the third second and want it by the tenth.

One take, no cuts, no captions, no zoom. The picture is the display itself, 1920x1080 or a 1080x1080 crop around the glass. Every window in it is a test window, and everything in the glass is real data about the test app.

## Shots

| Time | What happens | Why it is there |
|---|---|---|
| 0.0 to 1.5 | A plain desktop with a document and a dark terminal. The pointer moves over the document and rests | The viewer sees a normal Mac, so what follows is a surprise |
| 1.5 to 2.5 | The key goes down. The glass opens under the pointer, the page turns into black film, and the app's icon beats in it | The one moment that must be understood without words |
| 2.5 to 5.0 | A tree grows out of the icon: helpers on top, files on the left, red vessels to servers on the right. The hand holds still | Time to read two or three names |
| 5.0 to 6.5 | A file opens. A white branch grows and flashes on the left | Shows that this is live |
| 6.5 to 8.5 | A connection opens. A red branch grows out to a server and its pulses start | The strongest picture. Keep the pointer still |
| 8.5 to 10.5 | The glass slides over to the terminal. The tree swings after it from its root and the lines of text bend past the rim | Shows that it is a lens and not a window |
| 10.5 to 12.5 | A click. The glass is pinned with a white ring. The pointer rests on a server and a paper card opens: `Shows where it connects, not what it sends.` | The honest claim, in the product's own words |
| 12.5 to 13.5 | The key is pressed once. The glass shrinks and is gone | |
| 13.5 to 15.0 | The same plain desktop as at the start | It leaves nothing behind, and the clip loops |

## How to film it

1. Build the app and the stage, and copy the app off an external disk, so that macOS does not ask about removable volumes.

   ```sh
   scripts/build.sh && scripts/stage.sh
   cp -R build/Venogram.app /tmp/
   ```

2. Skip the first launch, or let the glass open once by itself: `defaults write dev.venogram.app welcomed -bool YES`.
3. Open the app, then the stage for 60 seconds. `solid` keeps clicks away from the windows below, and `live` gives the stage helpers, files and connections of its own.

   ```sh
   open /tmp/Venogram.app
   open -n /tmp/venogram-stage/Stage.app --args 60 solid live online
   ```

4. Start the recording, then act out the shots. `pkill -USR1 -x Stage` opens one more file and one more connection at the moment you want them.

`live` alone keeps all connections on the Mac, and the glass says `This Mac` for each server. `live online` also asks five public web servers for one small file a second, so that network names appear. Nothing else is sent, and nothing starts without that word.

The hold can be posted by a program: `/tmp/venogram-stage/press move=540,500 down wait=9000 up`. It moves the real pointer, so nobody should be using the Mac.

## What not to show

- No window of a real person's, no real file names and no private addresses. Look at each frame of the terminal and the menu bar.
- No claim about what is sent. The clip shows where the app connects.
- The clip that the app saves by itself does not contain the window behind the glass. Use a screen recording for the demo.
