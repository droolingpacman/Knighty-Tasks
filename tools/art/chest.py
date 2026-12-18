"""Draws the large treasure chest that ends each run of a stage.

Run from the project root:
    python3 tools/art/chest.py [--preview out.png]

Writes assets/sprites/props/chest.png: one row of 4 frames, 40x36 each, seen
from the side like everything on the road. Frame 0 is the closed chest (oak,
iron bands, a gold lock); 1 the lid lifting with light leaking out; 2 the lid
thrown back in a burst of light over a heap of gold; 3 open, the glow settled.
"""

import sys
from pathlib import Path

from pixel import Canvas, dither, preview, sheet

W, H = 40, 36
PAL = {
    "v": "#4e2c16", "w": "#7a4a26", "W": "#a0662e", "x": "#c58a4a",   # oak, dark to lit
    "i": "#4a525e", "I": "#8a94a2", "J": "#c4ccd6",                   # iron bands
    "u": "#a07020", "y": "#e0b040", "Y": "#ffe27a",                   # gold
    "k": "#24140a",                                                    # inside
    "l": "#ffd860", "L": "#fff4b0",                                    # light
}
X0, X1 = 5, 34       # the chest's left and right edges
TOP = 19             # where the body meets the lid
BOTTOM = 33


def body(cv):
    cv.rect(X0, TOP, X1, BOTTOM, "w")
    for y in (TOP + 5, TOP + 10):                  # plank seams
        cv.rect(X0, y, X1, y, "v")
    cv.rect(X0, TOP + 1, X1, TOP + 1, "W")         # lit top edge of the front
    cv.rect(X0, BOTTOM - 1, X1, BOTTOM, "v")       # shade along the floor
    cv.rect(X0, TOP, X1, TOP, "i")                 # iron rim
    cv.rect(X0, BOTTOM, X1, BOTTOM, "i")
    for x in (X0 + 4, X1 - 4):                     # iron bands, riveted
        cv.rect(x - 1, TOP, x + 1, BOTTOM, "i")
        cv.rect(x, TOP, x, BOTTOM, "I")
        for y in (TOP + 3, TOP + 8, TOP + 12):
            cv.set(x, y, "J")
    for x in (X0, X1):                             # gold corner caps
        cv.rect(x, BOTTOM - 2, x, BOTTOM, "y")
        cv.rect(x, TOP, x, TOP + 2, "y")


def lock(cv, y0):
    mid = (X0 + X1) // 2
    cv.rect(mid - 2, y0, mid + 3, y0 + 6, "y")
    cv.rect(mid - 2, y0 + 5, mid + 3, y0 + 6, "u")
    cv.rect(mid - 2, y0, mid + 3, y0, "Y")
    cv.rect(mid, y0 + 2, mid + 1, y0 + 4, "k")      # keyhole


def closed_lid(cv, lift=0):
    """A rounded lid sitting on the body (lifted `lift` px)."""
    top = TOP - 9 - lift
    base = TOP - 1 - lift
    for y in range(top, base + 1):
        k = (y - top) / max(1, base - top)
        inset = 3 if k < 0.15 else (1 if k < 0.4 else 0)
        cv.rect(X0 + inset, y, X1 - inset, y, "w")
    cv.rect(X0 + 3, top, X1 - 3, top, "x")         # highlight along the curve
    cv.rect(X0 + 1, top + 1, X1 - 1, top + 2, "W")
    cv.rect(X0, base, X1, base, "i")               # iron rim of the lid
    cv.rect(X0, base - 1, X1, base - 1, "v")
    for x in (X0 + 4, X1 - 4):
        cv.rect(x - 1, top + 1, x + 1, base, "i")
        cv.rect(x, top + 1, x, base, "I")


def open_lid(cv):
    """The lid thrown back: its dark underside shows behind the open chest."""
    pts = [(X0 + 2, TOP - 1), (X1 - 2, TOP - 1), (X1 + 1, TOP - 12), (X0 - 1, TOP - 12)]
    cv.polygon(pts, "v")
    cv.polygon([(X0 + 4, TOP - 2), (X1 - 4, TOP - 2), (X1 - 2, TOP - 10), (X0 + 2, TOP - 10)], "k")
    cv.rect(X0 - 1, TOP - 13, X1 + 1, TOP - 12, "i")   # the lid's iron rim, now on top
    cv.rect(X0, TOP - 13, X1, TOP - 13, "I")


def gold_heap(cv):
    cv.rect(X0 + 1, TOP - 1, X1 - 1, TOP, "k")
    for x in range(X0 + 2, X1 - 1):
        h = 3 - abs(x - (X0 + X1) / 2) / 6
        for y in range(int(TOP - h), TOP + 1):
            cv.set(x, y, "y" if (x + y) % 3 else "u")
    for x, y in ((X0 + 7, TOP - 2), (X0 + 13, TOP - 3), (X0 + 19, TOP - 3), (X0 + 24, TOP - 2)):
        cv.set(x, y, "Y")


def rays(cv, strength):
    """Light fanning up out of the chest, over the dark inside and the air above."""
    mid = (X0 + X1) / 2
    for y in range(0, TOP - 1):
        for x in range(W):
            dx = (x + 0.5 - mid) / ((TOP - y) * 0.7 + 5)
            if abs(dx) < 1.0 and cv.get(x, y) in (None, "k"):
                k = (1 - abs(dx)) * (0.35 + 0.65 * y / TOP) * strength
                if dither(x, y, k):
                    cv.set(x, y, "L" if k > 0.55 else "l")


def frame(i):
    cv = Canvas(W, H, PAL)
    if i == 0:
        body(cv)
        closed_lid(cv)
        lock(cv, TOP - 3)
    elif i == 1:
        rays(cv, 0.3)
        body(cv)
        cv.rect(X0 + 1, TOP - 2, X1 - 1, TOP - 1, "L")     # light through the gap
        closed_lid(cv, lift=2)
        lock(cv, TOP - 3)
    else:
        open_lid(cv)
        rays(cv, 1.1 if i == 2 else 0.45)
        gold_heap(cv)
        body(cv)
        lock(cv, TOP + 1)
    cv.outline(skip=("l", "L"))
    return cv.image()


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "props"
    out.mkdir(parents=True, exist_ok=True)
    frames = [frame(i) for i in range(4)]
    sheet(frames).save(out / "chest.png")
    print("wrote", out / "chest.png")
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([frames], path, scale=8)
        print("wrote", path)


if __name__ == "__main__":
    main()
