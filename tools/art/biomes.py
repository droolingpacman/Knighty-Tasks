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


# The order the knight travels through them is in scripts/systems/biomes.gd.
BIOMES = {
    "kingswood": kingswood,
    "warrens": warrens,
    "blightwood": blightwood,
    "mire": mire,
    "frostpass": frostpass,
    "bonewaste": bonewaste,
    "emberhold": emberhold,
    "cathedral": cathedral,
    "abyss": abyss,
}
