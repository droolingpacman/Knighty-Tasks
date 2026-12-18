"""Builds the sheet of the large treasure chest that ends each run of a stage.

Run from the project root:
    python3 tools/art/chest.py [--preview out.png]

The chest itself is drawn by PixelLab (props.json, through pixellab.py): a closed and an open
state, kept in tools/art/pixellab/chest/. It stands at a slight three-quarter angle with its front
and lock turned to the left, toward the knight coming up the road. This script adds the light and
writes assets/sprites/props/chest.png: one row of 4 frames, 64x64 each. Frame 0 is closed; 1 the
lid thrown back in a burst of light; 2 the light fading; 3 open, a soft glow over the gold.
"""

import sys
from pathlib import Path

from PIL import Image

from pixel import dither, hex_rgba, preview, sheet

HERE = Path(__file__).resolve().parent
RAW = HERE / "pixellab" / "chest"
LIGHT = (hex_rgba("#ffd860"), hex_rgba("#fff4b0"))
MOUTH = (28, 27)  # where the light pours out of the open chest, in frame pixels


def gold_like(px):
    r, g, b, a = px
    return a > 0 and r > 150 and g > 110 and b < 140


def with_light(base, strength):
    """The open chest with light fanning up out of it, over the dark inside of the lid and the air
    above, and its gold brightened at the brightest."""
    im = base.copy()
    px = im.load()
    cx, cy = MOUTH
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if gold_like(px[x, y]) and strength > 1.0:
                px[x, y] = (min(255, r + 25), min(255, g + 25), min(255, b + 30), a)
            if y >= cy or (a != 0 and r + g + b > 150):
                continue
            dx = (x + 0.5 - cx) / ((cy - y) * 0.55 + 4)
            if abs(dx) < 1.0:
                k = (1 - abs(dx)) * (0.3 + 0.7 * y / cy) * strength
                if dither(x, y, k):
                    px[x, y] = LIGHT[1] if k > 0.55 else LIGHT[0]
    return im


def frames():
    closed = Image.open(RAW / "closed.png").convert("RGBA")
    opened = Image.open(RAW / "open.png").convert("RGBA")
    return [closed, with_light(opened, 1.2), with_light(opened, 0.7), with_light(opened, 0.3)]


def main():
    root = HERE.parents[1]
    out = root / "assets" / "sprites" / "props"
    out.mkdir(parents=True, exist_ok=True)
    fr = frames()
    sheet(fr).save(out / "chest.png")
    print("wrote", out / "chest.png")
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([fr], path, scale=6)
        print("wrote", path)


if __name__ == "__main__":
    main()
