"""Builds Alistair, the owl at the camp, and its perch from PixelLab's drawings (images.json, "owl"). docs/ALISTAIR.md

Run from the project root:
    python3 tools/art/owl.py [--outfits out.png]

--outfits draws a sheet to compare its outfits with the original instead: sitting, glad, and flying.

Writes to assets/sprites/owl/:
    alistair.png              64x64 frames, a row each (Owl.ANIMS): idle (16: breathing, a blink), tilt (9: the head to one side and
                              back), happy (9: eyes closed, feathers fluffed), wings (9: opened wide; backwards it's a landing), all
                              sitting with the feet on row 55, facing left; and flap (8, flying right)
    alistair_<outfit>.png     the same sheet for each of its outfits in images.json
    perch.png, perch_snow.png where it sits: a post with a branch across it, standing in the grass
"""

import colorsys
import json
import random
import sys
from pathlib import Path

from PIL import Image

from camp import SHADE, SNOW_SHADE, Layer, pool, rooted, snowed

HERE = Path(__file__).resolve().parent
RAW = HERE / "pixellab" / "owl"
OUT = HERE.parents[1] / "assets" / "sprites" / "owl"
ROWS = {"idle": 16, "tilt": 9, "happy": 9, "wings": 9, "flap": 8}
SIDE = 64
POST = (0, 6, 48, 59)     # The perch in its drawing, without the strip of ground...
FOOT = (13, 35)           # ...the columns its roots stand in...
SHORTER = (26, 10)        # ...and the rows cut out of the post, from this one: it was too tall beside the tent.


def toned(im):
    """The flying frames came out redder than the sitting ones: brings their browns in line."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and h < .12 and s > .3:
                r, g, b = colorsys.hsv_to_rgb(min(.12, h + .012), s * .92, v * .93)
                px[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
    return im


def outfits():
    return list(json.loads((HERE / "images.json").read_text())["owl"]["outfits"])


def alistair(folder=RAW):
    out = Image.new("RGBA", (SIDE * max(ROWS.values()), SIDE * len(ROWS)))
    for row, (anim, count) in enumerate(ROWS.items()):
        for i in range(count):
            frame = Image.open(folder / anim / ("%02d.png" % i)).convert("RGBA")
            out.paste(toned(frame) if anim == "flap" else frame, (i * SIDE, row * SIDE))
    return out


def compare(path):
    """The original and each outfit side by side at 4x: sitting, glad, wings open and flying."""
    sheets = [alistair()] + [alistair(RAW / "outfits" / o) for o in outfits()]
    shown = [(0, 0), (2, 6), (3, 8), (4, 3)]  # Row and frame.
    out = Image.new("RGBA", (256 * len(sheets), 256 * len(shown)), (60, 55, 70, 255))
    for i, im in enumerate(sheets):
        for j, (row, frame) in enumerate(shown):
            cell = im.crop((frame * SIDE, row * SIDE, (frame + 1) * SIDE, (row + 1) * SIDE))
            out.alpha_composite(cell.resize((256, 256), Image.NEAREST), (i * 256, j * 256))
    out.save(path)


def post():
    """The bare perch: its ground trimmed off, the post shortened and its grey wood warmed."""
    im = Image.open(RAW / "perch.png").convert("RGBA").crop(POST)
    px = im.load()
    for y in range(im.height - 5, im.height):
        for x in range(im.width):
            if not FOOT[0] <= x <= FOOT[1]:
                px[x, y] = (0, 0, 0, 0)
    at, rows = SHORTER
    out = Image.new("RGBA", (im.width, im.height - rows))
    out.paste(im.crop((0, 0, im.width, at)), (0, 0))
    out.paste(im.crop((0, at + rows, im.width, im.height)), (0, at))
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, round(r * 1.05)), round(g * .86), round(b * .72), a)
    return out


def main():
    if "--outfits" in sys.argv:
        return compare(sys.argv[sys.argv.index("--outfits") + 1])
    OUT.mkdir(parents=True, exist_ok=True)
    alistair().save(OUT / "alistair.png")
    for outfit in outfits():
        if all((RAW / "outfits" / outfit / anim).is_dir() for anim in ROWS):
            alistair(RAW / "outfits" / outfit).save(OUT / ("alistair_%s.png" % outfit))
        else:
            print("skipped outfit", outfit, "(not animated yet)")
    for snow in (False, True):
        im = snowed(post(), True) if snow else post()
        layer = Layer(0, im.height + 6, im.width, 0)
        pool(layer, im.width // 2, im.height - 2, 13, 3, SNOW_SHADE if snow else SHADE)
        rooted(layer, random.Random(5), im, 0, im.height, snow, shadow=False)
        layer.im.save(OUT / ("perch%s.png" % ("_snow" if snow else "")))
    print("wrote Alistair to", OUT)


if __name__ == "__main__":
    main()
