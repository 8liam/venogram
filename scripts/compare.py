#!/usr/bin/env python3
"""Usage: compare.py A.png B.png   Prints ok when every pixel is the same, or how many differ. Needs only sips."""
import subprocess, sys, tempfile, os

def pixels(path):
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, "x.bmp")
        subprocess.run(["sips", "-s", "format", "bmp", path, "--out", out], check=True, capture_output=True)
        return open(out, "rb").read()

a, b = pixels(sys.argv[1]), pixels(sys.argv[2])
different = sum(x != y for x, y in zip(a, b)) + abs(len(a) - len(b))
print("ok" if different == 0 else f"no, {different} of {len(a)} bytes differ")
