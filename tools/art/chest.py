"""Draws the large treasure chest that ends each run of a stage.

Run from the project root:
    python3 tools/art/chest.py [--preview out.png]

Writes assets/sprites/props/chest.png: one row of 4 frames, 44x44 each. The
chest stands at an angle, its front (with the lock) turned toward the knight
coming from the left and its right end going back into the scene, so he walks
up to its front. It is modelled as a box with a rounded lid and projected at
three-quarters, so the open lid swings back on its real hinge.

Frame 0 is closed (oak, iron bands, a gold lock); 1 the lid lifting with light
leaking out; 2 the lid thrown back in a burst of light over a heap of gold;
3 open, the glow settled.
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, dither, preview, sheet

FW, FH = 44, 44
PAL = {
    "v": "#3e2210", "s": "#613819", "w": "#7a4a26", "W": "#a0662e", "x": "#c58a4a",   # oak, dark to lit
    "i": "#4a525e", "I": "#8a94a2", "J": "#c4ccd6",                                  # iron
    "u": "#a07020", "y": "#e0b040", "Y": "#ffe27a",                                  # gold
    "k": "#24140a",                                                                   # inside
    "l": "#ffd860", "L": "#fff4b0",                                                   # light
}

# The box, in art pixels: W along the front, D from front to back, H the body's height.
W, D, H = 24, 12, 12
R = D / 2              # the lid is a half cylinder over the depth
TURN = math.radians(30)  # the chest is turned this far so its front faces the knight on the left
KY = 0.55              # how far one pixel of depth into the scene goes up on screen
OX = 3                 # screen column of the front's left end
OY = 41 - W * math.sin(TURN) * KY  # screen row of the front's left end: its right end, nearest us, is on row 41
BANDS = (3.5, W - 3.5)  # iron bands across the front and over the lid


def P(x, y, z):
    """Screen position of a point on the chest (x along the front, y up, z back), turned by TURN."""
    u = x * math.cos(TURN) + z * math.sin(TURN)
    depth = -x * math.sin(TURN) + z * math.cos(TURN)
    return (OX + u, OY - y - depth * KY)


def quad(cv, a, b, c, d, col):
    cv.polygon([P(*a), P(*b), P(*c), P(*d)], col)


def lid_point(x, t, open_angle):
    """A point on the lid's curved top: t = 0 at its front edge, pi at its back (the hinge)."""
    y, z = R * math.sin(t), R - R * math.cos(t)      # relative to the lid's front bottom edge
    y, z = y, z - D                                    # relative to the hinge at the back
    a = open_angle
    y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
    return (x, H + y, D + z)


def lid(cv, open_angle, inside):
    """The lid at `open_angle` radians (0 closed). Open, its dark underside faces us."""
    n = 12
    ts = [math.pi * (1 - k / n) for k in range(n + 1)]   # back to front, so the front paints last
    if inside:
        ts = ts[::-1]
    for t0, t1 in zip(ts, ts[1:]):
        mid = (t0 + t1) / 2
        if inside:
            col = "k" if 0.6 < mid < math.pi - 0.4 else "s"
        else:
            col = "x" if 1.2 < mid < 2.0 else ("W" if mid > 0.7 else "w")
        quad(cv, lid_point(0, t0, open_angle), lid_point(W, t0, open_angle),
             lid_point(W, t1, open_angle), lid_point(0, t1, open_angle), col)
    # The right end of the lid: a half disc, darker, as it faces away from the light.
    cap = [P(*lid_point(W, math.pi * k / n, open_angle)) for k in range(n + 1)]
    cv.polygon(cap, "s")
    if not inside:
        for bx in BANDS:   # iron straps up over the front of the curve (the back half is out of sight)
            pts = [P(*lid_point(bx, math.pi * 0.55 * k / n, open_angle)) for k in range(n + 1)]
            for a, b in zip(pts, pts[1:]):
                cv.line(a, b, "i")
            for a, b in zip(pts, pts[1:]):
                cv.line((a[0] + 1, a[1]), (b[0] + 1, b[1]), "I")
    # Iron rim along the lid's front edge.
    cv.line(P(*lid_point(0, 0, open_angle)), P(*lid_point(W, 0, open_angle)), "i", width=1)


def body(cv):
    quad(cv, (W, 0, 0), (W, 0, D), (W, H, D), (W, H, 0), "s")      # right end, going back
    quad(cv, (0, 0, 0), (W, 0, 0), (W, H, 0), (0, H, 0), "w")      # the front
    for y in (4, 8):                                               # plank seams
        cv.line(P(0, y, 0), P(W, y, 0), "v")
        cv.line(P(W, y, 0), P(W, y, D), "v")
    cv.line(P(0, H - 1, 0), P(W, H - 1, 0), "W")                   # lit top edge of the front
    for a, b in (((0, 0, 0), (W, 0, 0)), ((W, 0, 0), (W, 0, D)),  # iron rims, bottom and top
                 ((0, H, 0), (W, H, 0)), ((W, H, 0), (W, H, D))):
        cv.line(P(*a), P(*b), "i")
    for bx in BANDS:                                               # iron bands, riveted
        bx_screen, bottom = P(bx, 0, 0)
        cv.line(P(bx - 1, 0, 0), P(bx - 1, H, 0), "i")
        cv.line(P(bx, 0, 0), P(bx, H, 0), "I")
        for y in (3, 7, 11):
            cv.set(*P(bx, y, 0), "J")
    cv.line(P(W, 0, D / 2), P(W, H, D / 2), "i")                   # a band round the right end
    for p in ((0, 0, 0), (W, 0, 0), (W, 0, D)):                    # gold corner caps
        cv.line(P(*p), P(p[0], 2, p[2]), "y")
    cv.line(P(W, H, 0), P(W, H - 2, 0), "y")
    cv.line(P(0, H, 0), P(0, H - 2, 0), "y")


def lock(cv, y_top):
    """The gold lock plate in the middle of the front, its top `y_top` above the floor."""
    x, y = P(W / 2, y_top, 0)
    x, y = round(x), round(y)
    cv.rect(x - 2, y, x + 3, y + 6, "y")
    cv.rect(x - 2, y + 5, x + 3, y + 6, "u")
    cv.rect(x - 2, y, x + 3, y, "Y")
    cv.rect(x, y + 2, x + 1, y + 4, "k")


def inside(cv):
    """The open chest seen from above: a dark well with a heap of gold."""
    quad(cv, (0, H, 0), (W, H, 0), (W, H, D), (0, H, D), "k")
    for x in range(1, W):
        for z in range(1, D):
            h = 2.6 - abs(x - W / 2) / 5 - abs(z - D / 2) / 3
            if h > 0:
                for k in range(int(h) + 1):
                    sx, sy = P(x, H + k, z)
                    cv.set(sx, sy, "y" if (x + z + k) % 3 else "u")
    for x, z in ((6, 5), (11, 4), (15, 6), (18, 4), (9, 7)):
        sx, sy = P(x, H + 2, z)
        cv.set(sx, sy, "Y")


def rays(cv, strength):
    """Light fanning up out of the open chest."""
    cx, cy = P(W / 2, H, D / 2)
    for y in range(0, int(cy)):
        for x in range(FW):
            dx = (x + 0.5 - cx) / ((cy - y) * 0.6 + 5)
            if abs(dx) < 1.0 and cv.get(x, y) in (None, "k", "s"):
                k = (1 - abs(dx)) * (0.35 + 0.65 * y / cy) * strength
                if dither(x, y, k):
                    cv.set(x, y, "L" if k > 0.55 else "l")


def frame(i):
    cv = Canvas(FW, FH, PAL)
    if i == 0:
        body(cv)
        lid(cv, 0.0, False)
        lock(cv, H + 3)
    elif i == 1:
        rays(cv, 0.3)
        body(cv)
        cv.line(P(1, H + 1, 0), P(W - 1, H + 1, 0), "L")   # light through the gap
        lid(cv, 0.25, False)
        lock(cv, H + 4)
    else:
        lid(cv, 1.95, True)
        inside(cv)
        rays(cv, 1.1 if i == 2 else 0.45)
        body(cv)
        lock(cv, H - 1)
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
