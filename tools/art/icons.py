"""Draws the resource icons (32x32) earned from each task category.

Run from the project root:
    python3 tools/art/icons.py [--preview out.png]

Writes to assets/sprites/icons/:
    heart.png    Care      (pets, family)
    ingot.png    Chores (iron ingots, used to enhance gear)
    coin.png     Gold coins dropped by enemies
    exp.png      EXP orbs dropped by enemies (a violet glow, like the EXP bar)
    scroll.png   Work / productivity
    crystal.png  Health
    star.png     Personal
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, preview

SIZE = 32

PALETTE = {
    "h": "#b3242a", "H": "#e0484a", "j": "#6e1418", "w": "#ffd6d0",   # heart
    "g": "#7d8794", "G": "#b4bfcc", "y": "#4a525e", "Y": "#eef4ff",   # iron ingot
    "o": "#e0b040", "U": "#ffe27a", "u": "#a07020", "v": "#6a4a14",   # gold coin
    "p": "#d8c9a3", "P": "#f0e4c4", "q": "#a89670", "r": "#8e1b1b", "i": "#4a3a2a",  # scroll
    "k": "#2aa8c0", "K": "#7fe6f2", "l": "#16707f", "L": "#e6fdff",   # crystal
    "s": "#d9b84a", "S": "#ffe98a", "t": "#9a7a24",                    # star
    "e": "#7a5ce0", "E": "#b8a4ff", "f": "#4a3290", "F": "#f2eeff",   # EXP orb
}


def heart():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for y in range(SIZE):
        for x in range(SIZE):
            # Classic implicit heart curve, scaled to the icon.
            u, v = (x + 0.5 - 16) / 11.5, -(y + 0.5 - 17.5) / 11.5
            if (u * u + v * v - 1) ** 3 - u * u * v ** 3 <= 0:
                cv.set(x, y, "h")
    cv.recolor_where(lambda x, y, k: "j" if (x + y > 36 and k == "h") else None)  # shadow lower-right
    cv.recolor_where(lambda x, y, k: "H" if ((x - 10) ** 2 + (y - 10) ** 2 < 14 and k == "h") else None)
    cv.rect(9, 8, 10, 9, "w")
    cv.outline()
    return cv.image()


def ingot():
    cv = Canvas(SIZE, SIZE, PALETTE)

    def bar(x, y):
        # Trapezoid ingot seen from the front: top face, front face.
        cv.polygon([(x + 3, y), (x + 11, y), (x + 14, y + 3), (x, y + 3)], "G")
        cv.rect(x, y + 3, x + 13, y + 8, "g")
        cv.rect(x, y + 8, x + 13, y + 8, "y")
        cv.rect(x + 13, y + 3, x + 13, y + 8, "y")
        cv.line((x + 3, y + 5), (x + 6, y + 5), "Y")

    bar(1, 19)
    bar(17, 19)
    bar(9, 10)
    cv.set(26, 8, "Y"); cv.set(25, 9, "Y"); cv.set(27, 9, "Y"); cv.set(26, 10, "Y")  # sparkle
    cv.outline(skip=("Y",))
    return cv.image()


def coin():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.circle(16, 16, 12, "u")                 # rim
    cv.circle(15.5, 15.5, 10, "o")             # face
    cv.circle(13, 12, 4, "U")                  # shine
    cv.line((16, 10), (21, 16), "v")           # embossed diamond mark
    cv.line((21, 16), (16, 22), "v")
    cv.line((16, 22), (11, 16), "v")
    cv.line((11, 16), (16, 10), "v")
    cv.recolor_where(lambda x, y, k: "u" if k == "o" and x + y > 38 else None)  # lower-right shade
    cv.outline()
    return cv.image()


def exp_orb():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.circle(16, 16, 10, "f")                 # dark rim
    cv.circle(15.5, 15.5, 8.5, "e")            # glow
    cv.circle(13.5, 13, 5, "E")                # inner light, up-left
    cv.rect(11, 10, 13, 11, "F")               # highlight
    cv.recolor_where(lambda x, y, k: "f" if k == "e" and x + y > 39 else None)
    for x, y in ((5, 6), (26, 5), (27, 25)):   # sparkles
        cv.set(x, y, "F"); cv.set(x - 1, y, "E"); cv.set(x + 1, y, "E"); cv.set(x, y - 1, "E"); cv.set(x, y + 1, "E")
    cv.outline(skip=("F", "E"))
    return cv.image()


def scroll():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(7, 7, 24, 24, "p")                   # paper
    cv.rect(7, 7, 8, 24, "P")
    for y in (11, 14, 17, 20):                   # writing
        cv.line((11, y), (21 - (y == 20) * 4, y), "i")
    cv.rect(4, 4, 27, 7, "q")                    # top roll
    cv.rect(4, 4, 27, 4, "P")
    cv.rect(4, 24, 27, 27, "q")                  # bottom roll
    cv.rect(4, 24, 27, 24, "P")
    cv.circle(20, 23, 3, "r")                    # wax seal
    cv.set(19, 22, "H")
    cv.outline()
    return cv.image()


def crystal():
    cv = Canvas(SIZE, SIZE, PALETTE)
    top, mid, bot = (16, 2), 11, (16, 29)
    left, right = (6, mid), (26, mid)
    cv.polygon([top, right, bot, left], "k")
    cv.polygon([top, (16, mid), bot, left], "K")          # lit left facet
    cv.polygon([top, (21, mid), (16, mid)], "L")           # bright top facet
    cv.polygon([(16, mid), right, bot], "l")               # dark right facet
    cv.line(left, right, "L")                              # girdle line
    cv.set(4, 20, "L"); cv.set(27, 24, "L"); cv.set(28, 5, "L")  # sparkles
    cv.outline(skip=("L",))
    return cv.image()


def star():
    cv = Canvas(SIZE, SIZE, PALETTE)
    pts = []
    for n in range(10):
        a = -math.pi / 2 + n * math.pi / 5
        r = 14 if n % 2 == 0 else 6
        pts.append((16 + r * math.cos(a), 17 + r * math.sin(a)))
    cv.polygon(pts, "s")
    cv.polygon([pts[0], (16, 17), pts[9]], "S")   # lit facets toward upper-left
    cv.polygon([pts[8], (16, 17), pts[9]], "S")
    cv.polygon([pts[4], (16, 17), pts[5]], "t")   # shadow at bottom
    cv.polygon([pts[5], (16, 17), pts[6]], "t")
    cv.outline()
    return cv.image()


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons"
    out.mkdir(parents=True, exist_ok=True)
    icons = {"heart": heart(), "ingot": ingot(), "scroll": scroll(), "crystal": crystal(), "star": star(),
             "coin": coin(), "exp": exp_orb()}
    for name, img in icons.items():
        img.save(out / f"{name}.png")
    print("wrote", ", ".join(icons), "to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([list(icons.values())], path, scale=8)
        print("wrote", path)


if __name__ == "__main__":
    main()
