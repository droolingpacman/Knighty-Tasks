"""Starfallen, a grade of gear past Wyrmforged: a sample, not in the game. Night-blue plate, a gold moon to each shoulder, a star on the chest.

`starfallen` is its icon, `suit` and `stride` the armor drawn on the body, in the shape the library's own come in. CAPE and SWORD are what
capes.py and weapon_shapes.py would need. To make it real, follow /new-grade.
"""

import numpy as np
from PIL import Image

import player
from forge import MATERIALS
from forge_draw import Sheet, outlined
from mannequin import AT


def colors(tones):
    return [tuple(int(t[i : i + 2], 16) for i in (1, 3, 5)) for t in tones.split()]


NIGHT = colors("#0c0d28 #171945 #262c70 #3f4a9e #7484d6 #c0d0ff")
CLOTH = colors("#0a0a1c #12122c #1d1f44 #2b2f60")
GOLD = colors("#5a3416 #a86c26 #e6ac4a #ffe49a")
STAR = colors("#6f8cff #b8ceff #ffffff")

# A night sky for a cape: `stars` are a few lights that stay where they are on the cloth.
CAPE = {
    "cape": ((14, 14, 42), (24, 26, 74), (38, 42, 112), (62, 72, 158)),
    "hem": (240, 190, 92),
    "long": 1.3,
    "stars": ((226, 236, 255), (130, 156, 255)),
    "collar": (32, 36, 100),
    "scarf": ((22, 24, 70), (40, 46, 122), (74, 88, 184)),
}


def sword(part, bar, disc, mirrored, hole):
    """Starfallen Evenstar: a star drawn out into a blade, a gold orbit about its heart. Its parts, made with weapon_shapes.py's own helpers."""
    return [
        part((50, 58, 140), (28, 32, 88), bar(-6.6, 4, 0.95)),
        part((240, 190, 92), (180, 116, 44), mirrored([(-9.6, 0), (-8, -1.9), (-6.4, 0)])),
        part((255, 214, 120), (206, 140, 56), disc(13.4, 0, 8.3, 28)),
        part(hole, None, disc(13.4, 0, 6.8, 28)),
        part((160, 184, 255), (92, 112, 226), mirrored([(2.4, 0), (4, -1.3), (11.2, -2), (13.4, -11.4), (15.6, -2.3), (22, -2), (37, 0)])),
        part((255, 255, 255), (214, 226, 255), mirrored([(9.4, 0), (12.6, -1.1), (13.4, -5.4), (14.2, -1.2), (22, -0.9), (32, 0)])),
    ]


def _half(draw):
    """What `draw` puts on the left half, and its mirror image a little darker, both inked round."""
    s = Sheet(32, 32, "night", rough=0)
    draw(s)
    a = np.array(s.image())
    a[:, 16:] = 0
    b = a[:, ::-1].copy()
    ramps = [np.array(MATERIALS[m].tones, int) for m in ("night", "gold")]
    c = b[..., :3].astype(int)
    for r in ramps:
        f = np.abs(c[:, :, None] - r).sum(-1)
        hit = (f.min(-1) == 0) & (b[..., 3] > 0)
        t = f.argmin(-1)
        y, x = np.mgrid[:32, :32]
        dark = hit & (t > 1) & ((t >= 4) | (x > 24))
        b[dark, :3] = r[np.maximum(t - 1, 0)][dark]
    a[:, 16:] = b[:, 16:]
    return outlined(Image.fromarray(a))


def _tassets(s):
    P = lambda q, t, m=None, **k: s.plane(q, t, m, only=False, rough=False, **k)
    P([(7.6, 21), (12, 21), (12.4, 28), (10, 30), (6.4, 27)], 2)
    P([(8, 21.6), (10, 21.6), (9.6, 27.6), (7, 26.6)], 3)
    s.line([(12.4, 22), (12.6, 29)])
    s.line([(6.6, 27), (10, 30), (12, 28.4)], 3, "gold")
    P([(13, 21), (16, 21), (16, 31), (13, 28)], 2)
    P([(14, 22), (16, 22), (16, 29), (14.4, 27)], 3)
    s.line([(13, 28), (16, 31)], 3, "gold")
    s.line([(15, 23), (15, 27)], 4)


def _chest(s):
    P = lambda q, t, m=None, **k: s.plane(q, t, m, only=False, rough=False, **k)
    P([(10, 9), (16, 9), (16, 21), (10, 21), (8.6, 16)], 2)
    P([(10, 10), (16, 10), (16, 16.6), (12, 17.4), (9.6, 15)], 3)
    P([(10.6, 10.6), (14, 10.6), (12, 13), (10.6, 13)], 4)
    s.line([(9.6, 16), (12, 18.4), (16, 18.4)])
    P([(10.6, 19), (16, 19), (16, 20), (11, 20)], 1)
    s.line([(12, 19), (14, 19.4)], 2)
    P([(8.4, 19.4), (12, 20.8), (16, 21.4), (16, 23.4), (12, 22.8), (8.4, 21.6)], 2, "gold")
    s.line([(8.6, 19.8), (12, 21), (15.8, 21.6)], 4, "gold")
    s.line([(10.4, 21.8), (10.6, 21)], 1, "gold")
    P([(13.4, 20.4), (16, 19.6), (16, 25), (14.6, 24), (13.2, 22.4)], 4, "gold")
    P([(14.6, 21.6), (16, 21), (16, 23.6), (15, 23)], 2, "star")
    P([(10.6, 4.6), (12.6, 5), (16, 6.6), (16, 10.4), (13, 9.6), (11, 8)], 3, "gold")
    s.line([(12.6, 6), (15.8, 7)], 1, "gold")
    s.line([(11.4, 8), (13, 9), (15.8, 9.6)], 5, "gold")
    P([(12.8, 6.6), (16, 7.4), (16, 9), (14, 8.6)], "ink")
    s.line([(9.4, 11), (10.4, 15)], 1)
    s.line([(13, 16.4), (13.4, 18)])


def _shoulder(s):
    P = lambda q, t, m=None, **k: s.plane(q, t, m, only=False, rough=False, **k)
    P([(6, 6), (7.6, -0.2), (9.6, 6)], 3, "star")
    s.line([(7, 2), (6.6, 5)], 5, "star")
    s.line([(8.8, 3), (9, 5)], 2, "star")
    P([(4, 6.4), (7, 4.4), (10, 5.6), (11.4, 9), (10, 13), (6, 13.4), (3.4, 10)], 1)
    P([(4.4, 7), (7, 5), (10, 6), (10.4, 9), (8, 11.6), (4.6, 10)], 2)
    P([(4.6, 7), (7, 5.2), (9, 6), (8.4, 8.6), (5.4, 9.4)], 3)
    P([(5, 7), (7, 5.8), (7.4, 7.4), (5.8, 8.4)], 5)
    s.line([(9.6, 7), (10.8, 9.4), (9.6, 12)], 1)
    P(
        [(3.2, 0.6), (0.8, 4.6), (0.6, 9.6), (3, 13.8), (7, 15.4), (10.4, 14), (11.8, 10.4), (10, 12), (7.4, 12.6), (4.4, 10.6), (3, 7), (3, 3.6)],
        3,
        "gold",
    )
    s.line([(3, 1), (1.4, 5), (1.2, 9)], 5, "gold")
    s.line([(1.6, 10.4), (3.6, 13), (6, 14)], 4, "gold")
    s.line([(4, 14), (7, 15), (10, 13.6)], 1, "gold")
    s.line([(3.2, 8.4), (4.6, 11), (7.4, 12.2), (10.4, 11.6)], 2, "gold")


def _star(im):
    """The star on his chest, and its light on the plate round it."""
    a = np.array(im)
    rows = ["...tt...", "...ww...", "..tWWt..", "wwWWWWww", "..tWWt..", "...ww...", "...tt..."]
    st = MATERIALS["star"].tones
    key = {"s": st[1], "t": st[2], "w": st[4], "W": (255, 255, 255)}
    night = np.array(MATERIALS["night"].tones, int)
    out = a.copy()
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch in key:
                out[12 + j, 12 + i] = (*key[ch], 255)
    # its light on the plate round it
    lit = (out != a).any(-1)
    p = np.pad(lit, 1)
    near = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~lit
    for y, x in np.argwhere(near):
        f = np.abs(night - a[y, x, :3].astype(int)).sum(-1)
        if f.min() == 0:
            out[y, x, :3] = night[min(5, f.argmin() + 1)]
    return Image.fromarray(out)


# Nicks and pits, not the same on his two sides: where, and how many tones up or down.
WEAR = (
    ((3, 9), -1), ((2, 6), -2), ((6, 14), -1), ((9, 15), -1), ((29, 8), -1), ((25, 14), -1), ((28, 11), -2), ((9, 9), -1), ((5, 11), 1), ((24, 9), -1),
    ((26, 7), 1), ((11, 14), -1), ((19, 12), -1), ((21, 15), 1), ((12, 18), 1), ((19, 19), -1), ((9, 25), -1), ((11, 27), -1), ((8, 24), 1), ((15, 26), -1),
    ((17, 28), -1), ((21, 25), -1), ((23, 24), 1), ((22, 27), -1), ((13, 21), -1), ((20, 22), -1), ((22, 21), -2),
)


def _worn(im):
    a = np.array(im)
    for (x, y), by in WEAR:
        for m in ("night", "gold"):
            tones = [tuple(int(v) for v in t) for t in MATERIALS[m].tones]
            c = tuple(int(v) for v in a[y, x, :3])
            if a[y, x, 3] and c in tones[1:]:
                a[y, x, :3] = tones[min(len(tones) - 1, max(1, tones.index(c) + by))]
    return Image.fromarray(a)


def starfallen():
    """Its icon: a gold moon to each shoulder with a planet in it, a star between them."""
    im = _half(_tassets)
    im.alpha_composite(_half(_chest))
    im.alpha_composite(_half(_shoulder))
    return _worn(_star(im))


def plated(region, tones, light=(-0.55, -0.75), bias=0.0):
    """Tones over a region as if it were puffed up: bright to the upper left, dark to the lower right."""
    out = {}
    region = set(region)
    if not region:
        return out
    xs = [x for x, _ in region]
    ys = [y for _, y in region]
    cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
    rx = max(1.5, (max(xs) - min(xs) + 1) / 2)
    ry = max(1.5, (max(ys) - min(ys) + 1) / 2)
    for x, y in region:
        nx, ny = (x - cx) / rx, (y - cy) / ry
        k = 0.42 + 0.5 * (nx * light[0] + ny * light[1]) + bias
        out[(x, y)] = tones[min(len(tones) - 1, max(0, int(k * len(tones))))]
    return out


def _plates():
    w = player.Wardrobe()
    out = dict(w.plain)

    def of(p):
        return {q for q, r in w.mine.items() if r == p}

    out.update(plated(of("torso"), NIGHT, bias=0.02))
    arm = of("arm_near")
    upper = {q for q in arm if q[1] < 40}
    fore = arm - upper
    out.update(plated(upper, NIGHT))
    out.update(plated(fore, NIGHT, bias=-0.04))
    out.update(plated(of("arm_far"), NIGHT, bias=-0.18))
    for g in ("glove_near", "glove_far"):
        out.update(plated(of(g), CLOTH, bias=0.12))
    for l, b in (("leg_near", 0.0), ("leg_far", -0.16)):
        out.update(plated(of(l), CLOTH, bias=0.1 + b))
    for l, b in (("boot_near", 0.05), ("boot_far", -0.1)):
        out.update(plated(of(l), NIGHT, bias=b))
    return w, out


def put(out, rows, at, key):
    """A few pixels by hand, from letters."""
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in key:
                out[(at[0] + i, at[1] + j)] = key[ch]


def _finished(w, out):
    K = {
        "k": (0, 0, 0),
        "a": GOLD[0],
        "b": GOLD[1],
        "c": GOLD[2],
        "d": GOLD[3],
        "0": NIGHT[0],
        "1": NIGHT[1],
        "2": NIGHT[2],
        "3": NIGHT[3],
        "4": NIGHT[4],
        "5": NIGHT[5],
        "s": STAR[0],
        "t": STAR[1],
        "w": STAR[2],
    }
    # star on his chest (torso about x33-39, y40-47)
    put(out, ["..t..", ".sws.", "twwwt", ".sws.", "..t.."], (35, 41), K)
    # belt
    put(out, ["bcdcb"], (35, 47), K)
    # knee guards: gold-rimmed caps
    put(out, ["bcdc.", "2453b", "1342b", ".aba."], (27, 49), K)
    put(out, ["cdc", "243", "a2b"], (39, 49), K)
    # boot tops
    put(out, ["bccb"], (25, 55), K)
    # the icon's own shoulder: the moon with a planet in it, over his
    s = Sheet(20, 22, "night", rough=0)
    s.move = (3, 3)
    _shoulder(s)
    im = outlined(s.image())
    for x in range(im.width):
        for y in range(im.height):
            r, g, b, a = im.getpixel((x, y))
            if a and (x + 17, y + 23) not in w.face:
                out[(x + 17, y + 23)] = (0, 0, 0) if max(r, g, b) < 14 else (r, g, b)
    return out


def _picture(out):
    im = Image.new("RGBA", (48, 48))
    for (x, y), c in out.items():
        if 0 <= x - AT[0] < 48 and 0 <= y - AT[1] < 48:
            im.putpixel((x - AT[0], y - AT[1]), tuple(c) + (255,))
    return im


def suit():
    """The armor on him, standing."""
    return _picture(_finished(*_plates()))


def stride():
    """His chest in mid-stride."""
    w = player.Wardrobe()
    pose = w.poses[player.STRIDE]
    t = set(pose.of["torso"])
    on = plated({q for q in t if pose.part[q] == "torso"}, NIGHT, bias=0.02)
    xs = [x for x, _ in on]
    ys = [y for _, y in on]
    K = {"s": STAR[0], "t": STAR[1], "w": STAR[2]}
    cx, cy = round((min(xs) + max(xs)) / 2) + 2, round((min(ys) + max(ys)) / 2) - 1
    star = {}
    put(star, ["..t..", ".sws.", "twwwt", ".sws.", "..t.."], (cx - 2, cy - 2), K)
    on.update({q: c for q, c in star.items() if q in on})
    low = {x: max(y for a, y in on if a == x) for x in xs}
    for x, y in low.items():
        if y == max(ys):
            on[(x, y)] = GOLD[1 + (x + 1) % 3]
    return _picture(on)
