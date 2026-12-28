"""A land for the knight to cross: the Wreckers' Coast, a sample, not in the game. A drowned shore under a low moon, where a lighthouse was lit to lure ships in.

`layers` gives the five pictures a land is made of, as forge_lands.py's do, but is drawn with older and plainer tools, below; `coast` puts them together as the battle shows them, with nobody there.
To make it real, follow ART_DIRECTION.md's Biomes.
"""

import math
import random

from PIL import Image

from forge_scene import GROUND_H, GROUND_TILE_W, SCENE_W, SKY_H
from pixel import Canvas, dither

COAST = {
    "1": "#0a1118", "2": "#0e1b26", "3": "#142a36", "4": "#1f3e48", "5": "#335a5e", "6": "#527a74", "7": "#7c9a86",
    "*": "#9fb4b8", "m": "#efe6c4", "M": "#cbbf98", "~": "#1a323c", "q": "#2b4d55",
    "a": "#2a5058", "A": "#3b686c", "s": "#6f9a90", "S": "#b9cfae",  # The sea, its swell, the moon on it.
    "f": "#3a5a5c", "F": "#507474", "h": "#2f4b50", "l": "#ffd277", "L": "#fff0b8", "b": "#c7a765",
    "d": "#11181c", "D": "#2a3a3e", "e": "#19252a", "w": "#22211f", "W": "#4c463a", "r": "#6b2f2a", "R": "#8f4636", "n": "#5b6a64",
    "g": "#7fa39a", "p": "#4a4a42", "P": "#6a675a", "x": "#1b1d1c", "y": "#2d2f2b", "Y": "#383a34", "z": "#9aa58e", "k": "#25382f", "K": "#3f5a43",
}
SEA = 97  # The row the sea begins at.


def gradient(cv, keys, curve=1.6, y0=0, y1=None):
    """Dithered vertical gradient through the palette keys, top to bottom."""
    y1 = cv.h if y1 is None else y1
    n = len(keys) - 1
    for y in range(y0, y1):
        t = ((y - y0) / max(y1 - y0 - 1, 1)) ** curve * n
        i = min(int(t), n - 1)
        for x in range(cv.w):
            cv.set(x, y, keys[i + 1] if dither(x, y, t - i) else keys[i])


def scatter(cv, key, count, y0, y1, seed, x0=0, x1=None):
    rng = random.Random(seed)
    x1 = cv.w if x1 is None else x1
    for _ in range(count):
        cv.set(rng.randrange(x0, x1), rng.randrange(y0, y1), key)


def disc(cv, cx, cy, r, lit, shade=None, light=(-6, 4)):
    """A moon or sun: shade covers the side away from the light."""
    cv.circle(cx, cy, r, lit)
    if shade:
        lx, ly = light
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if cv.get(x, y) == lit and (x - cx - lx) ** 2 + (y - cy - ly) ** 2 > (r + 3) ** 2:
                    cv.set(x, y, shade)


def profile(cv, height, key, rim=None):
    """Fills each column from height(x) rows above the bottom down to the bottom."""
    for x in range(SCENE_W):
        h = int(height(x))
        if h <= 0:
            continue
        cv.line((x, cv.h - h), (x, cv.h - 1), key)
        if rim:
            cv.set(x, cv.h - h, rim)


def stripe_ground(cv, top_keys, fill, fill_dark, seed):
    """Dithered ground body under a few rows of surface."""
    for y in range(GROUND_H):
        for x in range(GROUND_TILE_W):
            cv.set(x, y, fill_dark if dither(x, y, y / GROUND_H * 0.9) else fill)
    for y, key in enumerate(top_keys):
        cv.rect(0, y, GROUND_TILE_W - 1, y, key)


def fog(palette, alpha=70, density=0.8):
    h = 30
    cv = Canvas(SCENE_W, h, palette)
    for y in range(h):
        for x in range(SCENE_W):
            # Density rises toward the bottom, with slow horizontal wisps.
            wisp = 0.5 + 0.5 * math.sin(x / 19 + y / 4) * math.sin(x / 41)
            t = (y / h) * density * wisp
            if dither(x, y, t):
                cv.set(x, y, "g")
    return cv.image(alpha={"g": alpha})


def periodic(x, k, phase=0.0):
    """sin with k whole waves across the scene, so layers tile seamlessly."""
    return math.sin(2 * math.pi * k * x / SCENE_W + phase)


def _sky():
    cv = Canvas(SCENE_W, SKY_H, COAST)
    gradient(cv, ["1", "2", "3", "4", "5", "6", "7"], curve=1.25, y1=SEA)
    scatter(cv, "*", 34, 3, 48, 21)
    mx, my = 96, 58
    disc(cv, mx, my, 17, "m", "M")
    for x0, y, long, key in ((20, 30, 84, "~"), (200, 22, 70, "~"), (62, 52, 58, "q"), (84, 64, 60, "q"), (180, 58, 96, "q"), (268, 40, 60, "~"), (130, 74, 120, "s"), (10, 80, 70, "s")):
        for i, (dx, cut) in enumerate(((0, 0), (9, 16), (22, 46))):  # Long clouds, thinning at the ends.
            if long - cut > 8:
                cv.line((x0 + dx, y + i), (x0 + dx + long - cut, y + i), key, wrap=True)
    for y in range(SEA, SKY_H):
        for x in range(SCENE_W):
            cv.set(x, y, "A" if dither(x, y, 0.75 - (y - SEA) / 34) else "a")
    rng = random.Random(4)
    for _ in range(150):  # Swell: short level strokes, longer the nearer.
        y = SEA + 1 + int(39 * rng.random() ** 1.3)
        x, long = rng.randrange(SCENE_W), 2 + (y - SEA) // 5 + rng.randrange(4)
        near = abs(x + long / 2 - mx) < 9 + (y - SEA) * 0.5  # The moon's road on the water.
        cv.line((x, y), (x + long, y), "S" if near and rng.random() < 0.75 else "s" if near else "A", wrap=True)
    for y in range(SEA + 1, SKY_H, 2):
        half = 3 + (y - SEA) * 0.28 + rng.randrange(4)
        cv.line((mx - half, y), (mx + half * rng.uniform(0.4, 1), y), "S")
    cv.line((0, SEA), (SCENE_W, SEA), "s")
    return cv


def _lighthouse(cv, x, foot):
    """On its rock, its lamp lit and its beam out over the water."""
    top = foot - 48
    for side, long in ((-1, 92), (1, 60)):
        for i in range(6, long):
            for k in range(-int(1 + i * 0.1), int(1 + i * 0.1) + 1):
                if dither(x + side * i, top - 6 + k, 0.62 * (1 - i / long)):
                    cv.set(x + side * i, top - 6 + k - int(i * 0.03), "b", wrap=True)
    for y in range(top, foot):
        half = 4.4 + (y - top) * 0.062
        band = (y - top) // 11 % 2
        for i in range(-int(half), int(half) + 1):
            cv.set(x + i, y, ("F" if i < -half * 0.2 else "f") if band else ("n" if i < -half * 0.2 else "F"), wrap=True)
    for y in (top + 14, top + 34):
        cv.rect(x - 1, y, x, y + 2, "h", wrap=True)
    cv.rect(x - 7, top - 1, x + 7, top, "h", wrap=True)
    for i in range(-7, 8, 2):
        cv.set(x + i, top - 3, "h", wrap=True)
    cv.line((x - 7, top - 4), (x + 7, top - 4), "h", wrap=True)
    cv.rect(x - 3, top - 9, x + 3, top - 2, "l", wrap=True)
    cv.rect(x - 1, top - 8, x + 1, top - 3, "L", wrap=True)
    for i in (-4, 4):
        cv.line((x + i, top - 9), (x + i, top - 2), "h", wrap=True)
    cv.polygon([(x - 6, top - 9), (x, top - 16), (x + 7, top - 9)], "h", wrap=True)
    cv.line((x, top - 19), (x, top - 15), "h", wrap=True)


def _ship(cv, x, y, size, key, rim, lean=0.0):
    """A ship gone down by the stern: her hull aslant, two masts, what's left of her sails."""
    def at(a, b):
        return x + (a * math.cos(lean) - b * math.sin(lean)) * size, y + (a * math.sin(lean) + b * math.cos(lean)) * size
    cv.polygon([at(-22, -9), (at(-16, 4)), at(16, 6), at(20, -7), at(15, -5), at(-14, -4)], key, wrap=True)
    cv.line(at(-22, -9), at(-14, -4), rim, wrap=True)
    cv.line(at(-14, -4), at(15, -5), rim, wrap=True)
    cv.line(at(-22, -9), at(-32, -14), key, wrap=True)
    for mx, tall, yards in ((-7, 36, ((-26, 9), (-16, 11))), (7, 25, ((-17, 8),))):
        cv.line(at(mx, -4), at(mx, -tall), key, width=2 if size > 0.9 else 1, wrap=True)
        for h, half in yards:
            cv.line(at(mx - half, h), at(mx + half, h), key, wrap=True)
            for i in range(-half, half + 1):  # Rags of sail under each yard.
                drop = 7 * abs(math.sin(i * 0.9 + mx)) * (0.4 if i > 2 else 1)
                if (i + mx) % 7 < 5:
                    cv.line(at(mx + i, h), at(mx + i, h + drop), rim if i < -half * 0.4 else key, wrap=True)
        cv.line(at(mx, -tall), at(mx - 14, -5), key, wrap=True)


def _far():
    cv = Canvas(SCENE_W, SKY_H, COAST)
    def cliff(x):
        d = min((x - 214) % SCENE_W, (214 - x) % SCENE_W)
        head = 34 * max(0, 1 - (d / 52) ** 2.6)
        return head + (3 * periodic(x, 9) + 2 * periodic(x, 23, 1) if head > 2 else 0)
    base = SKY_H - 24
    for x in range(SCENE_W):  # The headland, with its strata.
        h = cliff(x)
        if h > 1:
            for y in range(int(base - h), base + 4):
                ledge = (y + int(2 * periodic(x, 6))) % 9 == 0
                cv.set(x, y, "F" if y < base - h + 2 or ledge and dither(x, y, 0.6) else "f")
            cv.line((x, base + 4), (x, base + 4), "S" if x % 7 < 4 else "s")
    _lighthouse(cv, 214, int(base - cliff(214)) + 1)
    _ship(cv, 143, base - 1, 0.92, "h", "F", -0.16)
    cv.line((118, base + 4), (166, base + 4), "s")
    for x, w, h in ((34, 8, 17), (46, 4, 8), (290, 6, 12), (298, 9, 22), (309, 4, 9)):  # Sea stacks.
        cv.polygon([(x - w, base + 3), (x - w * 0.5, base - h * 0.8), (x + w * 0.1, base - h), (x + w * 0.7, base - h * 0.5), (x + w, base + 3)], "f", wrap=True)
        cv.line((x - w * 0.5, base - h * 0.8), (x + w * 0.1, base - h), "F", wrap=True)
        cv.line((x - w - 2, base + 3), (x + w + 2, base + 3), "S", wrap=True)
    for x, y in ((70, 44), (81, 39), (92, 46), (160, 34), (168, 38), (262, 52)):  # Gulls.
        cv.line((x - 3, y - 1), (x, y), "h")
        cv.line((x, y), (x + 3, y - 2), "h")
    return cv


def _mid():
    cv = Canvas(SCENE_W, SKY_H, COAST)
    rng = random.Random(12)
    foot = SKY_H - 1
    for i, x in enumerate((26, 37, 48, 59, 70, 80, 89)):  # The ribs of a great hull, half sunk in the sand.
        tall = (30, 42, 49, 51, 47, 38, 24)[i]
        for side, key in ((1, "e"), (-1, "d")):
            for t in range(tall + 1):
                k = t / tall
                bow = 9 * math.sin(k * math.pi * 0.62)
                px = x + side * (4 + bow) - k * 4
                if side > 0 and i in (2, 5) and k > 0.62:
                    continue
                cv.rect(px, foot - t, px + (2 if k < 0.7 else 1), foot - t, key, wrap=True)
                if side < 0:
                    cv.set(px, foot - t, "D", wrap=True)
    cv.polygon([(14, foot), (16, foot - 7), (98, foot - 4), (104, foot)], "d", wrap=True)
    cv.line((16, foot - 7), (98, foot - 4), "W", wrap=True)
    for x, tall, tilt in ((132, 27, 1), (143, 22, 0), (154, 30, -1), (165, 19, 1)):  # What's left of a pier.
        cv.line((x, foot), (x + tilt, foot - tall), "d", width=3, wrap=True)
        cv.line((x - 1, foot), (x + tilt - 1, foot - tall), "D", wrap=True)
        cv.rect(x - 2, foot - 10, x + 2, foot - 9, "p", wrap=True)
    cv.polygon([(126, foot - 19), (160, foot - 17), (160, foot - 14), (126, foot - 16)], "w", wrap=True)
    cv.line((126, foot - 19), (160, foot - 17), "W", wrap=True)
    cv.line((154, foot - 30), (160, foot - 30), "D", wrap=True)  # A wreckers' lantern still hung on it.
    cv.line((160, foot - 30), (160, foot - 28), "D", wrap=True)
    cv.rect(158, foot - 27, 162, foot - 22, "d", wrap=True)
    cv.rect(159, foot - 26, 161, foot - 23, "l", wrap=True)
    cv.set(160, foot - 25, "L", wrap=True)
    for y in range(foot - 36, foot - 13):
        for x in range(149, 172):
            if cv.get(x, y) is None and dither(x, y, 0.42 - math.hypot(x - 160, y - (foot - 24.5)) / 26):
                cv.set(x, y, "b", wrap=True)
    lean = math.radians(17)  # A great anchor, leaning, its foot in the sand.
    at = lambda a, b: (214 + a * math.cos(lean) - b * math.sin(lean), foot - 3 + a * math.sin(lean) + b * math.cos(lean))
    for key, off, wide in (("d", 0, 4), ("D", -2, 1)):
        cv.line(at(off, 0), at(off, -34), key, width=wide, wrap=True)
        cv.line(at(-10, -28 + off / 2), at(10, -28 + off / 2), key, width=min(wide, 3), wrap=True)
        for t in range(-60, 61, 4):
            cv.line(at(19 * math.sin(math.radians(t)) + off * (t < 0), 19 * math.cos(math.radians(t)) - 19 + off / 2), at(19 * math.sin(math.radians(t)) + off * (t < 0), 19 * math.cos(math.radians(t)) - 18), key, width=min(wide, 3), wrap=True)
    for side in (-1, 1):
        cv.polygon([at(side * 21, -17), at(side * 10, -11), at(side * 19, -4)], "d", wrap=True)
    for t in range(0, 360, 15):
        x, y = at(4.4 * math.cos(math.radians(t)), -39 + 4.4 * math.sin(math.radians(t)))
        cv.rect(x, y, x + 1, y + 1, "d", wrap=True)
    for x, w, h in ((262, 12, 9), (276, 9, 14), (289, 13, 8), (191, 8, 6), (116, 8, 6)):  # Boulders with weed on them.
        cv.polygon([(x - w, foot + 1), (x - w * 0.7, foot - h * 0.7), (x - w * 0.1, foot - h), (x + w * 0.6, foot - h * 0.7), (x + w, foot + 1)], "d", wrap=True)
        cv.line((x - w * 0.7, foot - h * 0.7), (x - w * 0.1, foot - h), "K", wrap=True)
        for i in range(int(w)):
            cv.line((x - w * 0.6 + i, foot - h * 0.7), (x - w * 0.6 + i, foot - h * 0.7 + rng.randrange(1, 4)), "k", wrap=True)
    for x in range(SCENE_W):  # The bank of shingle they stand in.
        h = 3 + 1.6 * periodic(x, 11) + 1.2 * periodic(x, 29, 2)
        cv.line((x, foot - max(1, h)), (x, foot), "d")
        if x % 5 < 2:
            cv.set(x, foot - max(1, h), "D")
    for x in (8, 108, 120, 180, 204, 246, 304):  # Marram grass.
        for dx in (-3, -1, 1, 3):
            cv.line((x + dx * 0.4, foot), (x + dx * 1.6, foot - rng.randint(7, 13)), "k" if dx % 3 else "K", wrap=True)
    return cv


def _ground():
    cv = Canvas(GROUND_TILE_W, GROUND_H, COAST)
    stripe_ground(cv, ["z", "P", "p", "x"], "Y", "x", 9)
    rng = random.Random(15)
    for _ in range(16):  # Pebbles, lit on top.
        x, y, w = rng.randrange(GROUND_TILE_W), rng.randrange(6, GROUND_H - 2), rng.randint(2, 4)
        cv.rect(x, y, x + w - 1, y, "P", wrap=True)
        cv.rect(x, y + 1, x + w - 1, y + 1, "y", wrap=True)
    for x, y in ((12, 11), (44, 19), (27, 29)):  # Puddles the tide left.
        cv.rect(x, y, x + 9, y, "a", wrap=True)
        cv.rect(x - 2, y + 1, x + 11, y + 1, "A", wrap=True)
        cv.rect(x + 2, y + 1, x + 5, y + 1, "S", wrap=True)
    for x, y in ((56, 9), (57, 10), (55, 10), (56, 11), (56, 10)):  # A starfish.
        cv.set(x, y, "R")
    return cv


def layers():
    return {"sky": _sky().image(), "far": _far().image(), "mid": _mid().image(), "fog": fog(COAST, 60, 0.75), "ground": _ground().image()}


def coast():
    """The whole land, as wide as its layers are."""
    of = layers()
    out = Image.new("RGBA", (SCENE_W, SKY_H + GROUND_H))
    for name in ("sky", "far", "mid"):
        out.alpha_composite(of[name])
    for x in range(0, SCENE_W, GROUND_TILE_W):
        out.alpha_composite(of["ground"], (x, SKY_H))
    out.alpha_composite(of["fog"], (0, SKY_H - 22))
    return out
