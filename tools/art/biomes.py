"""The battle biomes, all but the Ashen Keep. world.py runs these; see its docstring.

Each biome is a function returning its five layers. They share one rule from
the first biome: the far layers and the sky near the horizon stay lighter
than the dark knight, so the characters always read against them.
"""

import math
import random

from pixel import Canvas, dither
from world import (GROUND_H, GROUND_TILE_W, SCENE_W, SKY_H, dead_tree, fog,
                   periodic, tower)


# ---------------------------------------------------------------- helpers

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


def wrap_dx(x, px):
    """Horizontal distance on a scene that wraps around."""
    d = abs(x - px) % SCENE_W
    return min(d, SCENE_W - d)


def profile(cv, height, key, rim=None):
    """Fills each column from height(x) rows above the bottom down to the bottom."""
    for x in range(SCENE_W):
        h = int(height(x))
        if h <= 0:
            continue
        cv.line((x, cv.h - h), (x, cv.h - 1), key)
        if rim:
            cv.set(x, cv.h - h, rim)


def peaks(points, slope=1.0, smooth=False):
    """Height function: the tallest of several peaks at (x, height, width)."""
    def height(x):
        best = 0
        for px, h, w in points:
            d = wrap_dx(x, px)
            if smooth:
                v = h * max(0.0, math.cos(min(d / w, 1) * math.pi / 2)) ** 2
            else:
                v = h - d * slope * h / w
            best = max(best, v)
        return best
    return height


def stripe_ground(cv, top_keys, fill, fill_dark, seed):
    """Dithered ground body under a few rows of surface."""
    for y in range(GROUND_H):
        for x in range(GROUND_TILE_W):
            cv.set(x, y, fill_dark if dither(x, y, y / GROUND_H * 0.9) else fill)
    for y, key in enumerate(top_keys):
        cv.rect(0, y, GROUND_TILE_W - 1, y, key)


# ---------------------------------------------------------------- Kingswood

KINGS = {
    "1": "#0e1622", "2": "#182632", "3": "#273a3e", "4": "#46543f", "5": "#7a7442", "6": "#b08c48",
    "*": "#a8b0a8", "m": "#e8dcae", "M": "#c4b482", "~": "#5e5f42",
    "f": "#4e5c3c", "F": "#6a7446", "w": "#8a8a4e",
    "d": "#1c2119", "D": "#3b4527", "t": "#161a14", "l": "#2a3420", "L": "#465329", "h": "#66702f",
    "g": "#a09a5e",
    "e": "#2e2519", "E": "#231c13", "s": "#5a4830", "S": "#705b3c", "x": "#1a150e", "p": "#6a5a42",
    "r": "#465626", "R": "#61752f", "y": "#c8a848", "v": "#8a5a8a",
}


def oak(cv, x, h, crown, trunk, leaf, lit, rng, width=7):
    """A broad oak on the bottom edge: a flared trunk under a crown of overlapping leaf clumps, lit from the left."""
    base = cv.h
    for y in range(base - h, base):
        flare = max(0, y - (base - 7)) // 2
        cv.rect(x - width // 2 - flare, y, x + width // 2 + flare, y, trunk, wrap=True)
    for side in (-1, 1):
        cv.line((x, base - h * 0.6), (x + side * crown * 0.5, base - h - 2), trunk, width=2, wrap=True)
    clumps = [(x, base - h - crown * 0.35, crown * 0.6)]
    for i in range(9):
        a = i / 9 * 2 * math.pi
        clumps.append((x + math.cos(a) * crown * rng.uniform(0.7, 1.0), base - h - crown * 0.35 + math.sin(a) * crown * 0.42,
            crown * rng.uniform(0.24, 0.42)))
    for cx, cy, r in clumps:
        for yy in range(int(cy - r), int(cy + r) + 1):
            for xx in range(int(cx - r), int(cx + r) + 1):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                    cv.set(xx, yy, leaf, wrap=True)
    for cx, cy, r in clumps[1:]:  # evening light on the clumps' upper left
        for yy in range(int(cy - r), int(cy)):
            for xx in range(int(cx - r), int(cx + r * 0.3)):
                d = (xx - cx) ** 2 + (yy - cy) ** 2
                if (r * 0.72) ** 2 <= d <= r * r and dither(xx, yy, 0.6):
                    cv.set(xx, yy, lit, wrap=True)


def kingswood():
    rng = random.Random(11)
    sky = Canvas(SCENE_W, SKY_H, KINGS)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.35)
    scatter(sky, "*", 26, 2, 42, 5)
    disc(sky, 236, 34, 10, "m", "M", light=(4, -3))
    for x0, y0, length in ((40, 66, 110), (60, 68, 60), (190, 78, 90), (120, 90, 120)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, KINGS)
    # Rolling woods, back to front, with a watchtower the king's foresters left.
    profile(far, lambda x: 27 + 7 * periodic(x, 2) + 3 * periodic(x, 5, 1), "F", rim="w")
    for x in range(0, SCENE_W, 7):
        h = 27 + 7 * periodic(x, 2) + 3 * periodic(x, 5, 1)
        r = rng.randint(4, 7)
        far.circle(x, SKY_H - h, r, "F")
        if dither(x, r, 0.6):
            far.set(x - 2, SKY_H - h - r + 1, "w", wrap=True)
    tower(far, 88, 9, 56, "f", rim="F", rng=rng)
    far.rect(91, SKY_H - 48, 92, SKY_H - 46, "y")
    profile(far, lambda x: 13 + 4 * periodic(x, 3, 2) + 2 * periodic(x, 8), "f")
    for x in range(3, SCENE_W, 9):
        far.circle(x, SKY_H - (13 + 4 * periodic(x, 3, 2) + 2 * periodic(x, 8)), rng.randint(5, 8), "f")

    mid = Canvas(SCENE_W, SKY_H, KINGS)
    for x, h, crown in ((34, 46, 30), (150, 54, 34), (262, 44, 28)):
        oak(mid, x, h, crown, "d", "l", "L", rng)
    for x in (88, 104, 206, 304):  # bracken and bushes
        for i in range(5):
            mid.circle(x + rng.randint(-8, 8), SKY_H - rng.randint(3, 7), rng.randint(3, 5), "l")
        scatter(mid, "L", 8, SKY_H - 10, SKY_H - 3, x, x - 8, min(x + 8, SCENE_W))
    for x in (118, 228):  # a split-rail fence
        for px in range(x, x + 31, 10):
            mid.rect(px, SKY_H - 13, px + 1, SKY_H - 1, "t", wrap=True)
        mid.line((x - 2, SKY_H - 10), (x + 33, SKY_H - 11), "t", wrap=True)
        mid.line((x - 2, SKY_H - 6), (x + 33, SKY_H - 5), "t", wrap=True)
    profile(mid, lambda x: 3 + periodic(x, 9) + periodic(x, 23, 1), "l", rim="L")

    ground = Canvas(GROUND_TILE_W, GROUND_H, KINGS)
    stripe_ground(ground, ["R", "r", "S", "s", "s"], "e", "E", 3)
    for x in range(GROUND_TILE_W):  # grass spilling over a trodden earth path
        if (x * 7) % 5 < 2:
            ground.set(x, 2, "r")
        if dither(x, 5, 0.5):
            ground.set(x, 5, "s")
    scatter(ground, "p", 16, 6, GROUND_H, 5, 0, GROUND_TILE_W)
    for x, y in ((8, 14), (30, 20), (50, 12), (18, 28)):  # buried stones
        ground.rect(x, y, x + 4, y + 2, "s")
        ground.rect(x + 1, y, x + 3, y, "S")
    for gx in (6, 27, 45, 59):
        for dx in (-1, 0, 1):
            ground.line((gx + dx, 0), (gx + dx * 2, -2 - (dx == 0)), "R")
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(KINGS, 55, 0.8), "ground": ground.image()}


# ---------------------------------------------------------------- Goblin Warrens

WARRENS = {
    "1": "#14121c", "2": "#241c26", "3": "#3a2a2c", "4": "#5c4032", "5": "#855a38", "6": "#a97a48",
    "*": "#a09488", "m": "#dcc08a", "M": "#b89a68", "~": "#4c3630",
    "f": "#5e4a34", "F": "#7a6040", "w": "#f0a848", "q": "#4a3828",
    "d": "#211a14", "D": "#4a3b26", "t": "#17120e", "b": "#cbbd98", "B": "#8a7d60", "l": "#f0a040", "o": "#c0501e",
    "k": "#6a1e1a",
    "g": "#9a7a50",
    "e": "#35271a", "E": "#281d13", "s": "#4c3824", "S": "#614a2f", "x": "#1a120b", "p": "#6e5a40",
    "r": "#5a5a2c",
}


def warrens():
    rng = random.Random(12)
    sky = Canvas(SCENE_W, SKY_H, WARRENS)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.3)
    scatter(sky, "*", 16, 2, 34, 5)  # the top row fills taller screens, so no star there
    disc(sky, 60, 30, 8, "m", "M", light=(4, -3))
    for x0, y0, length in ((110, 46, 100), (130, 48, 50), (220, 64, 80), (10, 74, 100)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, WARRENS)
    back = peaks([(50, 58, 60), (165, 70, 66), (270, 54, 56)], smooth=True)
    front = peaks([(0, 34, 50), (105, 40, 52), (220, 38, 54)], smooth=True)
    profile(far, lambda x: max(back(x), 14), "F")
    # Burrows dug into the hills, some with a light inside, and crooked chimneys smoking.
    for x, up, lit in ((40, 34, True), (62, 40, False), (150, 48, True), (172, 34, True), (186, 46, False), (264, 32, True)):
        y = SKY_H - up
        far.circle(x, y, 4, "q")
        far.rect(x - 4, y, x + 3, y + 3, "q")
        if lit:
            far.rect(x - 1, y, x, y + 2, "w")
    for x in (166, 272, 48):
        top = SKY_H - int(back(x)) - 7
        far.rect(x, top, x + 2, top + 10, "F")
        for i in range(24):
            for k in range(1 + i // 6):
                sx = x + 1 + i * 0.5 + 2 * math.sin(i / 4) + k
                if dither(int(sx), top - i, 0.8 - i / 36):
                    far.set(sx, top - i, "f", wrap=True)
    profile(far, lambda x: max(front(x), 8), "f")
    for x in range(75, 135, 5):  # a stick palisade along the near hill
        y = SKY_H - int(front(x))
        far.line((x, y + 2), (x + rng.choice((-1, 0, 1)), y - rng.randint(7, 11)), "f", width=2)
    for x, up in ((100, 22), (226, 20)):
        far.circle(x, SKY_H - up, 4, "q")
        far.rect(x - 1, SKY_H - up, x, SKY_H - up + 2, "w")

    mid = Canvas(SCENE_W, SKY_H, WARRENS)

    def palisade(x0, x1):
        for x in range(x0, x1, 5):
            h = rng.randint(24, 34)
            lean = rng.choice((-1, 0, 0, 1))
            mid.line((x, SKY_H - 1), (x + lean, SKY_H - h), "d", width=3, wrap=True)
            mid.set(x + lean, SKY_H - h - 2, "d", wrap=True)
            mid.line((x - 1, SKY_H - 2), (x - 1 + lean, SKY_H - h + 1), "D", wrap=True)
        for y in (SKY_H - 10, SKY_H - 20):
            mid.line((x0 - 2, y), (x1 - 2, y + rng.choice((-1, 1))), "t", width=2, wrap=True)

    def skull_pole(x, h):
        mid.line((x, SKY_H - 1), (x, SKY_H - h), "t", width=2, wrap=True)
        y = SKY_H - h - 4
        mid.rect(x - 3, y - 2, x + 2, y + 1, "b", wrap=True)
        mid.rect(x - 2, y + 2, x + 1, y + 3, "B", wrap=True)
        for ex in (x - 2, x + 1):
            mid.set(ex, y, "t", wrap=True)
        for side, hx in ((-1, x - 4), (1, x + 3)):  # horns
            mid.line((hx, y - 2), (hx + side * 2, y - 5), "b", wrap=True)
        for yy in range(y + 6, y + 18):  # a rag under it
            mid.line((x + 1, yy), (x + 7 - (yy - y) // 4 + yy % 2, yy), "k", wrap=True)

    palisade(8, 54)
    palisade(196, 236)
    skull_pole(66, 44)
    skull_pole(186, 38)
    # A hide tent.
    tx = 268
    mid.polygon([(tx - 20, SKY_H), (tx, SKY_H - 32), (tx + 20, SKY_H)], "d", wrap=True)
    mid.polygon([(tx - 5, SKY_H), (tx - 1, SKY_H - 18), (tx + 5, SKY_H)], "t", wrap=True)
    for side in (-1, 1):
        mid.line((tx, SKY_H - 32), (tx + side * 4, SKY_H - 38), "t", wrap=True)
    for i in range(0, 32, 2):
        mid.set(tx - 20 + i * 0.62, SKY_H - i, "D", wrap=True)
    # A cookfire under a pot.
    cx = 132
    for yy in range(SKY_H - 26, SKY_H):
        for xx in range(cx - 16, cx + 17):
            if (xx - cx) ** 2 + (yy - SKY_H + 7) ** 2 < 230 and dither(xx, yy, 0.22):
                mid.set(xx, yy, "o", wrap=True)
    for i, h in ((-4, 4), (-2, 7), (0, 9), (2, 6), (4, 4)):
        mid.line((cx + i, SKY_H - 4), (cx + i, SKY_H - 4 - h), "o")
        mid.line((cx + i, SKY_H - 4), (cx + i, SKY_H - 4 - h // 2), "l")
    for side in (-1, 1):
        mid.line((cx + side * 11, SKY_H - 1), (cx, SKY_H - 25), "t", width=2)
    mid.rect(cx - 5, SKY_H - 19, cx + 5, SKY_H - 14, "t")
    mid.rect(cx - 6, SKY_H - 20, cx + 6, SKY_H - 20, "D")
    for x in (92, 160, 310):
        dead_tree(mid, x, rng, "t", 18, 28)
    profile(mid, lambda x: 3 + periodic(x, 8) + periodic(x, 21, 1), "d", rim="D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, WARRENS)
    stripe_ground(ground, ["S", "S", "s", "s"], "e", "E", 3)
    for x in range(GROUND_TILE_W):  # churned mud under the crust
        ground.line((x, 4), (x, 4 + int(1.5 + 1.5 * math.sin(2 * math.pi * x / GROUND_TILE_W * 3))), "s")
    for x in (5, 19, 34, 49):  # little footprints
        ground.rect(x, 1, x + 1, 1, "x")
        ground.rect(x + 5, 3, x + 6, 3, "x")
    scatter(ground, "p", 16, 6, GROUND_H, 5, 0, GROUND_TILE_W)
    for x, y in ((12, 13), (44, 19)):  # gnawed bones
        ground.line((x, y), (x + 5, y + 1), "B")
        ground.set(x, y - 1, "b")
        ground.set(x + 5, y + 2, "b")
    for gx in (28, 57):
        for dx in (-1, 0, 1):
            ground.line((gx + dx, 0), (gx + dx * 2, -2 - (dx == 0)), "r")
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(WARRENS, 60, 0.8), "ground": ground.image()}


# ---------------------------------------------------------------- Blightwood

BLIGHT = {
    "1": "#0a0f10", "2": "#10181a", "3": "#162224", "4": "#1f2e2b", "5": "#2d3d32", "6": "#46553c",
    "*": "#7f8f80", "m": "#c8cc9a", "M": "#9fa37a", "~": "#1a2422",
    "f": "#3a4a3e", "F": "#4a5c4a", "w": "#c8d070",
    "d": "#151b17", "D": "#2b362e", "t": "#101411", "y": "#3a4a2c", "u": "#7a4a5a", "U": "#b48a9a",
    "g": "#5a6b52",
    "e": "#22201a", "E": "#191712", "s": "#30281f", "S": "#43382b", "x": "#14120e", "p": "#3a332b",
    "r": "#3b4a2a", "R": "#506038",
}


def spruce(cv, x, h, w, key, rim=None):
    """A ragged conifer standing on the bottom edge."""
    base = cv.h
    cv.line((x, base - 1), (x, base - h), key, wrap=True)
    tiers = max(3, h // 7)
    for i in range(tiers):
        ty = base - h + i * h / tiers
        tw = w * (i + 1) / tiers
        cv.polygon([(x - tw / 2, ty + h / tiers + 2), (x + 0.5, ty), (x + tw / 2 + 1, ty + h / tiers + 2)], key, wrap=True)
    if rim:
        cv.line((x + 1, base - h + 2), (x + 1, base - h + 5), rim, wrap=True)


def blightwood():
    rng = random.Random(21)
    sky = Canvas(SCENE_W, SKY_H, BLIGHT)
    gradient(sky, ["1", "2", "3", "4", "5", "6"])
    scatter(sky, "*", 25, 0, 50, 4)
    disc(sky, 230, 30, 9, "m", "M", light=(5, -3))  # a thin, sickly crescent
    for x0, y0, length in ((190, 34, 80), (30, 52, 100), (120, 24, 40)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, BLIGHT)
    for x in range(0, SCENE_W, 9):  # back row of pines, hazy
        spruce(far, x + rng.randint(-2, 2), rng.randint(40, 62), rng.randint(10, 14), "F")
    profile(far, lambda x: 26 + 4 * periodic(x, 3) + 2 * periodic(x, 7, 1), "F")
    for x in range(4, SCENE_W, 13):  # front row, darker
        spruce(far, x + rng.randint(-3, 3), rng.randint(26, 42), rng.randint(10, 13), "f")
    profile(far, lambda x: 14 + 3 * periodic(x, 5, 2), "f")
    scatter(far, "w", 22, 50, SKY_H - 8, 9)  # fireflies

    mid = Canvas(SCENE_W, SKY_H, BLIGHT)
    for tx, tw in ((30, 9), (150, 12), (255, 8)):
        # Huge gnarled trunks running off the top, with a root flare.
        for y in range(SKY_H):
            sway = int(2 * math.sin(y / 11 + tx))
            flare = max(0, (y - (SKY_H - 14)) // 2)
            mid.rect(tx + sway - flare, y, tx + sway + tw + flare, y, "d", wrap=True)
            mid.set(tx + sway - flare, y, "D", wrap=True)
        for by in (30, 58):
            side = 1 if (tx + by) % 2 else -1
            sx = tx + (tw if side > 0 else 0)
            mid.line((sx, by), (sx + side * 26, by - 14), "d", width=3, wrap=True)
            mid.line((sx + side * 26, by - 14), (sx + side * 36, by - 24), "d", width=2, wrap=True)
        for mx in range(tx - 4, tx + tw + 6, 3):  # hanging moss
            ln = rng.randint(4, 14)
            mid.line((mx, 0), (mx, ln), "y", wrap=True)
    for x in (88, 205, 300):
        dead_tree(mid, x, rng, "t", 26, 40)
    for x in (52, 64, 178, 280):  # glowing mushrooms
        mid.rect(x, SKY_H - 5, x, SKY_H - 1, "D", wrap=True)
        mid.rect(x - 2, SKY_H - 7, x + 2, SKY_H - 6, "u", wrap=True)
        mid.set(x - 1, SKY_H - 7, "U", wrap=True)
    profile(mid, lambda x: 3 + 2 * periodic(x, 9) + periodic(x, 23, 1), "d")

    ground = Canvas(GROUND_TILE_W, GROUND_H, BLIGHT)
    stripe_ground(ground, ["R", "r", "e"], "e", "E", 3)
    for x in range(0, GROUND_TILE_W, 1):  # mossy edge, uneven
        if (x * 7) % 5 < 2:
            ground.set(x, 2, "r")
    for rx, ry, length in ((6, 5, 22), (34, 9, 26), (50, 4, 18)):  # roots across the path
        for i in range(length):
            yy = ry + int(2 * math.sin(i / 4))
            ground.set(rx + i, yy, "s", wrap=True)
            ground.set(rx + i, yy - 1, "S", wrap=True)
    scatter(ground, "p", 12, 12, GROUND_H, 5, 0, GROUND_TILE_W)
    for gx in (12, 40, 58):
        for dx in (-1, 0, 1):
            ground.line((gx + dx, 0), (gx + dx * 2, -2 - (dx == 0)), "R")
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(BLIGHT, 80, 0.9), "ground": ground.image()}


# ---------------------------------------------------------------- Drowned Mire

MIRE = {
    "1": "#0c0c12", "2": "#15141c", "3": "#1e1c24", "4": "#2a2a2c", "5": "#3b3a32", "6": "#504c3a",
    "*": "#7a7a80", "m": "#c9c2a0", "M": "#a8a184", "~": "#24222a",
    "f": "#3e3d38", "F": "#4a4943", "w": "#d0a050", "q": "#2c2d2e", "Q": "#47463e",
    "d": "#18191a", "D": "#2e302c", "t": "#121313", "l": "#e0b050", "L": "#6a5530",
    "g": "#5f645a",
    "e": "#16181a", "E": "#101214", "s": "#3a2e24", "S": "#4d3e2f", "x": "#100d0a", "p": "#6a6258",
    "r": "#2a2e30",
}


def mire():
    rng = random.Random(31)
    sky = Canvas(SCENE_W, SKY_H, MIRE)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.3)
    scatter(sky, "*", 18, 0, 40, 6)
    disc(sky, 120, 58, 20, "m", "M", light=(-4, -6))  # a big, low, hazy moon
    for x0, y0, length in ((80, 52, 90), (95, 60, 60), (200, 40, 110), (10, 70, 60)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, MIRE)
    water = 18
    profile(far, lambda x: water + 9 + 3 * periodic(x, 4) + 2 * periodic(x, 11, 2), "F")  # far bank
    # A hut on stilts and a dead windmill on the bank.
    hx, hy = 60, SKY_H - water - 9
    far.rect(hx, hy - 12, hx + 16, hy, "f")
    far.polygon([(hx - 3, hy - 12), (hx + 8, hy - 21), (hx + 19, hy - 12)], "f")
    far.rect(hx + 6, hy - 8, hx + 7, hy - 6, "w")
    for sx in (hx + 1, hx + 8, hx + 15):
        far.line((sx, hy), (sx, SKY_H - water + 2), "f")
    wx = 220
    far.polygon([(wx - 5, SKY_H - water - 8), (wx, SKY_H - water - 44), (wx + 5, SKY_H - water - 8)], "f")
    for a in (0.4, 1.97, 3.54, 5.11):  # broken sails
        ex, ey = wx + math.cos(a) * 18, SKY_H - water - 42 + math.sin(a) * 18
        far.line((wx, SKY_H - water - 42), (ex, ey), "f", width=2)
    far.rect(wx - 1, SKY_H - water - 30, wx, SKY_H - water - 28, "w")
    for x in range(0, SCENE_W, 17):
        dead_tree(far, x + rng.randint(0, 8), rng, "f", 14, 22)
    # Still water with streaks of reflected sky and moon.
    for y in range(SKY_H - water, SKY_H):
        for x in range(SCENE_W):
            far.set(x, y, "q")
            if (y * 13 + x // 9) % 7 == 0 and periodic(x, 5, y) > 0.2:
                far.set(x, y, "Q")
    for y in range(SKY_H - water, SKY_H):  # the moon's broken reflection
        depth = y - (SKY_H - water)
        w = 16 - depth // 2
        for x in range(120 - w, 120 + w):
            if (x * 3 + y * 5) % 7 < 3 and dither(x, y, 0.9 - depth / water):
                far.set(x, y, "M")

    mid = Canvas(SCENE_W, SKY_H, MIRE)
    for cx in (20, 95, 170, 240, 300):  # reed clumps
        for i in range(12):
            x = cx + rng.randint(-8, 8)
            h = rng.randint(10, 26)
            bend = rng.choice((-2, -1, 1, 2))
            mid.line((x, SKY_H - 1), (x + bend // 2, SKY_H - h), "d", wrap=True)
            mid.set(x + bend, SKY_H - h - 1, "D", wrap=True)
            if i % 4 == 0:  # cattail head
                mid.rect(x + bend // 2, SKY_H - h - 3, x + bend // 2, SKY_H - h, "D", wrap=True)
    for px, ph, lantern in ((55, 46, True), (130, 30, False), (205, 52, True), (270, 24, False)):
        mid.rect(px, SKY_H - ph, px + 2, SKY_H - 1, "t", wrap=True)
        mid.set(px, SKY_H - ph, "D", wrap=True)
        if lantern:
            ly = SKY_H - ph + 4
            mid.line((px + 2, SKY_H - ph + 1), (px + 7, SKY_H - ph + 1), "t", wrap=True)
            for yy in range(ly - 5, ly + 8):  # halo
                for xx in range(px + 1, px + 14):
                    if (xx - px - 7) ** 2 + (yy - ly - 2) ** 2 < 30 and dither(xx, yy, 0.35):
                        mid.set(xx, yy, "L", wrap=True)
            mid.line((px + 7, SKY_H - ph + 1), (px + 7, ly - 1), "t", wrap=True)
            mid.rect(px + 6, ly, px + 8, ly + 3, "l", wrap=True)
            mid.set(px + 7, ly + 4, "t", wrap=True)

    ground = Canvas(GROUND_TILE_W, GROUND_H, MIRE)
    stripe_ground(ground, [], "e", "E", 4)
    # Boardwalk planks on posts over black water.
    ground.rect(0, 0, GROUND_TILE_W - 1, 8, "s")
    ground.rect(0, 0, GROUND_TILE_W - 1, 0, "S")
    for x in range(0, GROUND_TILE_W, 8):
        ground.line((x, 0), (x, 8), "x")
        ground.set(x + 2, 2, "p")
        ground.set(x + 2, 6, "p")
    ground.rect(0, 9, GROUND_TILE_W - 1, 9, "x")
    for x in (10, 42):
        ground.rect(x, 10, x + 2, 20, "s")
        ground.rect(x, 10, x, 20, "S")
    for y in range(12, GROUND_H, 3):  # ripples
        for x in range((y * 5) % 11, GROUND_TILE_W, 11):
            ground.line((x, y), (x + 4, y), "r", wrap=True)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(MIRE, 95, 1.0), "ground": ground.image()}


# ---------------------------------------------------------------- Frostfang Pass

FROST = {
    "1": "#070b16", "2": "#0c1424", "3": "#132036", "4": "#1d3049", "5": "#2d4560", "6": "#4a6680",
    "*": "#c0d0e0", "a": "#2a5e5c", "A": "#46907e", "m": "#e0e6ee", "M": "#b0bccb",
    "f": "#3d4e64", "F": "#516580", "w": "#8a9eb4", "W": "#a8bacc",
    "d": "#121a24", "D": "#7d8ea2", "t": "#0e141c", "i": "#5c7c98",
    "g": "#9aaabb",
    "e": "#2a3038", "E": "#20252c", "s": "#97a5b4", "S": "#c4cfda", "x": "#6c7a8a", "p": "#3a424c",
}


def frostpass():
    rng = random.Random(41)
    sky = Canvas(SCENE_W, SKY_H, FROST)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.4)
    scatter(sky, "*", 70, 0, 80, 7)
    for band, key, amp in ((26, "a", 8), (32, "A", 6), (38, "a", 7)):  # aurora ribbons
        for x in range(SCENE_W):
            y = band + amp * periodic(x, 2, band) + 3 * periodic(x, 5)
            for k in range(7):
                if dither(x, int(y) + k, 0.6 - k * 0.08):
                    sky.set(x, int(y) + k, key)
    disc(sky, 270, 22, 6, "m", "M")

    far = Canvas(SCENE_W, SKY_H, FROST)
    back = peaks([(20, 92, 46), (95, 78, 40), (160, 100, 52), (240, 84, 44), (300, 70, 34)])
    front = peaks([(60, 60, 36), (130, 52, 30), (205, 66, 40), (280, 50, 32)])
    for height, rock, snow, line in ((back, "F", "W", 0.70), (front, "f", "w", 0.62)):
        for x in range(SCENE_W):
            h = int(height(x) + 2 * periodic(x, 17, x % 3))
            top = far.h - h
            far.line((x, top), (x, far.h - 1), rock)
            # Snowcaps on the upper part, with ragged edges.
            cap = int(h * (1 - line)) + rng.randint(-2, 2)
            if cap > 0:
                far.line((x, top), (x, top + cap), snow)
    profile(far, lambda x: 12 + 2 * periodic(x, 6), "f")

    mid = Canvas(SCENE_W, SKY_H, FROST)
    for x in range(8, SCENE_W, 23):
        h = rng.randint(30, 52)
        spruce(mid, x + rng.randint(-4, 4), h, rng.randint(14, 18), "d")
    # Snow on every upward-facing pine edge.
    mid.recolor_where(lambda x, y, k: "D" if k == "d" and mid.get(x, y - 1) is None and dither(x, y, 0.8) else None)
    for x in (70, 182, 290):  # ice spikes
        for i, (dx, h) in enumerate(((0, 16), (4, 10), (-4, 8))):
            mid.polygon([(x + dx - 2, SKY_H), (x + dx, SKY_H - h), (x + dx + 2, SKY_H)], "i", wrap=True)
    profile(mid, lambda x: 4 + 2 * periodic(x, 8) + periodic(x, 19, 2), "D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, FROST)
    stripe_ground(ground, ["S", "S", "s", "s", "s", "x"], "e", "E", 6)
    for x in range(GROUND_TILE_W):  # drift line into the rock
        d = 6 + int(2 * math.sin(2 * math.pi * x / GROUND_TILE_W * 2))
        ground.line((x, 5), (x, d), "s")
    for fx in (8, 22, 40, 54):  # footprints in the snow
        ground.rect(fx, 2, fx + 2, 2, "x")
        ground.rect(fx + 5, 4, fx + 7, 4, "x")
    scatter(ground, "p", 10, 14, GROUND_H, 8, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(FROST, 70, 0.9), "ground": ground.image()}


# ---------------------------------------------------------------- Bone Wastes

BONE = {
    "1": "#140c0c", "2": "#22120f", "3": "#3a1c12", "4": "#5a2a16", "5": "#7a3c1c", "6": "#9a5626",
    "*": "#8a5a40", "m": "#e09a56", "M": "#c47844", "~": "#6a3418",
    "f": "#6a3e26", "F": "#7c4c30", "w": "#5a321e",
    "d": "#3a2a1e", "D": "#a8977a", "t": "#1e1410", "y": "#5a1a16", "Y": "#3e1210",
    "g": "#a0623a",
    "e": "#5a3a24", "E": "#4a2e1c", "s": "#6e4a2e", "S": "#7e5838", "x": "#2a1a10", "p": "#3e2818",
    "r": "#9a8a70",
}


def bonewaste():
    rng = random.Random(51)
    sky = Canvas(SCENE_W, SKY_H, BONE)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.2)
    scatter(sky, "*", 12, 0, 30, 8)
    sx, sy, r = 200, 74, 26  # a huge, dim sun sinking into the dust
    sky.circle(sx, sy, r, "m")
    for y in range(sy - r, sy + r):
        if y in (sy + 8, sy + 9, sy + 15):  # heat shimmer near the horizon
            sky.line((sx - r, y), (sx + r, y), None)
            for x in range(sx - r, sx + r):
                if sky.get(x, y) == "m":
                    sky.set(x, y, "M")
    for x0, y0, length in ((140, 66, 130), (10, 80, 90), (170, 90, 80), (40, 40, 60)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)
        sky.line((x0 + 10, y0 + 1), (x0 + length - 20, y0 + 1), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, BONE)
    for mx, mw, mh in ((40, 34, 40), (120, 20, 30), (250, 44, 48)):  # flat-topped mesas
        far.polygon([(mx - 4, SKY_H), (mx, SKY_H - mh), (mx + mw, SKY_H - mh), (mx + mw + 5, SKY_H)], "F", wrap=True)
        far.line((mx, SKY_H - mh), (mx + mw, SKY_H - mh), "D" if False else "F", wrap=True)
    profile(far, peaks([(30, 26, 60), (140, 32, 70), (230, 22, 50), (300, 28, 40)], smooth=True), "F")
    profile(far, peaks([(80, 18, 60), (190, 20, 70), (280, 14, 50)], smooth=True), "f")
    profile(far, lambda x: 8 + periodic(x, 4), "f")

    mid = Canvas(SCENE_W, SKY_H, BONE)
    # A giant ribcage half-buried in the sand: a spine and curved ribs.
    rx, top = 52, SKY_H - 52
    spine = [(rx + i, top + int(4 * math.sin(i / 24))) for i in range(78)]
    for x, y in spine:
        mid.rect(x, y, x, y + 2, "D", wrap=True)
        mid.set(x, y + 3, "d", wrap=True)
    for i in range(7):
        sx, sy = spine[6 + i * 10]
        length = 50 - abs(i - 3) * 5
        for t in range(length):
            f = t / length
            x = sx + int(16 * math.sin(f * math.pi * 0.85)) - int(6 * f)
            y = sy + t
            mid.rect(x, y, x + 1, y, "D", wrap=True)
            mid.set(x + 2, y, "d", wrap=True)
    # A beast skull.
    kx = 190
    mid.polygon([(kx, SKY_H), (kx + 4, SKY_H - 16), (kx + 22, SKY_H - 20), (kx + 30, SKY_H - 8), (kx + 26, SKY_H)], "D", wrap=True)
    mid.rect(kx + 8, SKY_H - 14, kx + 11, SKY_H - 11, "d", wrap=True)
    mid.line((kx + 22, SKY_H - 20), (kx + 34, SKY_H - 30), "D", width=2, wrap=True)  # horn
    mid.line((kx + 34, SKY_H - 30), (kx + 36, SKY_H - 38), "D", wrap=True)
    # Broken spears and a torn banner.
    for x, h, lean in ((150, 40, 4), (162, 30, -3), (285, 46, 2)):
        mid.line((x, SKY_H - 1), (x + lean, SKY_H - h), "t", wrap=True)
    bx = 285 + 2
    for y in range(SKY_H - 44, SKY_H - 26):
        w = 12 - (y - (SKY_H - 44)) // 3 + (1 if y % 4 == 0 else 0)
        mid.line((bx, y), (bx + max(w, 2), y), "y", wrap=True)
    mid.line((bx, SKY_H - 44), (bx, SKY_H - 26), "Y", wrap=True)
    profile(mid, lambda x: 3 + 2 * periodic(x, 7) + periodic(x, 17, 1), "e")

    ground = Canvas(GROUND_TILE_W, GROUND_H, BONE)
    stripe_ground(ground, ["S", "s"], "e", "E", 9)
    # Cracked hardpan.
    for cx, cy in ((6, 6), (24, 12), (44, 7), (58, 16), (14, 22), (36, 26), (52, 30)):
        x, y = cx, cy
        for _ in range(10):
            ground.set(x, y, "x", wrap=True)
            x += rng.choice((1, 1, 0))
            y += rng.choice((-1, 0, 1))
    scatter(ground, "p", 12, 3, GROUND_H, 10, 0, GROUND_TILE_W)
    scatter(ground, "r", 5, 4, GROUND_H, 11, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(BONE, 75, 0.9), "ground": ground.image()}


# ---------------------------------------------------------------- Emberhold

EMBER = {
    "1": "#0a0606", "2": "#140808", "3": "#220a0a", "4": "#3a0e0c", "5": "#5c180e", "6": "#842812",
    "*": "#e08a3a", "~": "#1c0a0a",
    "f": "#4a2220", "F": "#5c2c26", "w": "#d0602a", "W": "#f0a040",
    "d": "#1a0e0e", "D": "#6a2a1a", "t": "#120a0a", "l": "#e07a30",
    "g": "#7a3020",
    "e": "#1e1616", "E": "#161010", "s": "#2e2422", "S": "#3e302c", "x": "#c0501e", "r": "#f09040",
    "p": "#3a2a26",
}


def emberhold():
    rng = random.Random(61)
    sky = Canvas(SCENE_W, SKY_H, EMBER)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.3)
    for x0, y0, length in ((30, 30, 120), (180, 44, 100), (100, 58, 80), (250, 24, 60)):  # smoke
        for k in range(3):
            sky.line((x0 + k * 4, y0 + k), (x0 + length - k * 6, y0 + k), "~", wrap=True)
    scatter(sky, "*", 40, 20, SKY_H - 10, 12)  # embers

    far = Canvas(SCENE_W, SKY_H, EMBER)
    vx = 170  # the volcano
    far.polygon([(vx - 80, SKY_H), (vx - 14, SKY_H - 80), (vx + 14, SKY_H - 80), (vx + 80, SKY_H)], "F")
    far.rect(vx - 14, SKY_H - 81, vx + 14, SKY_H - 80, "W")
    for start, drift in ((-8, -1), (3, 1), (10, 2)):  # lava rivers
        x, y = vx + start, SKY_H - 79
        while y < SKY_H:
            far.set(x, y, "w")
            far.set(x + 1, y, "w")
            y += 1
            if rng.random() < 0.3:
                x += drift
    for i in range(46):  # a smoke plume drifting off the crater, lit from below
        y = SKY_H - 82 - i
        cx = vx + int(i * 0.9 + 3 * math.sin(i / 5))
        w = 5 + i // 3
        for x in range(cx - w, cx + w):
            if dither(x, y, 0.75 - i / 70):
                far.set(x, y, "f" if i > 10 else "w")
    for x, w, h, broken in ((30, 10, 60, False), (44, 8, 44, True), (270, 12, 70, False), (290, 8, 50, True)):
        tower(far, x, w, h, "f", rim="F", broken=broken, rng=rng, windows="W")
    profile(far, lambda x: 14 + 3 * periodic(x, 5) + 2 * periodic(x, 13, 1), "f")

    mid = Canvas(SCENE_W, SKY_H, EMBER)
    for x, w, h in ((40, 14, 70), (210, 12, 58)):
        tower(mid, x, w, h, "d", rim="D", broken=True, rng=rng, windows="l")
    for cx in (100, 140, 290):  # hanging chains from above
        for y in range(0, rng.randint(30, 60), 3):
            mid.rect(cx, y, cx + 1, y + 1, "t", wrap=True)
            mid.set(cx, y + 2, "D", wrap=True)
    for x in (120, 260):  # charred stakes
        dead_tree(mid, x, rng, "t", 22, 34)
    profile(mid, lambda x: 4 + 2 * periodic(x, 9) + periodic(x, 21, 2), "d")

    ground = Canvas(GROUND_TILE_W, GROUND_H, EMBER)
    stripe_ground(ground, [], "e", "E", 12)
    x = 0
    while x < GROUND_TILE_W:  # basalt slabs with glowing seams
        w = rng.randint(8, 13)
        ground.rect(x, 0, x + w - 2, 6, "s", wrap=True)
        ground.rect(x, 0, x + w - 2, 0, "S", wrap=True)
        ground.rect(x + w - 1, 0, x + w - 1, 6, "x", wrap=True)
        x += w
    ground.rect(0, 7, GROUND_TILE_W - 1, 7, "x")
    for cx, cy in ((10, 14), (34, 20), (52, 12), (22, 28)):
        x, y = cx, cy
        for i in range(12):
            ground.set(x, y, "r" if i % 4 == 0 else "x", wrap=True)
            x += 1
            y += rng.choice((-1, 0, 0, 1))
    scatter(ground, "p", 10, 9, GROUND_H, 13, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(EMBER, 70, 0.8), "ground": ground.image()}


# ---------------------------------------------------------------- Hollow Cathedral

CATHEDRAL = {
    "1": "#0a0910", "2": "#100e18", "3": "#161320", "4": "#1d1829", "5": "#252033", "6": "#2e283e",
    "L": "#0e0c12", "R": "#8a2030", "B": "#2a4a8a", "Y": "#c0903a", "G": "#2e6a4a", "~": "#3a3250",
    "f": "#3a3346", "F": "#4a4258", "w": "#6a5a8a",
    "d": "#17141e", "D": "#302a3c", "y": "#5a1820", "Z": "#a0803a", "l": "#e8c060",
    "g": "#6a5a7a",
    "e": "#1e1b24", "E": "#18151e", "s": "#3a3644", "S": "#4c4858", "x": "#0e0c12", "p": "#2a2632",
}


def cathedral():
    sky = Canvas(SCENE_W, SKY_H, CATHEDRAL)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.0)
    for x in range(0, SCENE_W, 40):  # ribbed vaults
        for i in range(40):
            y = int(30 * math.sin(i / 40 * math.pi))
            sky.set(x + i, 30 - y, "L", wrap=True)
    cx, cy, r = 160, 46, 24  # rose window
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d > r:
                continue
            a = (math.atan2(y - cy, x - cx) + math.pi) / (2 * math.pi)
            if d > r - 2 or abs(d - r * 0.5) < 1 or d < 3:
                key = "L"
            elif (a * 12) % 1 < 0.12:
                key = "L"
            else:
                key = ("R", "B", "Y", "B", "G", "B")[int(a * 12) % 6] if d > r * 0.5 else ("Y", "R")[int(a * 6) % 2]
            sky.set(x, y, key)
    for i in range(5):  # light shafts from the window
        x0 = cx - 14 + i * 7
        for y in range(cy + r, SKY_H):
            x = x0 + (y - cy - r) * (i - 2) * 0.35
            for k in range(3):
                if dither(int(x) + k, y, 0.3 - (y - cy - r) / (SKY_H * 3)):
                    sky.set(x + k, y, "~")

    far = Canvas(SCENE_W, SKY_H, CATHEDRAL)
    for x in range(0, SCENE_W, 32):  # an arcade of columns and lancet windows
        far.rect(x, 40, x + 5, SKY_H - 1, "F", wrap=True)
        far.rect(x + 11, 56, x + 21, SKY_H - 22, "w", wrap=True)
        far.polygon([(x + 11, 57), (x + 16, 46), (x + 22, 57)], "w", wrap=True)
        far.line((x + 16, 50), (x + 16, SKY_H - 22), "f", wrap=True)
        for i in range(32):  # pointed arches between columns
            y = 40 - int(10 * math.sin(i / 32 * math.pi))
            far.line((x + i, y), (x + i, y + 2), "F", wrap=True)
    far.rect(0, SKY_H - 20, SCENE_W - 1, SKY_H - 1, "f")
    far.rect(0, SKY_H - 20, SCENE_W - 1, SKY_H - 20, "F")

    mid = Canvas(SCENE_W, SKY_H, CATHEDRAL)
    for px in (30, 190):  # great pillars
        mid.rect(px, 0, px + 16, SKY_H - 1, "d", wrap=True)
        mid.line((px + 1, 0), (px + 1, SKY_H - 1), "D", wrap=True)
        mid.line((px + 9, 0), (px + 9, SKY_H - 1), "D", wrap=True)
        mid.rect(px - 3, SKY_H - 8, px + 19, SKY_H - 1, "d", wrap=True)
        mid.rect(px - 3, SKY_H - 8, px + 19, SKY_H - 8, "D", wrap=True)
    for bx in (100, 260):  # torn banners
        for y in range(0, 52):
            w = 14 if y < 44 else 14 - (y - 44) * 2
            for x in range(bx, bx + max(w, 0)):
                if not (y > 40 and (x - bx) % 5 == 2):
                    mid.set(x, y, "y", wrap=True)
        mid.rect(bx + 5, 16, bx + 8, 24, "Z", wrap=True)
        mid.line((bx - 2, 0), (bx + 16, 0), "Z", wrap=True)
    for cx in (140, 300):  # candelabra
        mid.line((cx, SKY_H - 1), (cx, SKY_H - 30), "D", wrap=True)
        mid.line((cx - 6, SKY_H - 30), (cx + 6, SKY_H - 30), "D", wrap=True)
        for dx in (-6, 0, 6):
            mid.rect(cx + dx, SKY_H - 34, cx + dx, SKY_H - 31, "Z", wrap=True)
            mid.set(cx + dx, SKY_H - 35, "l", wrap=True)

    ground = Canvas(GROUND_TILE_W, GROUND_H, CATHEDRAL)
    stripe_ground(ground, ["S", "s", "s", "x"], "e", "E", 14)
    for y in range(4, GROUND_H):  # checkered marble
        for x in range(GROUND_TILE_W):
            light = ((x // 8) + ((y - 4) // 6)) % 2 == 0
            key = "s" if light else "e"
            if x % 8 == 0 or (y - 4) % 6 == 0:
                key = "x"
            ground.set(x, y, key)
    for x, y in ((12, 9), (13, 10), (14, 10), (15, 11), (40, 20), (41, 21), (41, 22), (42, 23)):
        ground.set(x, y, "x")  # cracks
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(CATHEDRAL, 55, 0.7), "ground": ground.image()}


# ---------------------------------------------------------------- Abyssal Spire

ABYSS = {
    "1": "#050409", "2": "#0a0712", "3": "#110a1e", "4": "#1a0e2c", "5": "#26133c", "6": "#34184e",
    "*": "#9a8acc", "c": "#4fd1e0", "C": "#22606e", "m": "#4fd1e0", "n": "#050409",
    "f": "#30264a", "F": "#41345e", "w": "#4fd1e0",
    "d": "#123440", "D": "#3aa8b8", "t": "#0e0a16", "T": "#2a2040",
    "g": "#6a4a9a",
    "e": "#120e1a", "E": "#0c0a12", "s": "#1e1a2a", "S": "#2e2840", "x": "#08060c", "r": "#4fd1e0",
    "p": "#2a2438",
}


def abyss():
    rng = random.Random(81)
    sky = Canvas(SCENE_W, SKY_H, ABYSS)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.5)
    scatter(sky, "*", 50, 0, 100, 14)
    cx, cy, r = 90, 40, 16  # a black sun with a cyan corona
    for y in range(cy - r - 6, cy + r + 7):
        for x in range(cx - r - 6, cx + r + 7):
            d = math.hypot(x - cx, y - cy)
            if d <= r:
                sky.set(x, y, "n")
            elif d <= r + 1.5:
                sky.set(x, y, "m")
            elif d <= r + 6 and dither(x, y, (r + 6 - d) / 6 * 0.6):
                sky.set(x, y, "C")
    for x0, y0 in ((180, 10), (250, 60)):  # rifts in the sky
        x, y = x0, y0
        for _ in range(26):
            sky.set(x, y, "c", wrap=True)
            for dx, dy in ((1, 0), (-1, 0), (0, 1)):
                if dither(x + dx, y + dy, 0.5):
                    sky.set(x + dx, y + dy, "C", wrap=True)
            x += rng.choice((1, 2))
            y += rng.choice((-1, 1, 1, 2))

    far = Canvas(SCENE_W, SKY_H, ABYSS)
    for ix, iy, w in ((40, 70, 34), (130, 50, 24), (210, 80, 40), (290, 58, 20)):  # floating islands
        for x in range(ix, ix + w + 1):  # flat top, ragged rocky underside
            f = (x - ix) / w
            depth = w * 0.85 * math.sin(f * math.pi) ** 0.7 + rng.randint(-2, 2)
            far.line((x, iy), (x, iy + max(depth, 1)), "f", wrap=True)
        far.rect(ix, iy - 1, ix + w, iy, "F", wrap=True)
        tower(far, int(ix + w * 0.3), 4, 10 + w // 4, "f", rim="F", broken=True, rng=rng)
        far.rect(int(ix + w * 0.3), iy - 10 - w // 4, int(ix + w * 0.3), iy - 1, "f", wrap=True)
        drip = int(ix + w * 0.5)
        far.line((drip, int(iy + w * 0.85)), (drip, int(iy + w * 0.85) + 6), "w", wrap=True)
    profile(far, lambda x: 10 + 4 * periodic(x, 3) + 2 * periodic(x, 11, 1), "f")

    mid = Canvas(SCENE_W, SKY_H, ABYSS)
    for x, h in ((30, 40), (40, 24), (150, 52), (162, 30), (142, 20), (260, 36)):  # crystal shards
        w = max(4, h // 6)
        mid.polygon([(x - w, SKY_H), (x, SKY_H - h), (x + w, SKY_H)], "d", wrap=True)
        mid.line((x, SKY_H - h), (x - w + 1, SKY_H - 1), "D", wrap=True)
    for x, h in ((90, 60), (215, 48), (305, 54)):  # obsidian spires
        mid.polygon([(x - 6, SKY_H), (x - 1, SKY_H - h), (x + 1, SKY_H - h), (x + 6, SKY_H)], "t", wrap=True)
        mid.line((x + 1, SKY_H - h + 2), (x + 5, SKY_H - 1), "T", wrap=True)
    for cx in (110, 240):  # broken chains floating
        for i in range(6):
            mid.rect(cx + i * 4, 40 + i * 2, cx + i * 4 + 2, 41 + i * 2, "T", wrap=True)
    profile(mid, lambda x: 3 + 2 * periodic(x, 10) + periodic(x, 23, 2), "t")

    ground = Canvas(GROUND_TILE_W, GROUND_H, ABYSS)
    stripe_ground(ground, [], "e", "E", 16)
    for x in range(0, GROUND_TILE_W, 16):  # obsidian tiles with glowing runes
        ground.rect(x, 0, x + 14, 7, "s")
        ground.rect(x, 0, x + 14, 0, "S")
        ground.rect(x + 15, 0, x + 15, 7, "x")
    ground.rect(0, 8, GROUND_TILE_W - 1, 8, "x")
    for x, rune in ((5, ((0, 0), (1, 1), (2, 0), (1, 2), (1, 3))), (37, ((0, 0), (0, 1), (0, 2), (1, 1), (2, 2)))):
        for dx, dy in rune:
            ground.set(x + dx, 2 + dy, "r")
    for cx, cy in ((10, 18), (40, 26)):  # cracks glowing faintly
        x, y = cx, cy
        for i in range(9):
            ground.set(x, y, "r" if i == 4 else "x", wrap=True)
            x += 1
            y += rng.choice((-1, 0, 1))
    scatter(ground, "p", 10, 10, GROUND_H, 17, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(ABYSS, 70, 0.9), "ground": ground.image()}


# ---------------------------------------------------------------- Robbers' Road

ROAD = {
    "1": "#12141f", "2": "#1f2030", "3": "#33303e", "4": "#54464a", "5": "#84644e", "6": "#b08a58",
    "*": "#a0a0aa", "m": "#ead8b0", "M": "#c2ac84", "~": "#594a50",
    "f": "#5c5148", "F": "#7a6a58", "w": "#8e7c64", "q": "#463d3a",
    "d": "#1f1a1a", "D": "#443830", "t": "#171313", "b": "#6a5236", "B": "#8a6c46", "l": "#f0b050", "o": "#8a5a28",
    "k": "#6e2220", "c": "#8a8068",
    "g": "#9a8068",
    "e": "#332a22", "E": "#272019", "s": "#5a4c3c", "S": "#74634c", "x": "#1b1511", "p": "#7a6c58",
    "r": "#6a6236",
}


def road():
    """A trade road through a rocky pass: cliffs, a broken bridge, a wrecked wagon and a gibbet."""
    rng = random.Random(13)
    sky = Canvas(SCENE_W, SKY_H, ROAD)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.35)
    scatter(sky, "*", 24, 2, 44, 5)
    disc(sky, 120, 28, 9, "m", "M", light=(4, -3))
    for x0, y0, length in ((20, 58, 110), (150, 70, 120), (200, 44, 70), (60, 84, 90)):
        sky.line((x0, y0), (x0 + length, y0), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, ROAD)
    for bx, bw, bh in ((14, 46, 62), (96, 34, 44), (176, 52, 70), (268, 36, 52)):  # stepped cliffs
        top = 0
        for x in range(bx - 8, bx + bw + 9):
            edge = min(x - bx + 8, bx + bw + 8 - x)
            h = min(bh, 14 + edge * 6) + int(2 * periodic(x, 29))
            far.line((x, SKY_H - h), (x, SKY_H - 1), "F", wrap=True)
            far.set(x, SKY_H - h, "w", wrap=True)
        for y in range(SKY_H - bh + 10, SKY_H - 14, 11):  # ledges
            for x in range(bx, bx + bw):
                if dither(x, y, 0.5) and (x + y) % 13 > 3:
                    far.set(x, y, "f", wrap=True)
    for x in range(58, 100):  # a rope bridge between two of the cliffs
        t = (x - 58) / 42
        y = SKY_H - 46 + int(9 * math.sin(t * math.pi))
        if not 0.44 < t < 0.6:
            far.set(x, y, "q")
            far.set(x, y + 1, "q")
            if x % 4 == 0:
                far.line((x, y - 5), (x, y), "q")
        far.set(x, y - 5, "q")
    tower(far, 196, 11, 88, "f", rim="F", broken=True, rng=rng)  # the robbers' lookout
    far.rect(200, SKY_H - 80, 202, SKY_H - 77, "l")
    far.line((206, SKY_H - 88), (206, SKY_H - 100), "f")
    far.rect(207, SKY_H - 100, 213, SKY_H - 96, "k")
    profile(far, lambda x: 13 + 4 * periodic(x, 3, 1) + 2 * periodic(x, 10), "f")

    mid = Canvas(SCENE_W, SKY_H, ROAD)
    # A wagon tipped on its broken axle, its canvas torn.
    wx = 40
    mid.polygon([(wx, SKY_H - 8), (wx + 44, SKY_H - 17), (wx + 44, SKY_H - 26), (wx, SKY_H - 17)], "b")
    mid.line((wx, SKY_H - 17), (wx + 44, SKY_H - 26), "B")
    for i in range(0, 45, 9):
        mid.line((wx + i, SKY_H - 8 - i * 0.2), (wx + i, SKY_H - 17 - i * 0.2), "d")
    for i in range(38):  # canvas over the hoops
        h = int(17 * math.sin((i + 3) / 44 * math.pi))
        for y in range(h):
            if not (i > 22 and (i * 3 + y * 5) % 17 < 5):
                mid.set(wx + 4 + i, SKY_H - 19 - i * 0.2 - y, "c" if y > h - 3 else "f")
    for cx, cy, r in ((wx + 36, SKY_H - 10, 9),):
        for a in range(48):
            mid.set(cx + r * math.cos(a / 48 * 2 * math.pi), cy + r * math.sin(a / 48 * 2 * math.pi), "t")
            mid.set(cx + (r - 1) * math.cos(a / 48 * 2 * math.pi), cy + (r - 1) * math.sin(a / 48 * 2 * math.pi), "d")
        for a in range(4):
            dx, dy = r * math.cos(a * math.pi / 4), r * math.sin(a * math.pi / 4)
            mid.line((cx - dx, cy - dy), (cx + dx, cy + dy), "t")
    # A gibbet with an empty cage.
    gx = 142
    mid.rect(gx, SKY_H - 60, gx + 2, SKY_H - 1, "t")
    mid.line((gx, SKY_H - 60), (gx + 22, SKY_H - 60), "t", width=2)
    mid.line((gx + 2, SKY_H - 50), (gx + 11, SKY_H - 59), "t")
    mid.line((gx + 19, SKY_H - 59), (gx + 19, SKY_H - 51), "D")
    for dx in (-4, -1, 1, 4):
        mid.line((gx + 19 + dx, SKY_H - 49), (gx + 19 + dx, SKY_H - 34), "D")
    for y in (SKY_H - 50, SKY_H - 42, SKY_H - 34):
        mid.line((gx + 14, y), (gx + 24, y), "D")
    # A signpost and a lantern on it.
    px = 206
    mid.rect(px, SKY_H - 38, px + 1, SKY_H - 1, "t")
    mid.polygon([(px - 14, SKY_H - 34), (px - 10, SKY_H - 37), (px + 6, SKY_H - 37), (px + 6, SKY_H - 31), (px - 10, SKY_H - 31)], "b")
    mid.polygon([(px - 4, SKY_H - 28), (px + 13, SKY_H - 28), (px + 17, SKY_H - 25), (px + 13, SKY_H - 22), (px - 4, SKY_H - 22)], "b")
    mid.rect(px + 9, SKY_H - 19, px + 11, SKY_H - 16, "l")
    mid.line((px + 10, SKY_H - 22), (px + 10, SKY_H - 20), "t")
    for x, r in ((112, 9), (122, 6), (252, 12), (268, 8), (306, 7)):  # boulders
        for y in range(int(-r * 0.8), 1):
            half = int(math.sqrt(max(r * r - (y / 0.8) ** 2, 0)))
            mid.rect(x - half, SKY_H - 1 + y, x + half, SKY_H - 1 + y, "d", wrap=True)
            mid.rect(x - half, SKY_H - 1 + y, x - half + 1, SKY_H - 1 + y, "D", wrap=True)
    for x in (96, 236, 290):
        dead_tree(mid, x, rng, "t", 26, 40)
    profile(mid, lambda x: 3 + periodic(x, 7) + periodic(x, 22, 1), "d", rim="D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, ROAD)
    stripe_ground(ground, ["S", "S", "s", "s", "s"], "e", "E", 3)
    for x0, x1 in ((0, 26), (30, 63)):  # wheel ruts
        ground.line((x0, 2), (x1, 2), "x")
        ground.line((x0 + 3, 4), (x1 - 2, 4), "e")
    scatter(ground, "p", 20, 6, GROUND_H, 5, 0, GROUND_TILE_W)
    for x, y in ((6, 12), (26, 21), (46, 14), (56, 27)):
        ground.rect(x, y, x + 5, y + 2, "s")
        ground.rect(x + 1, y, x + 4, y, "S")
    for gx in (14, 51):
        for dx in (-1, 0, 1):
            ground.line((gx + dx, 0), (gx + dx * 2, -2 - (dx == 0)), "r")
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(ROAD, 60, 0.9), "ground": ground.image()}


# ---------------------------------------------------------------- Plague Quarter

PLAGUE = {
    "1": "#0c1112", "2": "#161d1c", "3": "#232c26", "4": "#3a4430", "5": "#5c6438", "6": "#808446",
    "*": "#7c8478", "m": "#d4d49a", "M": "#a8aa74", "~": "#3a4230",
    "f": "#454c3c", "F": "#5a6248", "w": "#c8c050", "q": "#363c32",
    "d": "#191b19", "D": "#373b30", "t": "#121312", "b": "#2a2c26", "l": "#d8d060", "k": "#7a1e1c", "c": "#6a6450",
    "o": "#6a7a28",
    "g": "#7c8a4a",
    "e": "#23231e", "E": "#1a1a17", "s": "#3c3d34", "S": "#525346", "x": "#11110f", "p": "#4a4b3c",
    "r": "#6e7c30",
}


def gabled(cv, x, w, h, key, rim, window, rng, lit=0.35):
    """A crooked townhouse with a steep gable, its upper floor jutting out."""
    base = cv.h
    top = base - h
    cv.rect(x, top + h // 2, x + w - 1, base - 1, key, wrap=True)
    cv.rect(x - 2, top, x + w + 1, top + h // 2, key, wrap=True)
    lean = rng.choice((-2, 0, 2))
    cv.polygon([(x - 4, top + 1), (x + w / 2 + lean, top - w * 0.95), (x + w + 4, top + 1)], key, wrap=True)
    cv.line((x - 4, top), (x + w / 2 + lean, top - w * 0.95), rim, wrap=True)
    cv.line((x - 2, top + h // 2), (x + w + 1, top + h // 2), rim, wrap=True)
    cv.rect(x + w - 4, top - w * 0.8, x + w - 2, top - 2, key, wrap=True)
    for wy in range(top + 4, base - 8, 11):
        for wx in range(x + 2, x + w - 3, 6):
            cv.rect(wx, wy, wx + 2, wy + 4, window if rng.random() < lit else rim, wrap=True)
            cv.line((wx + 1, wy), (wx + 1, wy + 4), key, wrap=True)


def plague():
    """A shut-up town street: crooked gables, boarded doors marked in red, a corpse cart and smoking braziers."""
    rng = random.Random(14)
    sky = Canvas(SCENE_W, SKY_H, PLAGUE)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.3)
    scatter(sky, "*", 14, 2, 36, 5)
    disc(sky, 210, 32, 12, "m", "M", light=(5, -3))
    for x0, y0, length in ((170, 30, 80), (190, 36, 60), (30, 50, 120), (240, 62, 90), (90, 76, 120)):
        for k in range(2):
            sky.line((x0 + k * 5, y0 + k), (x0 + length - k * 7, y0 + k), "~", wrap=True)

    far = Canvas(SCENE_W, SKY_H, PLAGUE)
    for x in range(4, SCENE_W, 25):
        gabled(far, x + rng.randint(-2, 2), rng.randint(14, 19), rng.randint(30, 52), "F", "f", "w", rng, 0.2)
    tower(far, 124, 13, 74, "F", rim="f", rng=rng)  # the bell tower
    far.rect(128, SKY_H - 68, 132, SKY_H - 60, "f")
    for x in range(14, SCENE_W, 34):
        gabled(far, x + rng.randint(-3, 3), rng.randint(15, 20), rng.randint(20, 32), "f", "q", "w", rng, 0.3)
    profile(far, lambda x: 10 + 2 * periodic(x, 6), "f")

    mid = Canvas(SCENE_W, SKY_H, PLAGUE)
    for x, w, h in ((6, 30, 50), (112, 34, 58), (226, 30, 46)):
        gabled(mid, x, w, h, "d", "D", "l", rng, 0.18)
        dx = x + w // 2 - 4  # a boarded door with a red cross
        mid.rect(dx, SKY_H - 19, dx + 9, SKY_H - 1, "b", wrap=True)
        mid.line((dx + 1, SKY_H - 17), (dx + 8, SKY_H - 6), "k", width=2, wrap=True)
        mid.line((dx + 8, SKY_H - 17), (dx + 1, SKY_H - 6), "k", width=2, wrap=True)
        for y in (SKY_H - 18, SKY_H - 4):
            mid.line((dx - 2, y), (dx + 11, y + 1), "D", wrap=True)
    cx = 62  # the corpse cart, bundles under a sheet
    mid.line((cx, SKY_H - 12), (cx + 38, SKY_H - 12), "t", width=2)
    mid.line((cx + 38, SKY_H - 12), (cx + 48, SKY_H - 4), "t", width=2)
    for i, r in ((8, 5), (17, 6), (27, 5)):
        for y in range(-r, 1):
            half = int(math.sqrt(r * r - y * y) * 1.5)
            mid.rect(cx + i - half, SKY_H - 14 + y, cx + i + half, SKY_H - 14 + y, "t" if y == 0 or i == 17 and y < -r + 1 else "c")
    for a in range(40):
        for r in (7, 6):
            mid.set(cx + 18 + r * math.cos(a / 40 * 2 * math.pi), SKY_H - 8 + r * math.sin(a / 40 * 2 * math.pi), "t")
    for bx in (174, 292):  # braziers burning green herbs
        for yy in range(SKY_H - 38, SKY_H - 6):
            for xx in range(bx - 14, bx + 16):
                if (xx - bx) ** 2 + (yy - SKY_H + 22) ** 2 < 150 and dither(xx, yy, 0.25):
                    mid.set(xx, yy, "o", wrap=True)
        for i, h in ((-3, 4), (-1, 8), (1, 6), (3, 4)):
            mid.line((bx + i, SKY_H - 19), (bx + i, SKY_H - 19 - h), "l", wrap=True)
        mid.rect(bx - 5, SKY_H - 19, bx + 5, SKY_H - 15, "t", wrap=True)
        for side in (-1, 1):
            mid.line((bx + side * 3, SKY_H - 15), (bx + side * 6, SKY_H - 1), "t", wrap=True)
    lx = 206  # a street lamp, out
    mid.rect(lx, SKY_H - 44, lx + 1, SKY_H - 1, "t")
    mid.rect(lx - 3, SKY_H - 52, lx + 4, SKY_H - 45, "t")
    mid.rect(lx - 1, SKY_H - 50, lx + 2, SKY_H - 47, "D")
    profile(mid, lambda x: 2 + periodic(x, 9), "d", rim="D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, PLAGUE)
    stripe_ground(ground, [], "e", "E", 3)
    for row, y in enumerate((0, 5, 10)):  # wet cobbles
        x = row * 3
        while x < GROUND_TILE_W + row * 3:
            w = min(rng.randint(6, 9), GROUND_TILE_W + row * 3 - x)
            ground.rect(x, y, x + w - 2, y + 3, "s", wrap=True)
            ground.rect(x, y, x + w - 2, y, "S", wrap=True)
            ground.rect(x + w - 1, y, x + w - 1, y + 3, "x", wrap=True)
            x += w
        ground.rect(0, y + 4, GROUND_TILE_W - 1, y + 4, "x")
    ground.line((18, 11), (34, 11), "r")  # a foul puddle
    ground.line((15, 12), (37, 12), "r")
    ground.line((20, 13), (32, 13), "r")
    scatter(ground, "p", 14, 16, GROUND_H, 5, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(PLAGUE, 95, 1.0), "ground": ground.image()}


# ---------------------------------------------------------------- Stormspire Peaks

STORM = {
    "1": "#0b0e18", "2": "#141a28", "3": "#212a3c", "4": "#344056", "5": "#4e5c76", "6": "#6e7c94",
    "m": "#e4f0ff", "c": "#a0c4f0", "~": "#1c2434", "k": "#2a3448",
    "f": "#465268", "F": "#5c6a82", "w": "#7e8ca2", "q": "#3a465a",
    "d": "#151a24", "D": "#3a465a", "t": "#10141c", "l": "#a8d0ff", "L": "#4a6e9c",
    "g": "#8a98ae",
    "e": "#252b36", "E": "#1b2029", "s": "#434c5c", "S": "#626d80", "x": "#12151c", "p": "#525c6e",
    "r": "#54645a",
}


def bolt(cv, x, y, length, rng, key="m", glow="c"):
    """A forked streak of lightning down from (x, y)."""
    for i in range(length):
        cv.set(x, y + i, key, wrap=True)
        cv.set(x + 1, y + i, glow, wrap=True)
        x += rng.choice((-2, -1, 0, 0, 1, 1)) if i % 2 else 0
        if i == length // 2:
            bx = x
            for j in range(length // 3):
                bx += rng.choice((0, 1, 1))
                cv.set(bx, y + i + j, glow, wrap=True)


def stormspire():
    """Needle peaks over a sea of cloud under a thunderhead, with iron lightning rods along the path."""
    rng = random.Random(15)
    sky = Canvas(SCENE_W, SKY_H, STORM)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.25)
    for cx, cy, r in ((20, 16, 17), (52, 10, 20), (88, 18, 15), (140, 8, 18), (176, 16, 21), (214, 10, 17), (262, 16, 19), (300, 9, 18)):
        for y in range(1, cy + r):  # rolling thunderheads, their bellies lighter
            for x in range(cx - r * 2, cx + r * 2):
                d = ((x - cx) / 1.7) ** 2 + (y - cy) ** 2
                if d < r * r:
                    sky.set(x, y, "k" if y > cy + r * 0.45 and dither(x, y, 0.7) else "~", wrap=True)
    sky.rect(0, 0, SCENE_W - 1, 11, "~")  # to the very top, which fills taller screens
    bolt(sky, 112, 26, 44, rng)
    bolt(sky, 236, 24, 34, rng)

    far = Canvas(SCENE_W, SKY_H, STORM)
    for spikes, key, rim in ((((24, 88, 15), (70, 66, 12), (128, 78, 13), (186, 102, 17), (246, 72, 13), (296, 84, 14)), "F", "w"),
            (((48, 52, 13), (100, 44, 12), (156, 60, 14), (220, 50, 13), (272, 56, 13)), "f", "F")):
        for px, h, w in spikes:
            for y in range(h):
                half = w * (y / h) ** 1.15 + 1
                jag = int(1.6 * math.sin(y // 6 * 2.4 + px))  # in ledges
                far.rect(px - half + jag, SKY_H - h + y, px + half + jag, SKY_H - h + y, key, wrap=True)
                far.set(px - half + jag, SKY_H - h + y, rim, wrap=True)
    for y in range(SKY_H - 26, SKY_H):  # the sea of cloud they stand in
        for x in range(SCENE_W):
            swell = 18 + 4 * periodic(x, 4) + 2 * periodic(x, 9, 1)
            if SKY_H - y < swell:
                far.set(x, y, "F" if SKY_H - y > swell - 2 else "f")

    mid = Canvas(SCENE_W, SKY_H, STORM)
    for x, h in ((26, 66), (182, 74)):  # lightning rods on cairns, one of them live
        mid.rect(x, SKY_H - h, x + 1, SKY_H - 1, "t")
        for k, y in enumerate(range(SKY_H - h + 6, SKY_H - h + 22, 5)):
            mid.line((x - 4 + k, y), (x + 5 - k, y), "t")
        mid.circle(x + 1, SKY_H - h - 2, 2.5, "l" if x == 182 else "D")
        if x == 182:
            for yy in range(SKY_H - h - 12, SKY_H - h + 9):
                for xx in range(x - 10, x + 13):
                    if 8 < (xx - x - 1) ** 2 + (yy - SKY_H + h + 2) ** 2 < 100 and dither(xx, yy, 0.3):
                        mid.set(xx, yy, "L")
        mid.polygon([(x - 12, SKY_H), (x - 5, SKY_H - 10), (x + 6, SKY_H - 10), (x + 13, SKY_H)], "d")
        mid.line((x - 12, SKY_H - 1), (x - 5, SKY_H - 10), "D")
    for x, h, w in ((78, 40, 20), (128, 26, 16), (246, 50, 22), (300, 28, 16)):  # leaning rocks
        lean = 6
        mid.polygon([(x - w / 2, SKY_H), (x - w / 4 + lean, SKY_H - h), (x + w / 6 + lean, SKY_H - h + 5), (x + w / 2, SKY_H)], "d", wrap=True)
        mid.line((x - w / 2, SKY_H - 1), (x - w / 4 + lean, SKY_H - h), "D", wrap=True)
    for i in range(48):  # a slack chain from the one rod to a rock
        mid.set(28 + i, SKY_H - 58 + int(16 * math.sin(i / 48 * math.pi)) + i // 2, "t" if i % 3 else "D")
    profile(mid, lambda x: 4 + 2 * periodic(x, 8) + periodic(x, 21, 2), "d", rim="D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, STORM)
    stripe_ground(ground, ["S", "s", "s"], "e", "E", 6)
    x = 0
    while x < GROUND_TILE_W:  # split slate
        w = min(rng.randint(7, 12), GROUND_TILE_W - x)
        d = rng.randint(4, 7)
        ground.rect(x, 0, x + w - 2, d, "s")
        ground.rect(x, 0, x + w - 2, 0, "S")
        ground.rect(x + w - 1, 0, x + w - 1, d, "x")
        ground.line((x, d + 1), (x + w - 1, d + 1), "x")
        x += w
    for x, y in ((8, 14), (28, 22), (47, 15), (18, 30)):
        ground.line((x, y), (x + 9, y - 1), "s")
        ground.line((x, y + 1), (x + 9, y), "x")
    scatter(ground, "p", 12, 10, GROUND_H, 8, 0, GROUND_TILE_W)
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(STORM, 95, 1.1), "ground": ground.image()}


# ---------------------------------------------------------------- Sunken Library

LIBRARY = {
    "1": "#071014", "2": "#0b1a20", "3": "#11272e", "4": "#19383e", "5": "#234c50", "6": "#306264",
    "~": "#1c4046", "L": "#0a161a", "m": "#8ad8c8", "M": "#3c7c78",
    "f": "#285054", "F": "#386668", "w": "#4e8280", "q": "#1c3c42", "h": "#3a5a48", "H": "#5a4a44", "j": "#34606e",
    "d": "#0f1c20", "D": "#24424a", "t": "#0b1518", "b": "#5a2c2c", "B": "#2e4a6a", "y": "#7a6432", "v": "#46345a", "c": "#a89c78",
    "l": "#70e0d0", "o": "#1f6c6a",
    "g": "#4c8c88",
    "e": "#14262a", "E": "#0e1c20", "s": "#264046", "S": "#38585c", "x": "#091315", "p": "#3c5a58",
    "r": "#8ad8c8",
}


def library():
    """A drowned reading hall: a cracked dome, endless shelves, floating books and glowing jars, water over the floor."""
    rng = random.Random(16)
    sky = Canvas(SCENE_W, SKY_H, LIBRARY)
    gradient(sky, ["1", "2", "3", "4", "5", "6"], curve=1.1)
    for x in range(0, SCENE_W, 64):  # coffered vaults
        for i in range(64):
            y = 34 - int(26 * math.sin(i / 64 * math.pi))
            sky.line((x + i, y), (x + i, y + 1), "L", wrap=True)
            if i % 16 == 0:
                sky.line((x + i, 1), (x + i, y), "L", wrap=True)
    cx, cy = 96, 20  # the hole in the dome, moonlight falling through the water
    for y in range(4, 38):
        for x in range(cx - 26, cx + 27):
            d = ((x - cx) / 1.5) ** 2 + (y - cy) ** 2 + 26 * math.sin(math.atan2(y - cy, x - cx) * 5)
            if d < 170:
                sky.set(x, y, "m" if d < 90 else "M")
    for i in range(5):
        for y in range(34, SKY_H):
            x = cx - 14 + i * 7 + (y - 34) * (i - 1.5) * 0.28
            for k in range(4):
                if dither(int(x) + k, y, 0.4 - (y - 34) / (SKY_H * 2.6)):
                    sky.set(x + k, y, "M", wrap=True)

    far = Canvas(SCENE_W, SKY_H, LIBRARY)
    for x in range(0, SCENE_W, 40):  # tall shelves between columns, two galleries high
        far.rect(x, 34, x + 5, SKY_H - 1, "F", wrap=True)
        far.rect(x - 1, 34, x + 6, 36, "w", wrap=True)
        far.rect(x + 8, 46, x + 37, SKY_H - 1, "f", wrap=True)
        for y in range(52, SKY_H - 12, 9):
            far.line((x + 9, y + 6), (x + 36, y + 6), "F", wrap=True)
            bx = x + 10
            while bx < x + 35:
                w = rng.randint(1, 3)
                if rng.random() < 0.82:
                    far.rect(bx, y + rng.randint(0, 2), min(bx + w - 1, x + 35), y + 5, rng.choice(("q", "h", "H", "j", "q")), wrap=True)
                bx += w + (rng.random() < 0.3)
    far.rect(0, 88, SCENE_W - 1, 90, "w")  # the gallery's floor and rail
    for x in range(0, SCENE_W, 5):
        far.line((x, 82), (x, 88), "F")
    far.line((0, 82), (SCENE_W - 1, 82), "w")
    for y in range(SKY_H - 14, SKY_H):  # still water
        for x in range(SCENE_W):
            far.set(x, y, "w" if (y * 13 + x // 7) % 9 == 0 and periodic(x, 5, y) > 0.3 else "f")

    mid = Canvas(SCENE_W, SKY_H, LIBRARY)
    for x, w, lean in ((20, 34, 0), (196, 38, 14)):  # great bookcases, one toppling
        h = 82 if not lean else 62
        for y in range(h):
            dx = int(lean * (1 - y / h))
            mid.rect(x + dx, SKY_H - h + y, x + dx + w, SKY_H - h + y, "t", wrap=True)
            mid.set(x + dx, SKY_H - h + y, "D", wrap=True)
        for y in range(5, h - 8, 13):
            dx = int(lean * (1 - (y + 8) / h))
            bx = 3
            while bx < w - 3:
                bw = rng.randint(2, 4)
                if rng.random() < 0.8:
                    for yy in range(y + rng.randint(0, 3), y + 10):
                        mid.rect(x + dx + bx, SKY_H - h + yy, x + dx + min(bx + bw - 1, w - 3), SKY_H - h + yy, "bByvD"[(bx * 7 + y) % 5], wrap=True)
                bx += bw + 1
            mid.line((x + dx + 1, SKY_H - h + y + 10), (x + dx + w - 1, SKY_H - h + y + 10), "D", wrap=True)
    for x, y in ((82, 74), (110, 52), (150, 82), (172, 46), (276, 66), (300, 88)):  # open books adrift
        mid.line((x - 5, y - 2), (x, y), "c", width=2)
        mid.line((x, y), (x + 5, y - 2), "c", width=2)
        mid.line((x - 5, y + 1), (x, y + 2), "b")
        mid.line((x, y + 2), (x + 5, y + 1), "b")
    for x, h in ((128, 34), (266, 40)):  # lamps of glowing water on stands
        for yy in range(SKY_H - h - 14, SKY_H - h + 12):
            for xx in range(x - 13, x + 14):
                if (xx - x) ** 2 + (yy - SKY_H + h) ** 2 < 150 and dither(xx, yy, 0.3):
                    mid.set(xx, yy, "o")
        mid.rect(x, SKY_H - h, x, SKY_H - 1, "t")
        mid.line((x - 5, SKY_H - 2), (x + 5, SKY_H - 2), "t", width=2)
        mid.circle(x + 0.5, SKY_H - h, 3.2, "l")
        mid.rect(x - 2, SKY_H - h - 5, x + 2, SKY_H - h - 4, "t")
    for x in (72, 160, 246):  # heaps of ruined books
        for i in range(7):
            bx, by = x + rng.randint(-9, 7), SKY_H - 2 - rng.randint(0, 5)
            mid.rect(bx, by, bx + 6, by + 1, "bByv"[i % 4])
    profile(mid, lambda x: 2 + periodic(x, 9), "d", rim="D")

    ground = Canvas(GROUND_TILE_W, GROUND_H, LIBRARY)
    stripe_ground(ground, ["S", "s", "s", "x"], "e", "E", 14)
    for y in range(4, GROUND_H):  # mosaic floor under a film of water
        for x in range(GROUND_TILE_W):
            if x % 16 == 0 or (y - 4) % 8 == 0:
                ground.set(x, y, "x")
            elif (x // 16 + (y - 4) // 8) % 2 == 0:
                ground.set(x, y, "s")
    for x0, y in ((4, 1), (30, 1), (50, 6), (12, 11), (38, 17), (6, 25), (46, 29)):  # glints
        ground.line((x0, y), (x0 + 5, y), "r" if y < 8 else "p")
    return {"sky": sky.image(), "far": far.image(), "mid": mid.image(),
            "fog": fog(LIBRARY, 60, 0.8), "ground": ground.image()}


# The order the knight travels through them is in scripts/systems/biomes.gd.
BIOMES = {
    "kingswood": kingswood,
    "warrens": warrens,
    "road": road,
    "blightwood": blightwood,
    "mire": mire,
    "frostpass": frostpass,
    "plague": plague,
    "bonewaste": bonewaste,
    "stormspire": stormspire,
    "emberhold": emberhold,
    "library": library,
    "cathedral": cathedral,
    "abyss": abyss,
}
