"""Builds the sheet of the large treasure chest that ends each run of a stage.

Run from the project root:
    python3 tools/art/chest.py [--preview out.png]

The chest itself is drawn by PixelLab (props.json, through pixellab.py): a closed and an open
state, kept in tools/art/pixellab/chest/. It stands at a slight three-quarter angle with its front
and lock turned to the left, toward the knight coming up the road. This script adds the light and
writes assets/sprites/props/chest.png: one row of 4 frames, 64x72 each. Frame 0 is closed; 1 the
lid thrown back in a burst of light; 2 the light fading; 3 open, a soft glow over the gold.
PixelLab drew it looking slightly down, so its base is a V; the closed chest is sunk until its front left
corner rests on the knight's line (row 57), the nearer base sitting on the cobbles, with a shadow under it.
The open chest's base is flatter, so its frames are lined up with the closed one by the base's lowest
corner: the body stays put when the lid opens.

It also writes assets/sprites/icons/lap_chest.png, the small chest at the end of the stage bar's row of waves,
drawn here pixel by pixel: 2 frames of 15x12, closed and open.
"""

import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, dither, hex_rgba, preview, sheet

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


LINE = 57       # the row the knight's feet stand on, in the sheet's frames
FH = 72         # frames are taller than PixelLab's 64 px, so the base can sink into the road


def bottom(im, x):
    ys = [y for y in range(im.height) if im.getpixel((x, y))[3] > 0]
    return max(ys) if ys else None


def columns(im):
    return [x for x in range(im.width) if bottom(im, x) is not None]


def lowest(im):
    """The row of the base's nearest corner, the lowest point of the chest."""
    return max(bottom(im, x) for x in columns(im))


def grounded(im, drop):
    """The chest moved down `drop` rows into the road, with a shadow filling in under its base."""
    cols = columns(im)
    out = Image.new("RGBA", (im.width, FH))
    sh = out.load()
    base = {x: bottom(im, x) + drop for x in cols}
    cx = (cols[0] + cols[-1]) / 2
    rx = (cols[-1] - cols[0]) / 2 + 2
    for x in range(im.width):
        for y in range(FH):
            u = (x + 0.5 - cx) / rx
            if abs(u) >= 1:
                continue
            b = base.get(min(max(x, cols[0]), cols[-1]))
            if LINE - 1 <= y <= b + 2 - 2 * abs(u) ** 2:
                sh[x, y] = (8, 6, 10, 120)
    out.alpha_composite(im, (0, drop))
    return out


def frames():
    """The closed chest sinks until its front left corner (the one the knight walks up to) rests on his
    line, so the nearer part of its base sits on the cobbles. The open chest's base is flatter, so it
    is lined up with the closed one by the base's nearest corner instead: the body stays put as the lid
    flies open."""
    closed = Image.open(RAW / "closed.png").convert("RGBA")
    opened = Image.open(RAW / "open.png").convert("RGBA")
    drop = LINE - min(bottom(closed, x) for x in columns(closed)[:4])
    open_drop = lowest(closed) + drop - lowest(opened)
    return [grounded(closed, drop)] + [grounded(with_light(opened, k), open_drop) for k in (1.2, 0.7, 0.3)]


SMALL_COLORS = {"O": "#1a1218", "d": "#4a2c1e", "w": "#7a4a2a", "l": "#a06a3a", "g": "#d8a83c", "G": "#ffe58a", "k": "#2a1a14"}
SMALL = {
    "closed": [
        "...............",
        "...............",
        "..OOOOOOOOOOO..",
        ".OlgllllllgllO.",
        ".OwgwwwwwwgwwO.",
        ".OwgwwwwwwgwwO.",
        ".OggggGGgggggO.",
        ".OdgdwGkwdgddO.",
        ".OwgwwggwwgwwO.",
        ".OwgwwwwwwgwwO.",
        ".OdgddddddgddO.",
        "..OOOOOOOOOOO..",
    ],
    "open": [
        "..OOOOOOOOOOO..",
        ".OlgllllllgllO.",
        ".OwgwwwwwwgwwO.",
        ".OkkkkkkkkkkkO.",
        ".OkGgGGgGGgGkO.",
        ".OGGgGGGgGGgGO.",
        ".OggggGGgggggO.",
        ".OdgdwGkwdgddO.",
        ".OwgwwggwwgwwO.",
        ".OwgwwwwwwgwwO.",
        ".OdgddddddgddO.",
        "..OOOOOOOOOOO..",
    ],
}


def small():
    out = []
    for rows in SMALL.values():
        c = Canvas(15, 12, SMALL_COLORS)
        c.blit(rows, 0, 0)
        out.append(c.image())
    return out


def main():
    root = HERE.parents[1]
    out = root / "assets" / "sprites" / "props"
    out.mkdir(parents=True, exist_ok=True)
    fr = frames()
    sheet(fr).save(out / "chest.png")
    icon = root / "assets" / "sprites" / "icons" / "lap_chest.png"
    sheet(small()).save(icon)
    print("wrote", out / "chest.png", "and", icon)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([fr], path, scale=6)
        print("wrote", path)


if __name__ == "__main__":
    main()
