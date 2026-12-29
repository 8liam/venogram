#!/usr/bin/env python3
"""Usage: contact-sheet.py VIDEO OUT.png   Lays out frames of the glass opening, at work and closing. Needs ffmpeg.
The first frame that differs from the still stage is taken as the opening, the last one as the end of the closing."""
import subprocess, sys

RATE, SIDE = 60, 60
OPENING = [0, 2, 4, 6, 8, 13, 19, 26, 34, 48]
CLOSING = [-10, -7, -5, -3, -1]

video, out = sys.argv[1:3]
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", video, "-vf", f"fps={RATE},scale={SIDE}:{SIDE}", "-pix_fmt", "gray", "-f", "rawvideo", "-"], check=True, capture_output=True).stdout
frames = [raw[i:i + SIDE * SIDE] for i in range(0, len(raw), SIDE * SIDE)]
still = frames[0]
changed = [i for i, f in enumerate(frames) if sum(abs(a - b) > 40 for a, b in zip(f, still)) > 6]
if not changed or changed[-1] >= len(frames) - 2: sys.exit("the video does not hold a whole look")
first, last = changed[0], changed[-1]
picks = [first + t for t in OPENING] + [last + 1 + t for t in CLOSING]
select = "+".join(f"eq(n\\,{n})" for n in picks)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-vf", f"fps={RATE},select={select},scale=380:380,tile=5x3", "-frames:v", "1", out], check=True)
print(f"ok (open for {(last - first + 1) / RATE:.2f} s)")
