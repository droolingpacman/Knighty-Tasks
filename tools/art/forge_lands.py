"""The fourteen lands the knight crosses, painted with the forge's kit (forge_scene.py).

    python3 tools/art/forge_lands.py                    writes assets/sprites/world/<land>/, and the library's flying books
    python3 tools/art/forge_lands.py --preview OUT.png  every land with the knight and its first enemy (docs/screenshots/biomes.png)
    python3 tools/art/forge_lands.py OUT.gif            the library with its books flying, large

A land is five layers: sky (still), far and mid (they slide by, the far one slower), fog, and the ground, a tile of road. scripts/systems/biomes.gd says which chapters show which.

Each keeps what made it itself: its colors, where its moon hangs, and the things the game's lines speak of. `LANDS` gives a land's five layers by its id.
"""

import json
import math
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

from forge import Piece, ball, box, cone, plate, ring, rod, shard, tube
from forge_scene import GROUND_H, GROUND_TILE_W, SCENE_W, SKY_H, Layer, between, fog, lost, piece, ramp

H = 137


def floor(tones, seed, dark=0.5):
    """The earth under the road: beds of it, each a shade darker than the one above, with an uneven line between."""
    g = Layer(GROUND_TILE_W, GROUND_H, seed)
    bed = g.y + 3.4 * (g.noise(21, 1e6, 1) - 0.5) + 1.6 * (g.noise(7, 1e6, 2) - 0.5)
    level = np.searchsorted(np.array([9.0, 15, 20, 28]), bed)
    v = 0.6 - dark * level / 4.5 + (g.noise(5, 2, 3) - 0.5) * 0.2 + 0.07 * np.isin(np.round(bed), (9, 15, 20, 28))
    g.tone(g.a >= 0, v, tones, 0.2)
    return g


def stones(g, count, tones, seed, top=7, size=(3, 7)):
    """Stones lying in it, a few large with small ones by them, lit on top, each with its own shade below."""
    r = np.random.default_rng((seed, count))
    for i in range(count):
        big = i % 4 == 0
        if big:
            cx, cy = i / count * g.w + r.uniform(0, 12), top + 4 + (g.h - top - 7) * ((i // 4 * 0.55 + r.uniform(0, 0.4)) % 1)
        w = r.uniform(0.75, 1.25) * size[1] if big else r.uniform(size[0], size[0] + 1.6)
        x, y = (cx, cy) if big else (cx + r.uniform(5, 11) * r.choice((-1, 1)), min(g.h - 1, cy + r.uniform(-3, 3)))
        g.paint(g.box(x - w / 2, y, x + w / 2 + 1, y + 1), tones[0], 0.7)
        g.boulder(x, y, w, w * 0.55, tones[1:], seed + i)


def threads(g, places, color, seed, long=14):
    """Fine roots hanging down through it."""
    r = np.random.default_rng(seed)
    for x, y in places:
        for k in range(int(long * r.uniform(0.6, 1.2))):
            g.dot(x, y + k * 0.8, color, 1 - k / long * 0.7)
            x += r.choice((-1, 0, 0, 1)) * 0.8
            if k in (4, 8):
                side = r.choice((-1, 1))
                for q in range(1, 4):
                    g.dot(x + side * q, y + k * 0.8 + q * 0.5, color, 0.6)


def tufts(g, tones, count, seed, tall=4):
    """Grass at the road's very edge."""
    r = np.random.default_rng(seed)
    for i in range(count):
        x = r.uniform(0, g.w)
        for k in range(3):
            g.line((x + k, 1), (x + k + r.uniform(-1, 1), -1), tones[k % len(tones)])


# ---------------------------------------------------------------- The Kingswood

def kingswood():
    sky = Layer(seed=11)
    sky.sky(ramp("#0c1420 #15242f #223a3e #3c5242 #77743f #b98f49 #e0b45c", 15), 1.35, 122)
    sky.stars(46, ramp("#c8d0c4")[0])
    sky.moon(236, 34, 11, ramp("#a8935e #cdbb84 #e8dcae #f8f0cc"), ramp("#d8cf9a")[0], 0.3)
    sky.clouds(56, 98, ramp("#5d6546 #857a48 #b3924e #d8b264"), 0.6, 90, 7, 5, True)

    far = Layer(seed=12)
    warm = ramp("#c29c52")[0]
    back = 33 + 12 * far.wave(80, 1)
    far.woods(back, between(ramp("#46583c #566640 #687447 #7f8450"), warm, 0.14), 4.5, 2, 5)
    lamp, shakes = ramp("#ffd27a")[0], between(ramp("#40402e #5a5034 #74613c #8f7848"), warm, 0.08)
    timber = between(ramp("#3a3626 #4e4630 #665a3a #83734a"), warm, 0.1)
    cx, deck = 98, H - 65  # The foresters' lookout: a cabin up on four long legs, all of it timber.
    for a, b in ((-13, -7), (13, 7), (-6, -3), (6, 3)):
        far.limb([[(cx + a, H - 18, 1.3 if abs(a) > 6 else 0.7), (cx + b, deck, 1.1 if abs(a) > 6 else 0.6)]], timber, 0.3, a + 20, 0.5 if a < 0 else 0.3)
    for low, high in ((20, 35), (35, 50), (50, 64)):  # Braces, crossed between the outer legs.
        wide = lambda up: 13 - 6 * (up - 18) / 47
        for side in (-1, 1):
            far.line((cx - side * wide(low), H - low), (cx + side * wide(high), H - high), timber[1 if side > 0 else 0])
        far.line((cx - wide(high), H - high), (cx + wide(high), H - high), timber[2])
    far.tone(far.box(cx - 8, deck - 14, cx + 8, deck - 2), 0.6 - 0.035 * far.dx(cx) - 0.25 * ((far.x - cx) % 4 < 1), timber)
    for x0, x1 in ((-6, -3), (-1, 2), (4, 6)):  # Windows all the way round, to see smoke from.
        far.paint(far.box(cx + x0, deck - 12, cx + x1, deck - 8), lamp)
    far.glow(cx, deck - 10, 15, lamp, 0.32)
    far.tone(far.box(cx - 12, deck - 1, cx + 12, deck + 1), 0.9 - 0.3 * (far.y - deck + 1) - 0.015 * far.dx(cx), timber)
    far.tone(far.box(cx - 12, deck - 5, cx + 12, deck - 5) | (far.box(cx - 12, deck - 5, cx + 12, deck - 1) & ((far.x - cx) % 6 < 1)), 0.75 - 0.02 * far.dx(cx), timber)
    eave = deck - 14  # A low roof of shakes, wide over the gallery.
    far.tone(far.inside([(cx - 14, eave + 1), (cx - 4, eave - 9), (cx + 4, eave - 9), (cx + 14, eave + 1)]), 0.72 - 0.03 * far.dx(cx) - 0.25 * ((far.y - eave) % 3 < 1), shakes)
    far.line((cx + 4, eave - 10), (cx + 4, eave - 15), timber[0])
    far.line((cx + 5, eave - 15), (cx + 8, eave - 14), timber[2])
    far.haze(warm, 92, 128, 0.3)
    far.woods(15 + 10 * far.wave(60, 7), ramp("#33422f #3f5036 #4e603d #637346"), 6, 8, 4)
    far.haze(ramp("#7a7a48")[0], 112, 137, 0.35)

    mid = Layer(seed=13)
    bark = ramp("#0f120f #191b14 #26241a #3a3322 #5a4c2e")
    leaf = ramp("#10180f #1a2615 #28381b #3b4d22 #56652b #7f8238")
    # Old and young, near one another and apart. The last of each is its treetop's own outline (`treetop`).
    for x, tall, wide, r, s, lean, high, masses in (
        (54, 62, 21, 3.3, 5, 0.06, 17, ((0, 44, 18, 11), (-4, 53, 13, 9), (8, 50, 11, 8))),  # Young, small and round.
        (240, 80, 29, 4.8, 7, 0.08, 20, ((-14, 57, 17, 10), (4, 62, 21, 14), (13, 71, 18, 13))),  # Heaped up on one side.
        (14, 96, 36, 5.6, 1, -0.05, 24, ((-4, 66, 28, 13), (-3, 82, 25, 17), (0, 98, 17, 13), (-1, 107, 11, 7))),  # Tall, narrowing upward.
        (174, 106, 42, 7, 2, -0.02, 32, ((-27, 69, 22, 13), (24, 73, 22, 14), (0, 80, 34, 20), (-9, 95, 22, 13)))):  # Broad and spreading.
        top = x + lean * tall
        mid.crown(top + 3, H - tall * 0.7, wide * 0.8, high * 0.75, leaf[:3], s + 20, 12)
        tips = mid.oak(x, H - 3, tall, r, bark, s, lean)
        mid.leaves([(a, b, wide * 0.24, wide * 0.18) for a, b in tips], leaf, s + 60)
        mid.treetop(top, H, masses, leaf, s, (4 + wide * 0.05, 6.5 + wide * 0.11), low=0.14)
    for x in (96, 262):  # The foresters' fence.
        for k in range(4):
            mid.limb([[(x + k * 11, H, 1.5), (x + k * 11 + (-1) ** k * 0.6, H - 15, 1.2)]], bark, 0.5, k)
        for y in (12, 6):
            mid.limb([[(x - 4, H - y + 1, 0.9), (x + 17, H - y - 0.6, 1.0), (x + 37, H - y + 0.8, 0.9)]], bark, 0.4, y)
    bush = [(x + dx, H - 3 - 3 * (dx % 3 == 0), 5, 4.4) for x in (84, 124, 140, 214, 304) for dx in (-7, 0, 6)]
    mid.leaves(bush, leaf[:5], 31)
    mid.hills(3 + 3 * mid.wave(20, 3), leaf[:4], 0.5)
    mid.grass(3, leaf[1:5], (4, 9), 1.6, 4)
    for x, w in ((14, 14), (54, 9), (174, 18), (240, 13)):  # Grass grown over the roots.
        for k in np.arange(-w, w, 1.7):
            h = 0.6 + 4.5 * (abs(k) / w) ** 1.6 + mid.rng.uniform(0, 1.5)
            mid.line((x + k, H - 1), (x + k + mid.rng.uniform(-1, 1), H - 2 - h), leaf[int(mid.rng.integers(2, 5))])
    for x in (40, 146, 152, 288):  # Toadstools.
        mid.line((x, H - 2), (x, H - 5), ramp("#b8a888")[0])
        mid.paint(mid.box(x - 2, H - 7, x + 2, H - 6) | mid.box(x - 1, H - 8, x + 1, H - 8), ramp("#8a3a28")[0])
        mid.dot(x - 1, H - 7, ramp("#d8b890")[0])

    g = floor(ramp("#17100b #20170f #2c2015 #3a2b1b #4a3824"), 14)
    path = 4 + 2 * g.wave(12, 5)
    g.tone(g.y < path, 0.75 - 0.1 * g.y + (g.noise(4, 2, 6) - 0.5) * 0.5, ramp("#3a2b1b #523f28 #6a5334 #826a42"))
    g.tone(g.y < 1.4 + 2.2 * g.wave(6, 7), 0.8 - 0.25 * g.y + (g.noise(2, 2, 8) - 0.5) * 0.5, ramp("#2c3a1a #43552a #5f7230 #82893c"))
    threads(g, ((8, 8), (27, 7), (51, 8)), ramp("#5c4a30")[0], 3)
    stones(g, 8, ramp("#120c08 #2f2619 #4a3d2a #66573a #857349"), 3)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#c9b878", 0.2, 3), "ground": g.image()}


# ---------------------------------------------------------------- The Robbers' Road

def road():
    sky = Layer(seed=21)
    sky.sky(ramp("#10121d #1d1f30 #332f40 #57464e #8c6650 #c4935a #e6b870", 15), 1.35, 124)
    sky.stars(40, ramp("#c4c2cc")[0])
    sky.moon(120, 28, 10, ramp("#a8906a #cdb58c #ead8b0 #faf0d0"), ramp("#d8c49a")[0], 0.28)
    sky.clouds(46, 96, ramp("#4d4350 #75585a #a5785c #d0a068"), 0.59, 110, 7, 6, True)

    far = Layer(seed=22)
    air = ramp("#b98d62")[0]
    pale = between(ramp("#584a48 #6d5b52 #87705d #a2876a #bfa27c"), air, 0.3)
    for x0, x1, tall, s in ((60, 98, 50, 1), (158, 176, 26, 2), (232, 262, 46, 3)):
        far.cliff(x0, x1, tall, pale, s, columns=6)
    far.haze(air, 85, 130, 0.45)
    stone = ramp("#3f3536 #534540 #6d5a4b #8b7359 #ad9068")
    for x0, x1, tall, s in ((8, 60, 72, 4), (174, 232, 78, 6), (268, 306, 62, 7)):
        far.cliff(x0, x1, tall, stone, s)
    left, right = 226, 274
    ends = [int(np.argmax(far.a[:, x] > 0)) for x in (left, right)]  # Where each rock's top is.
    wood, fire = ramp("#231a1a #3c2c26 #5c4636 #7d6148"), ramp("#ffc766")[0]
    # The robbers have no tower: they live in the rock, in rooms cut into its face, with ladders from one to the next.
    for x, y, w, h in ((189, 62, 3, 7), (201, 66, 2, 5), (215, 60, 3, 6), (194, 41, 3, 7), (212, 38, 2, 5), (222, 44, 2, 5)):
        hole = far.pointed(x, w, H - y - h + 3, H - y)
        far.paint(far.pointed(x, w + 1, H - y - h + 3, H - y), stone[0])
        far.paint(hole, between(stone[0], fire, 0.6))
        far.paint(hole & (far.y > H - y - h * 0.6) & (np.abs(far.dx(x)) < w - 0.6), fire)
        far.glow(x, H - y - 3, 9, fire, 0.3)
        far.tone(far.box(x - w - 2, H - y + 1, x + w + 2, H - y + 1), 0.8 + 0 * far.x, wood)  # A sill of planks,
        for side in (-1, 1):  # on two pegs.
            far.dot(x + side * w, H - y + 2, wood[0])
    for x, low, high in ((195, 41, 63), (216, 38, 60), (207, 64, 79), (190, 20, 41)):
        for side in (-1.5, 1.5):
            far.line((x + side - 1, H - low), (x + side + 1, H - high), wood[0 if side > 0 else 2])
        for y in range(low + 2, high, 3):
            far.line((x - 1, H - y), (x + 1, H - y), wood[3])
    top = H - 76  # Their lookout on top: hides over crooked poles, and the flag.
    far.limb([[(190, top, 0.8), (194, top - 15, 0.7)], [(208, top, 0.8), (205, top - 13, 0.7)]], wood, 0.3, 4)
    far.tone(far.inside([(185, top + 1), (193, top - 13), (206, top - 11), (201, top - 2), (195, top - 4), (191, top + 1)]), 0.8 - 0.035 * far.dx(190) - 0.25 * (np.abs((far.dx(193) + 0.5 * (far.y - top)) % 5) < 1), ramp("#33262a #57413a #7d6048 #a07e58"), 0.2)
    far.glow(200, top - 1, 13, fire, 0.4)
    far.paint(far.box(199, top - 2, 200, top) | far.box(200, top - 4, 200, top), fire)
    far.limb([[(213, top + 2, 0.9), (212, top - 20, 0.8), (213, top - 36, 0.6)]], wood, 0.3, 6)
    for y in range(8):
        far.line((214, top - 36 + y), (226 - abs(y - 4) + y % 2, top - 36 + y + 1), ramp("#a03a30" if y < 4 else "#74262a")[0])
    # The bridge from the hideout's rock to the next: it still hangs from both, with planks gone and its hand rope snapped.
    rope, plank = ramp("#2e2628")[0], ramp("#a88a64")[0]
    for x, top in zip((left, right), ends):
        far.tone(far.box(x - 1, top - 9, x, top + 1), 0.7 - 0.5 * (far.x >= x), ramp("#2e2628 #5c4838"), 0)
    for x in range(left + 1, right - 1):
        t = (x - left) / (right - left)
        y = round(ends[0] + (ends[1] - ends[0]) * t + 9 * math.sin(t * math.pi))
        far.dot(x, y, rope)
        if (x - left) % 4 != 3 and not (19 < x - left < 24 or 31 < x - left < 36):
            far.dot(x, y - 1, plank)
        if not 0.42 < t < 0.7:
            far.dot(x, y - 7, rope)
            if (x - left) % 6 == 0:
                far.line((x, y - 7), (x, y), rope)
        elif x in (left + 21, left + 33):  # The snapped ends, hanging.
            far.line((x, y - 7), (x, y + 4), rope)
    far.hills(13 + 9 * far.wave(50, 9), ramp("#41373a #524543 #65544b #7c6654"), 0.5)
    far.haze(ramp("#a07a5a")[0], 112, 137, 0.35)

    mid = Layer(seed=23)
    dark = ramp("#120e0f #1d1717 #2b2220 #40332a #5e4b39")
    for x, tall, s in ((20, 58, 1), (243, 70, 2), (300, 56, 3)):
        mid.tree(x, H - 2, tall, 3, dark, s, 0.9, 5)
    mid.limb([[(182, H, 2.2), (181, H - 40, 1.9), (182, H - 66, 1.7)], [(184, H - 64, 1.5), (156, H - 65, 1.2)], [(181, H - 50, 1), (169, H - 64, 0.9)]], dark, 0.6, 5)
    iron = dark[3]  # The gibbet's cage.
    mid.line((160, H - 64), (160, H - 56), iron)
    for dx in (-5, -2, 2, 5):
        mid.line((160 + dx * 0.4, H - 56), (160 + dx, H - 51), iron)
        mid.line((160 + dx, H - 51), (160 + dx, H - 35), iron)
        mid.line((160 + dx, H - 35), (160 + dx * 0.4, H - 32), iron)
    for y in (51, 43, 35):
        mid.line((155, H - y), (165, H - y), dark[4])
    mid.limb([[(224, H, 1.9), (223, H - 26, 1.7), (223.5, H - 46, 1.6)]], dark, 0.6, 8)  # A signpost, its boards still pointing.
    for y, a, b, tip in ((42, -3, 15, 1), (33, -14, 4, -1), (24, -3, 13, 1)):
        up = 1.4 if tip > 0 else -1.0
        x0, x1 = 223 + a, 223 + b
        nose = (x1 + 4, H - y - up + 2.5) if tip > 0 else (x0 - 4, H - y + up + 2.5)
        board = [(x0, H - y + (up if tip > 0 else 0)), (x1, H - y - (up if tip > 0 else -up))] + ([nose] if tip > 0 else []) + [(x1, H - y + 5 - (up if tip > 0 else -up)), (x0, H - y + 5 + (up if tip > 0 else 0))] + ([nose] if tip < 0 else [])
        mid.tone(mid.inside(board), 0.95 - 0.12 * (mid.y - H + y) + (mid.noise(7, 1.1, y) - 0.5) * 0.4, dark[1:], 0.2)
        mid.dot(223, H - y + 2, dark[0])
    for x, w, h in ((32, 18, 10), (128, 13, 8), (256, 26, 16), (272, 15, 9), (312, 14, 9), (4, 18, 10)):
        mid.boulder(x, H, w, h, dark[1:], x)
    mid.hills(3 + 3 * mid.wave(22, 3), dark[:4], 0.5)
    dry = ramp("#2b2618 #453d24 #655a34")
    mid.grass(3, dry, (4, 9), 2.2, 4)
    # A wagon that never got through: seen from its side, down on the axle where a wheel came off.
    def wheel(x, y, rad, tilt=0.0, wide=1.0):
        dx, dy = mid.dx(x) / wide, mid.y - y
        d, a = np.hypot(dx, dy), np.arctan2(dy, dx) + tilt
        mid.tone((d < rad) & (d >= rad - 2), 0.5 - 0.06 * (dx + dy), ramp("#15100e #2e2219 #5a462f #86694a"), 0)
        mid.tone((d < rad - 1.6) & (np.abs((a * 8 / (2 * math.pi)) % 1 - 0.5) > 0.5 - 0.85 / np.maximum(d, 1.4)), 0.4 - 0.04 * dx, ramp("#0b0808 #1a1310 #3a2c20"), 0)
        mid.tone(d < 1.7, 0.8 - 0.1 * dy, dark[1:], 0)

    def bed(x, y):
        """A spot on the wagon, `x` along it and `y` up from its floor, as it leans."""
        return 122 + x * 0.985 + y * 0.12, H - 14 + x * 0.16 - y * 0.985

    canvas = ramp("#2c2322 #453932 #665747 #857259")
    hoops = (-19, -7, 5, 17)
    for x in hoops:  # Hoops, the canvas torn off the front half.
        mid.limb([[(*bed(x, 6), 0.8), (*bed(x - 1, 17), 0.8), (*bed(x, 23), 0.8)]], dark[1:], 0.2, x + 30)
    top = [bed(x, 23 - 1.8 * abs(math.sin((x + 19) / 12 * math.pi))) for x in range(-20, 10)] + [bed(12, 19), bed(8, 17), bed(11, 13), bed(5, 11), bed(7, 5)]
    cloth = mid.inside(top + [bed(-20, 5)])
    along = mid.dx(122) + 0.12 * (mid.y - H + 14)
    mid.tone(cloth, 0.95 - 0.03 * (mid.y - H + 34) - 0.3 * (np.abs((along + 19) % 12) < 1.2) + 0.12 * np.cos((along + 19) / 12 * 2 * math.pi), canvas, 0.2)
    mid.tone(mid.inside([bed(-21, 6), bed(15, 6), bed(15, 0), bed(-21, 0)]), 0.1 + 0 * mid.x, dark, 0)
    for k, y in enumerate((6, 2.8)):  # Its side boards, one sprung loose.
        edge = [bed(-22, y + 1.6), bed(22 - 6 * k, y + 1.6), bed(22 - 6 * k, y - 1.6), bed(-22, y - 1.6)]
        mid.tone(mid.inside(edge), 0.72 - 0.22 * k + (mid.noise(9, 1.2, 5 + k) - 0.5) * 0.4, dark, 0.2)
    mid.tone(mid.inside([bed(-22, 1), bed(22, 1), bed(22, -1.4), bed(-22, -1.4)]), 0.3 + 0 * mid.x, dark, 0)
    for x in (-21, -3, 14):
        mid.limb([[(*bed(x, -1), 0.8), (*bed(x, 8), 0.8)]], dark[1:], 0.2, x + 30)
    mid.limb([[(*bed(21, -1), 1.1), (*bed(33, -5), 1.0), (*bed(42, -4), 0.8)]], dark[1:], 0.4, 4)  # Its shaft, in the dirt.
    wheel(108, H - 8, 8)
    wheel(158, H - 7, 7.4, 0.4, 0.62)
    mid.boulder(144, H - 1, 12, 8, dark[1:], 3)  # What broke it.
    mid.tone((mid.y > H - 3 - 1.5 * mid.wave(5, 8)) & (np.abs(mid.dx(126)) < 46), 0.6 + (mid.noise(4, 1.5, 9) - 0.5) * 0.6, dark[:4])
    for x in (96, 99, 116, 136, 149, 163, 219, 230):  # It has grown up round what was left here.
        for k in range(4):
            mid.line((x + k, H), (x + k * 1.6 - 1.5, H - mid.rng.uniform(4, 9)), dry[int(mid.rng.integers(3))])

    g = floor(ramp("#15100d #1f1813 #2c231b #3b3025 #4d3f30"), 24)
    g.tone(g.y < 5 + 2 * g.wave(14, 5), 0.8 - 0.1 * g.y + (g.noise(4, 1.6, 6) - 0.5) * 0.5, ramp("#40342a #5a4b3a #786650 #9a8465"))
    for y in (2, 4):  # Wheel ruts.
        g.paint((g.y == y) & (g.noise(9, 1e6, 9 + y) > 0.3), ramp("#2a211a")[0], 0.8)
    stones(g, 11, ramp("#100c0a #33291f #524636 #74644c #978364"), 3)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#c9a07a", 0.22, 4), "ground": g.image()}


# ---------------------------------------------------------------- Frostfang Pass

def frostpass():
    sky = Layer(seed=41)
    sky.sky(ramp("#060a15 #0b1424 #142238 #203650 #345370 #5c7f9a #90b0c4", 15), 1.4, 126)
    sky.stars(90, ramp("#d8e4f0")[0], 78)
    for band, tall, s, col in ((40, 26, 1, "#3f9c86"), (32, 30, 2, "#5fcf9e"), (46, 16, 3, "#6a7fd0")):  # Curtains of light.
        foot = band + 16 * (sky.wave(110, s, 1) - 0.5) + 9 * (sky.wave(34, s + 5, 1) - 0.5)
        up = foot - sky.y
        fold = 0.45 + 0.55 * sky.wave(5, s + 9, 2)
        t = np.where(up >= 0, np.clip(1 - up / (tall * (0.6 + fold * 0.6)), 0, 1) ** 1.3 * fold, np.clip(1 + up / 7, 0, 1) ** 2 * fold)
        sky.paint((t > 0) & (sky.y > 1), ramp(col)[0], np.floor(t * 6 + 0.5 + sky.bayer * 0.6).clip(0, 6) / 6 * 0.55)
    sky.moon(270, 22, 7, ramp("#8fa2b8 #b8c8d8 #e0e8f0 #ffffff"), ramp("#a8c4dc")[0], 0.35)

    far = Layer(seed=42)
    air = ramp("#6a88a2")[0]
    rock, snow = ramp("#33465e #435a74 #587089 #7088a0"), ramp("#657d98 #8199b0 #a2b8ca #c8d9e5")
    pale, cap = between(rock, air, 0.5), between(snow, air, 0.42)
    far.massif(98, [(-70, 0), (-52, 40), (-40, 58), (-31, 50), (-18, 66), (-11, 61), (4, 82), (17, 58), (29, 65), (52, 30), (70, 0)], pale, cap, 0.7, 1)  # The range behind.
    far.massif(236, [(-74, 0), (-56, 44), (-46, 50), (-34, 44), (-12, 68), (2, 60), (12, 64), (30, 40), (48, 46), (62, 28), (78, 0)], pale, cap, 0.7, 2)
    far.haze(air, 70, 120, 0.45)
    far.massif(24, [(-58, 0), (-42, 38), (-30, 48), (-16, 80), (-9, 84), (-3, 79), (4, 81), (18, 56), (27, 60), (44, 24), (60, 0)], rock, snow, 0.6, 3)  # Blunt, two horns on it.
    far.massif(148, [(-74, 0), (-50, 36), (-38, 46), (-31, 42), (-21, 71), (-16, 67), (-5, 104), (0, 113), (5, 103), (12, 82), (22, 74), (31, 79), (46, 50), (58, 40), (78, 0)], rock, snow, 0.6, 4)  # The Fang, hooked.
    far.massif(258, [(-64, 0), (-46, 40), (-33, 64), (-26, 60), (-12, 76), (-6, 72), (8, 93), (16, 84), (22, 86), (38, 48), (48, 42), (64, 0)], rock, snow, 0.6, 5)  # A saw of a ridge.
    far.haze(ramp("#587690")[0], 84, 128, 0.75)
    far.hills(13 + 7 * far.wave(60, 4), ramp("#4c647c #5d768e #748ea4 #90a9bc"), 0.3)
    for i in range(46):
        x = i * 7 + far.rng.uniform(-3, 3)
        far.spruce(x, H - 6 - 5 * far.wave(60, 4)[int(x) % 320], far.rng.uniform(13, 24), 8, ramp("#38506a #48627c #5c7890"), None, i)

    mid = Layer(seed=43)
    dark, cold = ramp("#080d15 #0f1822 #182632 #263844"), ramp("#5f7890 #8aa2b6 #b4c8d6 #dfeaf0")
    dull = ramp("#4a627a #6a859c #92adc0 #b8d0dc")
    for i, x in enumerate((6, 34, 108, 126, 190, 214, 268, 309)):
        mid.spruce(x + mid.rng.uniform(-3, 3), H - 2, mid.rng.uniform(36, 62), mid.rng.uniform(19, 26), dark, dull, i, 0.36)
    icy = ramp("#1c3a52 #2a5470 #3f7590 #5f9ab0 #8cc4d4 #c4e8f0")
    for x, k, flip in ((80, 1.0, 1), (240, 0.8, -1)):  # Ice, grown up out of the snow.
        mid.glow(x, H - 14, 26 * k, ramp("#78c4e0")[0], 0.3)
        for dx, tall, wide, lean in ((-8, 19, 5, -6), (8, 23, 5.5, 6), (-3, 30, 6.5, -4), (3, 37, 8, 2), (12, 15, 4, 7)):
            mid.crystal(x + dx * k * flip, H - 2, tall * k, wide * k, lean * k * flip, icy)
    mid.hills(5 + 5 * mid.wave(34, 3), cold, 0.25, light=3)
    mid.boulder(150, H, 16, 8, dark, 5)
    mid.boulder(290, H, 20, 10, dark, 6)
    mid.tone(mid.box(143, H - 8, 156, H - 6) & (mid.a > 0), mid.noise(4, 2, 7) + 0.2, cold)

    g = floor(ramp("#12161d #1a2029 #252d38 #323c48 #434f5c"), 44)
    g.broken(ramp("#10141b #1a212b #252e3a #33404e #475664"), 8, 11, 8, 5, seams=ramp("#1e3a4c #2f5a70 #4d8296"))
    drift = 6 + 4 * g.wave(20, 5)
    g.tone(g.y < drift, 0.95 - 0.1 * g.y + (g.noise(7, 2, 6) - 0.5) * 0.4, cold)
    g.paint((g.y >= drift) & (g.y < drift + 1), ramp("#0c1016")[0], 0.6)
    for x in (9, 25, 41, 57):  # Someone went before.
        g.paint(g.box(x, 2, x + 2, 2) | g.box(x + 6, 4, x + 8, 4), ramp("#5c748c")[0])
    stones(g, 8, ramp("#0a0d12 #2a333e #3e4a57 #566473 #a4b6c4"), 3, 10)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#d4e2ec", 0.3, 5), "ground": g.image()}


# ---------------------------------------------------------------- The Goblin Warrens

def burrow(g, x, foot, r, wood, light=None, ajar=False):
    """A round door in a hillside: a frame of crooked wood, and either planks or firelight behind it."""
    dx, dy = g.dx(x), g.y - (foot - r)
    d = np.hypot(dx, dy * 0.95)
    below = g.y <= foot
    if light is not None:
        g.lit(x, foot - r, r * 3.4, light, 0.4)
    g.tone((d <= r + 1.6) & below, 0.55 - 0.3 * dx / r + 0.2 * (np.arctan2(dy, dx) * 4 % 1 < 0.75) - 0.2, wood, 0.2)
    g.paint((d <= r) & below, wood[0] if light is None else light)
    if light is None:
        g.tone((d <= r - 0.6) & below, 0.34 + 0.2 * (dx % 3 < 2) - 0.12 * dx / r, wood, 0.2)
        g.dot(x + r * 0.4, foot - r * 0.9, wood[-1])
    else:
        g.paint((d <= r) & below & (d > r * 0.72), between(light, wood[0], 0.4))
        if ajar:
            g.tone((d <= r) & below & (dx < -r * 0.25), 0.3 + 0.2 * (dx % 2 < 1), wood, 0.2)


def warrens():
    sky = Layer(seed=31)
    sky.sky(ramp("#13111b #231b26 #3b2a2e #633f35 #935f3c #c08748 #dca45a", 15), 1.3, 124)
    sky.stars(30, ramp("#b8a89c")[0], 36)
    sky.moon(60, 30, 9, ramp("#9c7a4c #bf9a62 #dcc08a #f0dcae"), ramp("#c8a070")[0], 0.26)
    sky.clouds(44, 92, ramp("#4e3636 #7a4f3e #ab7446 #cf985a"), 0.59, 100, 7, 7, True)

    def mounds(*points):
        return np.max([h * np.clip(np.cos(np.clip(np.abs(sky.dx(x)[0]) / w, 0, 1) * math.pi / 2), 0, 1) ** 1.15 for x, h, w in points], 0)

    far = Layer(seed=32)
    air, fire = ramp("#c08a50")[0], ramp("#ffc35e")[0]
    back = np.maximum(mounds((50, 62, 58), (165, 78, 64), (270, 58, 54)), 14) + 3 * far.wave(9, 3)
    turf = ramp("#4a3a2c #5e4a34 #755e3e #8f754a #b2935a")
    far.hills(back, between(turf, air, 0.22), 0.5, 11, 0.35, 3)
    wood = ramp("#22180f #3a2a1a #57401f #7d5c30 #a88448")
    smoke = ramp("#8a6a58")[0]
    for x in (166, 272, 48):  # Crooked chimneys, their smoke leaning with the wind.
        top = H - back[x]
        far.limb([[(x, top + 5, 2.4), (x + 1, top - 5, 2.0), (x + 0.4, top - 9, 2.2)]], turf, 0.5, x)
        for i in range(9):
            far.glow(x + 2 + i * 2.6, top - 13 - i * 4, 4.5 + i * 0.9, smoke, 0.5 - i * 0.045, steps=3)
    for x, up, r, lit in ((40, 34, 5, True), (64, 20, 6, False), (148, 50, 5, True), (176, 30, 7, True), (160, 22, 5, False), (264, 32, 5, True), (284, 18, 5, False)):
        burrow(far, x, H - up, r, between(wood, air, 0.12), fire if lit else None)
    for x, up in ((188, 48), (252, 26)):  # Small windows.
        far.lit(x, H - up, 9, fire, 0.35)
        far.paint(far.box(x - 1, H - up - 1, x + 1, H - up + 1), fire)
        far.line((x, H - up - 1), (x, H - up + 1), wood[1])
    far.haze(air, 88, 130, 0.35)
    near = np.maximum(mounds((0, 38, 50), (105, 44, 50), (220, 42, 52)), 10) + 3 * far.wave(8, 5)
    far.hills(near, ramp("#33271f #453527 #5a4630 #73593a #937449"), 0.55, 12, 0.35, 3)
    far.grass(near, ramp("#5a4630 #73593a #937449"), (2, 5), 2.5, 6)
    for x, up, r, lit in ((98, 22, 6, True), (228, 20, 6, True), (118, 14, 4, False), (8, 16, 5, True)):
        burrow(far, x, H - up, r, wood, fire if lit else None, x == 98)

    mid = Layer(seed=33)
    dark = ramp("#100b09 #1c1410 #2c2017 #45321f #69502f")
    r = np.random.default_rng(5)

    def palisade(x0, x1):
        for x in np.arange(x0, x1, 4.6):
            h, lean = r.uniform(25, 35), r.uniform(-1.2, 1.2)
            mid.limb([[(x, H, 2.3), (x + lean, H - h + 4, 2.0), (x + lean, H - h - 2, 0.4)]], dark, 0.7, int(x))
        for y in (11, 21):
            mid.limb([[(x0 - 3, H - y, 1.2), ((x0 + x1) / 2, H - y - 1, 1.1), (x1 - 1, H - y + 1, 1.2)]], dark, 0.4, y, 0.6)

    mid.tree(196, H - 2, 46, 2.6, dark, 2, 0.95, 5)
    totem = Piece((36, 60), fit=57, ground=True, kind="props")
    totem.add(rod((0, -30, 0), (0.6, 14, 0), 1.5, 1.8), "old_wood")
    totem.add(plate([(0, -20), (9, -19), (8, -8), (10, -2), (6, -4), (4, 0), (2, -5), (0, -3)], 0.8), "cloth_red", tone=0.05)
    totem.add(ball(5.4, 4.6, 5).at(0, -32, 1.4), "bone")
    totem.add(ball(3.4, 3.2, 4).at(0, -27.4, 3), "bone")
    totem.add(ball(1.4, 1.5, 1.4).at(2.2, -31, 5.4).mirror(), "black", seam=False)
    for sx in (-1, 1):
        totem.add(tube([(sx * 4, -34, 1), (sx * 9, -35, 1), (sx * 11.6, -40, 1)], 1.5, 0.3), "horn", tone=0.3)
    for y in (-24, 2):
        totem.add(rod((-1.4, y, 1), (1.8, y + 0.6, 1), 1.9), "rope")
    totem = totem.draw()
    palisade(4, 40)
    palisade(244, 290)
    pale = ramp("#120d0b #2a201a #55432f #8f7a58 #cbb88c")
    mid.put(totem, 58, H - 2, pale, 0.3, high=0.86)
    blaze = ramp("#ff9a3c")[0]  # One small fire between them, a pot over it.
    mid.glow(157, H - 8, 30, blaze, 0.42)
    mid.limb([[(143, H, 1), (158, H - 36, 0.8)], [(171, H, 1), (156, H - 36, 0.8)]], dark, 0.4, 3)
    mid.flame(157, H - 2, 13, 9, ramp("#a83a14 #e8701c #ffb040 #ffe898"), 4)
    iron = ramp("#120e0e #221b1a #3a302b #5c4c40 #8c7660")
    dx, down = mid.dx(157), mid.y - (H - 23)
    pot = (np.abs(dx) < 8.8 * np.sqrt(np.clip(1 - (np.maximum(down - 3, 0) / 9) ** 2, 0, 1)) - 0.8 * (down < 3)) & (down >= 0)
    mid.tone(pot, 0.62 - 0.055 * dx - 0.045 * down, iron, 0)
    mid.paint(pot & (down > 9), blaze, 0.2)  # The fire on its belly.
    mid.line((149, H - 23), (165, H - 23), iron[4])  # Its rim, a step wider, the stew steaming in it.
    mid.line((149, H - 22), (165, H - 22), iron[1])
    mid.line((151, H - 24), (163, H - 24), ramp("#8a5a28")[0])
    mid.line((153, H - 24), (156, H - 24), ramp("#d49a4c")[0])
    for x0, x1 in ((149, 156), (165, 158)):  # The bail it hangs from.
        mid.line((x0, H - 24), (x1, H - 31), iron[2])
    for k in range(5):
        mid.glow(159 + k * 1.5, H - 36 - k * 4, 3.5 + k * 0.7, ramp("#c8a888")[0], 0.3 - k * 0.045, steps=3)
    mid.hills(3 + 3 * mid.wave(18, 3), dark[:4], 0.6)
    mid.lit(157, H - 4, 30, ramp("#e8842e")[0], 0.32, 0.4)
    mid.grass(3, ramp("#2a2114 #453a1f #6b5a2c"), (3, 8), 2.2, 4)

    g = floor(ramp("#150e0a #20160e #302113 #43301c #594226"), 34)
    g.tone(g.y < 5 + 3 * g.wave(9, 5), 0.8 - 0.1 * g.y + (g.noise(5, 2, 6) - 0.5) * 0.7, ramp("#332314 #4a341f #66492b #866239"))
    for x in (5, 19, 34, 49):  # Small feet.
        g.paint(g.box(x, 2, x + 1, 2) | g.box(x + 6, 3, x + 7, 3), ramp("#1c120b")[0])
    threads(g, ((23, 9), (56, 8)), ramp("#5a4226")[0], 5, 10)
    stones(g, 7, ramp("#100a07 #2c1f14 #48351f #685030 #8a7048"), 3)
    for x, y in ((12, 15), (45, 22)):  # Gnawed bones.
        g.line((x, y), (x + 6, y + 1), ramp("#a8986e")[0])
        for q in ((0, -1), (6, 0), (6, 2)):
            g.dot(x + q[0], y + q[1], ramp("#cbbd98")[0])
        g.line((x + 1, y + 1), (x + 5, y + 2), ramp("#1c120b")[0])
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#c08c58", 0.24, 4), "ground": g.image()}


# ---------------------------------------------------------------- The Blightwood

def toadstool(size, wide=1.0):
    p = Piece(size, fit=size[1] - 2, pitch=6, ground=True, kind="props")
    p.add(tube([(0.6, 9, 0), (-0.8, 2, 0), (0, -5, 0)], 2.4, 1.5), "bone", tone=-0.1)
    cap = (ball(9.5 * wide, 7.4, 9.5) & box(60, 40, 60).at(0, -20, 0)).at(0, -4, 0)
    p.add(cap, "violet", tone=-0.1)
    for x, y, r in ((-4, -8.4, 1.5), (2.6, -9.6, 1.2), (5.6, -6.4, 1.1), (-0.6, -6.2, 0.9)):
        p.paint(ball(r).at(x * wide, y, 6).size(1, 1, 1), "white", tone=0.1)
    return p.draw()


def blightwood():
    sky = Layer(seed=51)
    sky.sky(ramp("#080d0f #0e1719 #162426 #20332f #345040 #587650 #8aa060", 15), 1.35, 126)
    sky.stars(34, ramp("#9fb09c")[0], 50)
    sky.moon(230, 30, 10, ramp("#8f9a66 #b2ba7e #d6dca0 #f0f2c8"), ramp("#a8c070")[0], 0.36)
    sky.clouds(28, 84, ramp("#16221f #20302a #2f4538 #4a6348"), 0.55, 90, 9, 8, True, 0.85)

    far = Layer(seed=52)
    air = ramp("#7a9478")[0]
    for i in range(20):  # Dead trunks standing in the murk, rank behind rank.
        x = i * 16 + far.rng.uniform(-4, 4)
        far.tree(x, H, far.rng.uniform(70, 104), far.rng.uniform(1.4, 2.2), between(ramp("#35504a #446159 #567468"), air, 0.24), i, 0.5, 3, roots=False, bark=0.1, bare=0.7)
    far.haze(air, 66, 124, 0.42)
    for i in range(13):
        x = i * 24.6 + far.rng.uniform(-6, 6)
        far.tree(x, H, far.rng.uniform(62, 92), far.rng.uniform(2.2, 3.2), ramp("#182b2b #213837 #2d4744 #3e5b54"), 50 + i, 0.6, 4, bark=0.3, bare=0.62)
    far.haze(ramp("#54766a")[0], 92, 137, 0.62)
    far.leaves([(x + far.rng.uniform(-4, 4), H - 5 + far.rng.uniform(-4, 3), far.rng.uniform(7, 12), far.rng.uniform(5, 8)) for x in range(0, 320, 9)], ramp("#22352f #2c443a #3a5546"), 9)
    for i in range(20):  # Fireflies.
        x, y = far.rng.uniform(0, 320), far.rng.uniform(62, H - 14)
        far.glow(x, y, 5, ramp("#d8e070")[0], 0.35, steps=3)
        far.dot(x, y, ramp("#eef59a")[0])

    mid = Layer(seed=53)
    bark = ramp("#090d0b #121814 #1d261e #2d3a2b #44553a #62744a")
    moss = ramp("#1a2517 #28371e #3b4b27 #566632")
    glow = ramp("#c070d8")[0]
    for x, r, s in ((34, 7.4, 1), (156, 9.6, 2), (259, 6.8, 3)):
        g = np.random.default_rng(s)
        boughs = []
        for y, side, long in ((26, 1, 40), (46, -1, 34), (70, 1, 20)):
            boughs.append([(x, y + 8, r * 0.5), (x + side * long * 0.4, y - 2, r * 0.36), (x + side * long * 0.75, y - 5, r * 0.24), (x + side * long, y - 14, 0.7)])
            boughs.append([(x + side * long * 0.6, y - 4, r * 0.22), (x + side * long * 0.85, y + 3, 0.6)])
        mid.limb(boughs, bark, 0.5, s)
        sway = lambda y: x + 3.4 * math.sin(y / 34 + s * 2)
        mid.trunk([(sway(y), y, r * (0.82 + 0.0016 * y)) for y in range(-4, 122, 12)] + [(sway(120), H - 2, r * 1.06)], bark, s, 0.95, 6, moss)
        for k, (hx, hy) in enumerate(((-0.2, 58), (0.25, 98))[:1 + s % 2]):  # A hollow where a bough came off.
            hx = sway(hy) + hx * r
            q = np.hypot(mid.dx(hx) / 2.6, (mid.y - hy) / 4.4)
            mid.tone(q < 1.45, 0.75 - 0.12 * mid.dx(hx) - 0.05 * (mid.y - hy), bark, 0.1)
            mid.paint(q < 1, bark[0])
        for run in boughs[::2]:  # Moss hanging off the boughs.
            for k in range(9):
                t = g.uniform(0.1, 1)
                i = min(int(t * 3), 2)
                f = t * 3 - i
                bx, by = run[i][0] + (run[i + 1][0] - run[i][0]) * f, run[i][1] + (run[i + 1][1] - run[i][1]) * f
                mid.line((bx, by), (bx, by + g.uniform(5, 15)), moss[int(g.integers(3))])
        for k, (y, u, big) in enumerate({1: ((70, 0.9, 5), (77, 0.55, 3.6), (104, -0.75, 4.6)), 2: ((84, -0.85, 5.6), (91, -0.45, 4.2), (96, -0.95, 3), (112, 0.7, 5)), 3: ((92, 0.85, 4.8), (99, 0.5, 3.4))}[s]):
            mid.bracket(sway(y) + u * r * 0.95, y, big, ramp("#38234a #5a3a72 #7f549a #a87cbc"), ramp("#4c3458 #8c6c96 #bc9cc0"), glow)
    for x, tall, s in ((92, 48, 1), (208, 56, 2), (302, 50, 3)):
        mid.tree(x, H - 2, tall, 2.6, bark[:5], s, 1.0, 5)
    eerie = ramp("#1c1226 #2c1d38 #432e50 #61426c #835a8c #a87cac")
    for x, size, wide in ((66, (24, 27), 1.0), (80, (16, 17), 1.1), (190, (28, 21), 1.3), (286, (22, 28), 0.95)):
        mid.glow(x, H - size[1] * 0.7, size[0] * 1.1, glow, 0.36)
        mid.put(toadstool(size, wide), x, H - 2, eerie, 0.3)
    mid.hills(4 + 4 * mid.wave(20, 3), ramp("#0b100c #141c14 #20301d #34462a"), 0.6)
    mid.grass(4, moss, (3, 8), 2, 4)

    g = floor(ramp("#0d0e0b #151611 #1f2019 #2c2b20 #3c3829"), 54)
    g.tone(g.y < 3 + 3.5 * g.wave(7, 5), 0.8 - 0.12 * g.y + (g.noise(3, 2, 6) - 0.5) * 0.6, ramp("#1f2c18 #314222 #4a5c2e #6d7c40"))
    roots = [[(x, y, 1.5), (x + 9, y - 2, 1.3), (x + 18, y + 2, 1.0), (x + 27, y + 1, 0.6)] for x, y in ((4, 9), (36, 13), (18, 21), (48, 27))]
    g.limb([[(x, y + 1.4, r) for x, y, r in run] for run in roots], ramp("#0a0a08"), 0, 1)
    g.limb(roots, ramp("#1a1611 #2f271b #4a3d29 #6a583a"), 0.5, 2)
    stones(g, 5, ramp("#0a0b08 #22241b #383b2b #52563c #747a50"), 3, 14)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#86a060", 0.32, 5), "ground": g.image()}


# ---------------------------------------------------------------- The Drowned Mire

def mire():
    sky = Layer(seed=61)
    sky.sky(ramp("#0b0c13 #15161f #23242b #3a3a38 #5c5844 #8a7f58 #b0a070", 15), 1.35, 116)
    sky.stars(26, ramp("#8c8c94")[0], 40)
    sky.moon(120, 58, 21, ramp("#8c8660 #b0a87e #d0c8a0 #e8e2c4"), ramp("#c0b888")[0], 0.36)
    sky.clouds(34, 92, ramp("#24252b #36363a #55524a #7d745a"), 0.56, 100, 8, 9, True, 0.9)

    far = Layer(seed=62)
    air, shore = ramp("#8a8060")[0], H - 22
    bank = 30 + 7 * far.wave(50, 2)
    for x in range(0, 320, 13):
        if abs(x - 222) < 26 or abs(x - 62) < 14:
            continue
        far.tree(x + far.rng.uniform(-4, 4), H - 24, far.rng.uniform(26, 44), 1.5, between(ramp("#3a3b38 #4b4b42 #5f5c4c"), air, 0.25), x, 0.95, 4, roots=False)
    far.hills(bank, ramp("#36372f #46463a #595744 #706b50"), 0.5)
    far.haze(air, 84, 116, 0.45)
    hut = ramp("#1b1b1b #2a2825 #3f3a30 #5a5140 #7a6d52")
    for dx in (-8, 0, 8):  # A hut on stilts.
        far.limb([[(62 + dx, shore + 6, 1), (62 + dx * 0.9, H - 38, 0.9)]], hut, 0.3, dx + 20)
    far.tone(far.box(52, H - 53, 72, H - 38), 0.55 - 0.012 * far.dx(62) - 0.22 * (far.y % 4 < 1) + (far.noise(5, 3, 4) - 0.5) * 0.3, hut)
    far.tone(far.inside([(48, H - 52), (58, H - 67), (66, H - 68), (77, H - 52)]), 0.7 - 0.02 * far.dx(62) - 0.2 * ((far.y + far.x / 3) % 4 < 1), hut)
    light = ramp("#ffc868")[0]
    far.glow(66, H - 46, 14, light, 0.45)
    far.paint(far.box(65, H - 48, 67, H - 44), light)
    far.paint(far.box(55, H - 47, 59, H - 38), hut[0])
    # The mill: a wooden house turned to the wind on one great post, with crossed beams to hold it and a stair behind. Its sails are in rags.
    far.limb([[(222, H - 20, 2.6), (222, H - 48, 2.2)], [(208, H - 21, 1.3), (221, H - 38, 1.2)], [(236, H - 21, 1.3), (223, H - 38, 1.2)], [(207, H - 23, 1.2), (237, H - 23, 1.2)]], hut, 0.3, 3)
    for side in (0, 3):
        far.line((234 + side, H - 48), (246 + side, H - 23), hut[1 if side else 3])
    for q in range(1, 9):
        far.line((234 + q * 1.35, H - 48 + q * 2.8), (237 + q * 1.35, H - 48 + q * 2.8), hut[3])
    house_ = far.inside([(210, H - 48), (211, H - 77), (222, H - 89), (234, H - 77), (236, H - 48)])
    far.tone(house_, 0.62 - 0.02 * far.dx(222) - 0.3 * ((far.x - 210) % 4 < 1) + (far.noise(2, 9, 5) - 0.5) * 0.35, hut)
    far.tone(far.box(209, H - 49, 237, H - 47), 0.8 - 0.25 * (far.y - H + 49) - 0.012 * far.dx(222), hut)
    for side in (-1, 1):  # Its roof, seen from the gable.
        for q in range(3):
            far.line((222, H - 91 + q), (222 + side * 14, H - 76 + q), hut[(4, 2, 0)[q] if side < 0 else (3, 1, 0)[q]])
    far.glow(222, H - 56, 10, light, 0.4)
    far.paint(far.box(220, H - 59, 223, H - 54), light)
    far.line((221, H - 59), (221, H - 54), hut[0])
    canvas = ramp("#4a4537 #655d48 #82785a #9c9068")
    for k, (a, kept) in enumerate(((0.5, 0.95), (2.07, 1.0), (3.64, 0.55), (5.21, 1.0))):  # Cloth on a light frame, one side of each arm, more of it gone from some.
        ax, ay = math.cos(a), math.sin(a)
        cx, cy = 222, H - 72
        along, out = far.dx(cx) * ax + (far.y - cy) * ay, -far.dx(cx) * ay + (far.y - cy) * ax
        wide = 4 + 2.6 * np.clip((along - 6) / 20, 0, 1)
        for q in range(8, 29, 4):
            w = 4 + 2.6 * (q - 6) / 20
            far.line((cx + ax * q, cy + ay * q), (cx + ax * q - ay * w, cy + ay * q + ax * w), hut[3 if kept < 0.6 else 1])
        far.line((cx + ax * 8 - ay * 4.3, cy + ay * 8 + ax * 4.3), (cx + ax * 28 - ay * 6.8, cy + ay * 28 + ax * 6.8), hut[3 if kept < 0.6 else 1])
        end = 7 + 21 * kept - 5 * far._along(out * 1.7, 1.6, 40 + k) * (kept < 1)
        far.tone((along > 7) & (along < end) & (out > 0) & (out < wide - 0.4), 0.95 - 0.13 * out + 0.1 * np.sin(along * 0.55 + k), canvas, 0.1)
        far.limb([[(cx, cy, 1.1), (cx + ax * 28.5, cy + ay * 28.5, 0.7)]], hut, 0, k)
    far.tone(np.hypot(far.dx(222), far.y - H + 72) < 2.4, 0.8 - 0.1 * far.dx(222), hut)
    water = far.y >= shore
    depth = (far.y - shore) / 22
    far.tone(water, 0.75 - 0.6 * depth + (far.noise(22, 1.3, 7) - 0.5) * 0.45, ramp("#101316 #191d1f #272b2a #3a3d36 #555344 #777056"))
    path = np.abs(far.dx(120)) < 7 + 12 * depth  # The moon's road: broken bars, wider the nearer.
    far.tone(water & path & (far.noise(11, 1.2, 9) > 0.44) & (far.y % 2 < 1), 0.95 - 0.5 * depth - 0.02 * np.abs(far.dx(120)), ramp("#45432f #615d48 #857e60 #b0a884"))
    for x in (66, 222):
        far.tone(water & (np.abs(far.dx(x)) < 2.6) & (far.noise(6, 1.2, 9) > 0.42), 0.8 - 0.6 * depth, ramp("#4d4028 #86683a #c89a50"))
    for dx, w, h in ((-15, 16, 6), (15, 18, 7), (-6, 20, 8), (6, 20, 8)):  # The mill's islet.
        far.boulder(222 + dx, shore + 5, w, h, hut[:4], int(dx) + 40)

    mid = Layer(seed=63)
    dark = ramp("#0a0b0c #131415 #1f1f1d #33302a #51493a")
    for cx in (12, 92, 164, 244, 300):  # Reeds and cattails.
        for i in range(15):
            x, h, bend = cx + mid.rng.normal(0, 5), mid.rng.uniform(12, 32), mid.rng.uniform(-4, 4)
            tone = dark[int(mid.rng.integers(1, 5))]
            mid.line((x, H), (x + bend * 0.3, H - h * 0.6), tone)
            mid.line((x + bend * 0.3, H - h * 0.6), (x + bend, H - h), tone)
            if i % 4 == 0:
                mid.paint(mid.box(x + bend - 0.5, H - h - 4, x + bend + 0.5, H - h), ramp("#4a3624")[0])
                mid.line((x + bend - 0.5, H - h - 4), (x + bend - 0.5, H - h - 1), ramp("#705238")[0])
    boat = Piece((58, 26), fit=56, pitch=16, yaw=-12, ground=True, kind="props")
    hull = ball(20, 7, 7) & box(60, 20, 30).at(0, 10, 0)
    boat.add(hull - (ball(18.4, 5.8, 5.6) & box(60, 20, 30).at(0, 9.6, 0)).at(0, -0.6, 0), "old_wood", lies="x")
    boat.add(box(2, 1, 10).at(-6, 1.4, 0) | box(2, 1, 9).at(8, 1.4, 0), "old_wood", tone=0.12)
    boat.add(rod((-12, 2, 4), (18, -7, 6), 0.7), "old_wood", tone=0.1)
    mid.put(boat.draw(), 268, H + 4, dark, 0.4)
    post = ramp("#070808 #0e0f0e #181612 #2a241b #4a3b26")
    for x, h, lit in ((26, 54, True), (146, 30, False), (178, 60, True), (300, 26, False)):
        lx, ly = x + 10, H - h + 11
        if lit:  # Its light lies behind the post, so the post stands dark on it.
            mid.glow(lx, ly, 26, light, 0.5)
        mid.limb([[(x, H, 2.3), (x + 0.6, H - h * 0.5, 2.1), (x - 0.4, H - h, 1.9)]], post, 0.5, x)
        for q in (0, 1):
            mid.line((x - 2, H - h * 0.55 + q), (x + 2, H - h * 0.55 + 1 + q), ramp("#6a5a40 #3c3224")[q])
        if lit:
            mid.limb([[(x - 3, H - h + 3, 1.2), (lx + 2, H - h + 2, 1.1)], [(x, H - h + 11, 0.9), (x + 6, H - h + 3, 0.9)]], post, 0.3, 2)
            for y in range(H - h + 5, H - h + 26):  # Warm along the side that faces it.
                mid.dot(x + 1.6, y, light, 0.5 * (1 - abs(y - ly) / 16))
            mid.line((lx, H - h + 4), (lx, ly - 5), post[0])
            mid.paint(mid.box(lx - 2, ly - 3, lx + 2, ly + 4), post[0])
            mid.paint(mid.box(lx - 1, ly - 2, lx + 1, ly + 2), light)
            mid.paint(mid.box(lx, ly - 1, lx, ly + 1), ramp("#fff0c0")[0])
            mid.line((lx - 3, ly - 4), (lx + 3, ly - 4), post[1])
            mid.line((lx - 1, ly - 5), (lx + 1, ly - 5), post[2])
    for x in (24, 100, 176, 246):  # Lily pads and scum.
        mid.tone((np.abs(mid.dx(x)) < 12 * mid.noise(8, 2, 3) + 3) & (mid.y >= H - 2), mid.noise(3, 2, 4), ramp("#1a2018 #2d3524 #454d30"))

    g = Layer(GROUND_TILE_W, GROUND_H, 64)
    g.tone(g.a >= 0, 0.6 - 0.45 * g.y / 37 + (g.noise(14, 1.6, 2) - 0.5) * 0.6, ramp("#07090b #0c1013 #14191b #1f2626 #303732"))
    wood = ramp("#0d0a08 #1f1812 #33281c #4c3d2a #6a573b #8c7650")
    for x in (12, 44):  # Posts down into the water.
        g.tone(g.box(x, 9, x + 4, 25), 0.65 - 0.12 * g.dx(x) - 0.03 * (g.y - 9) + (g.noise(2, 5, 3) - 0.5) * 0.3, wood)
        g.tone(g.box(x - 2, 26, x + 6, 26), 0.5 + 0 * g.x, ramp("#303732 #4a5046"))
    board = np.floor(g.x / 8)
    own = np.random.default_rng(3).random(8)[board.astype(int)]
    g.tone(g.y < 9 + (own > 0.7), 0.72 + (own - 0.5) * 0.3 - 0.28 * (g.y > 6) + 0.2 * (g.y < 1) - 0.5 * (g.x % 8 < 1) + (g.noise(2.4, 7, 5) - 0.5) * 0.4, wood)
    g.paint((g.y == 10) & (g.a > 0), wood[0], 0.8)
    for x in range(0, 64, 8):
        g.dot(x + 4, 2, ramp("#9a9484")[0])
        g.dot(x + 4, 6, wood[1])
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#8f8c70", 0.34, 6), "ground": g.image()}


# ---------------------------------------------------------------- The Ashen Keep

def keep():
    sky = Layer(seed=71)
    sky.sky(ramp("#0a0c12 #14121f #261a2c #45243a #702f3c #a2443c #d07048", 15), 1.45, 126)
    sky.stars(46, ramp("#a8a4b8")[0], 56)
    sky.moon(185, 34, 16, ramp("#8c8272 #b3aa96 #d8d0bc #f2ecda"), ramp("#b89c9c")[0], 0.28)
    sky.clouds(34, 100, ramp("#2a1a28 #47242f #7a3638 #b8584a"), 0.57, 110, 8, 9, True)

    far = Layer(seed=72)
    air, lamp = ramp("#a24c40")[0], ramp("#ffa658")[0]
    stone = ramp("#2c1d2a #3d2835 #52353f #6d4848 #916358")
    faint = between(stone, air, 0.3)

    def wall(x0, x1, tall, tones, seed, ragged=0.0, holes=None, teeth=False, slope=0.0, shade=0.0):
        """A flat wall of cut stone with what's left of its top: `ragged`, how many rows of it are gone at most, `slope`, how it falls to one side. The sky shows through `holes`."""
        m = (x0 + x1) / 2
        dx = far.dx(m)
        step = np.floor((dx + 200) / 4) * 4
        gone = ragged * far._along(step, 7, seed + 9) + np.maximum(0, slope * step - slope * 200)
        gone = np.floor(gone / 3) * 3
        row = far.y - (H - tall) - gone
        on = far.box(x0, 0, x1, H) & (row >= 0)
        if teeth:
            on |= far.box(x0, 0, x1, H) & (row >= -4) & ((far.x - x0) % 6 < 3.4) & (gone < 3)
        if holes is not None:
            on &= ~holes
        far.tone(on, 0.56 - shade - 0.16 * dx / max(x1 - x0, 1) + far.bricks(7, 4, seed, dx + 200) * 0.9 + 0.22 * (row < 1), tones, 0.3)
        return on

    def lancet(x, w, foot, tall):
        return far.pointed(x, w, H - foot - tall, H - foot)

    for x0, x1, tall, rag, s in ((116, 168, 40, 22, 1), (238, 256, 46, 26, 2), (296, 330, 44, 24, 3)):  # Walls of the town that stood round it, far off.
        wall(x0, x1, tall, faint, s, rag, lancet((x0 + x1) / 2 - 4, 3, 18, 7))
    far.haze(air, 70, 126, 0.4)
    # The keep: one great square house of stone, its right shoulder fallen in.
    wall(8, 106, 36, stone, 11, 12, teeth=True, shade=0.1)
    breach = (far.dx(61) > 0) & (far.y < H - 86 + 4 * np.floor((1.6 * far.dx(61) + 7 * far._along(far.x, 4, 8)) / 4))
    windows = [(44, 2, 66, 6), (56, 2, 66, 6), (68, 2, 66, 6), (44, 3, 40, 11), (56, 3, 40, 11), (68, 3, 40, 11)]
    wall(34, 80, 84, stone, 12, 0, breach, teeth=True)
    for x, tall in ((32, 95), (81, 50)):  # Square turrets on its corners; the right one came down with the shoulder.
        wall(x - 5, x + 5, tall, stone, x, 14 * (x > 50), teeth=x < 50, shade=0.16 * (x > 50))
        far.tone(far.box(x - 6, H - tall + 1, x + 6, H - tall + 2) & (far.a > 0) & (x < 50), 0.85 - 0.03 * far.dx(x), stone)
    for x in (50, 62):  # Buttresses, stepped.
        for y0, w in ((82, 1), (58, 2), (34, 3)):
            far.tone(far.box(x - w, H - y0, x + w, H) & ~breach, 0.72 - 0.14 * far.dx(x) + far.bricks(7, 4, 6) * 0.5 + 0.2 * (far.y < H - y0 + 1), stone, 0.2)
    for y in (60, 34):
        far.tone(far.box(38, H - y, 76, H - y) & ~breach, 0.95 - 0.006 * far.dx(38), stone)
    for i, (x, w, foot, tall) in enumerate(windows):
        lit = i in (0, 3, 4)
        far.paint(lancet(x, w + 1, foot, tall) & ~breach, stone[0])
        far.paint(lancet(x, w, foot, tall) & ~breach, lamp if lit else ramp("#1a1018")[0])
        if w > 2:
            far.paint(far.box(x, H - foot - tall - 3, x, H - foot), stone[0])
        if lit:
            far.glow(x, H - foot - 4, 11, lamp, 0.34)
    far.paint(far.pointed(94, 7, H - 20, H), stone[3])  # Its gate, in the wall beside it.
    far.paint(far.pointed(94, 5, H - 20, H), ramp("#1a1018")[0])
    far.paint(far.pointed(94, 5, H - 20, H) & ((far.x % 3 < 1) | (far.y % 5 < 1)), stone[1])
    # The great hall: only its end wall stands, with the sky in its windows.
    gable = (far.y < H - 74 + 1.25 * np.abs(far.dx(200))) | ((far.dx(200) > 9) & (far.y < H - 52 + 4 * far.noise(4, 1e6, 3)))
    rose = np.hypot(far.dx(200), far.y - H + 58) < 4.6
    panes = gable | rose | lancet(200, 3.4, 22, 20) | lancet(190, 2.6, 22, 13) | lancet(210, 2.6, 22, 13)
    wall(180, 220, 76, stone, 14, 0, panes)
    far.tone((np.abs(np.hypot(far.dx(200), far.y - H + 58) - 5.4) < 0.9), 0.85 - 0.05 * far.dx(200), stone, 0)
    far.line((200, H - 62), (200, H - 54), stone[1])
    far.line((196, H - 58), (204, H - 58), stone[1])
    for x in (179, 221):
        far.tone(far.box(x - 3, H - (54 if x < 200 else 38), x + 3, H), 0.7 - 0.1 * far.dx(x) + far.bricks(7, 4, 4) * 0.6, stone)
    # And a gatehouse, two blocks with the passage open between them.
    arch = far.pointed(276, 7, H - 32, H)
    wall(258, 294, 50, stone, 15, 16, arch, slope=0.0)
    for x in (260, 292):
        wall(x - 5, x + 5, 56 if x < 270 else 47, stone, x, 7, teeth=x < 270)
    for q in (-5, -2, 1, 4):  # Its portcullis, half down.
        far.line((276 + q, H - 42), (276 + q, H - 29), stone[0])
    far.line((270, H - 34), (282, H - 34), stone[0])
    far.hills(15 + 12 * far.wave(46, 5), ramp("#261722 #37222d #4d3036 #6c4440"), 0.55)
    far.haze(ramp("#8a3e3a")[0], 108, 137, 0.45)

    mid = Layer(seed=73)
    dark = ramp("#0d090d #171118 #251a22 #3b2a31 #5c4144")

    def ruin(x, half, spring, seed, gone):
        """A pointed arch on two piers, part of its crown fallen."""
        whole = mid.pointed(x, half + 5, H - spring, H) & ~mid.pointed(x, half, H - spring, H)
        cap = (np.abs(np.abs(mid.dx(x)) - half - 2.5) < 4.4) & (np.abs(mid.y - H + spring) < 1.6)
        base = (np.abs(np.abs(mid.dx(x)) - half - 2.5) < 4.6) & (mid.y > H - 6)
        broken = (mid.dx(x) > gone[0] + 2 * mid.noise(1e6, 3, seed)[:, :1]) & (mid.dx(x) < gone[1]) & (mid.y < H - spring - 3)
        dx, over = mid.dx(x), mid.y < H - spring
        side = np.where(dx < 0, dx + half + 2.5, dx - half - 2.5)
        far_side = np.where(dx < 0, dx - half, dx + half)  # Each half of a pointed arch turns about the other's spring.
        out, a = np.hypot(far_side, mid.y - H + spring), np.arctan2(H - spring - mid.y, np.abs(far_side))
        curve = 0.5 + 0.3 * np.where(dx < 0, 0.7, -0.35) + 0.05 * (out - 2 * half - 2.5) - 0.3 * ((a * 2 * half / 5) % 1 < 0.2)
        v = np.where(over, curve, 0.52 - 0.08 * side + mid.bricks(5, 5, seed, dx + 100)) + 0.12 * (cap | base)
        mid.tone((whole | cap | base) & ~broken, v, dark, 0.3)

    ruin(40, 14, 38, 1, (2, 13))
    ruin(217, 13, 32, 2, (-13, -1))
    for x, steps, s in ((118, (34, 34, 27, 16, 16, 9), 1), (281, (12, 20, 46, 46, 39, 24), 2)):  # Corners of walls, stepping down where the courses pulled apart.
        for i, tall in enumerate(steps):
            at = x + (i - 2.5) * 5
            on = mid.box(at - 2, H - tall, at + 2, H)
            mid.tone(on, 0.5 - 0.012 * mid.dx(x) + mid.bricks(6, 4, s, mid.dx(x) + 100) + 0.2 * (mid.y < H - tall + 1), dark, 0.3)
        if s == 2:  # Half a window left in the tall one.
            mid.a[mid.box(x - 2, H - 34, x + 2, H - 21) & (mid.y > H - 34 + np.abs(mid.dx(x)))] = 0
    for x, tall, s in ((80, 64, 1), (160, 58, 2), (259, 66, 6), (311, 60, 4)):
        mid.tree(x, H - 2, tall, 2.9, dark, s, 0.95, 5)
    statue = Piece((34, 60), fit=57, ground=True, kind="props")  # The first king's sword, standing in his tomb.
    statue.add(box(24, 9, 13, 0.6).at(0, 25, 0) | box(28, 3.4, 16, 0.6).at(0, 29.4, 0) | box(18, 3, 10, 0.5).at(0, 19.4, 0), "stone")
    statue.add(plate([(-2.7, -20), (2.7, -20), (2.3, 19), (-2.3, 19)], 1.6, 0.6), "stone", tone=0.14)
    statue.carve(box(0.7, 26, 1).at(0, -4, 1.7))
    statue.add(box(19, 2.8, 3, 0.8).at(0, -21, 0) | ball(2, 2.2, 2).at(9.4, -21.6, 0).mirror(), "stone", tone=0.06)
    statue.add(rod((0, -22, 0), (0, -31, 0), 1.3) | ball(2.6).at(0, -32.6, 0), "stone", tone=0.02)
    mid.put(statue.draw(), 184, H - 1, dark, 0.3)
    for x, w, h in ((66, 16, 7), (106, 14, 8), (136, 12, 6), (196, 14, 6), (236, 13, 8), (268, 14, 8), (296, 16, 7), (12, 12, 7)):
        mid.boulder(x, H, w, h, dark, x)
    mid.hills(3 + 3 * mid.wave(17, 3), dark[:4], 0.6)
    mid.grass(3, ramp("#1f151a #38262a #5a3f3a"), (3, 8), 2.6, 4)

    g = floor(ramp("#0f0b0b #181213 #231b1a #302622 #40332d"), 74)
    cobbles(g, ramp("#0e0a0b #2a2222 #40352f #574942 #746358"), 11, 3)
    g.broken(ramp("#0f0b0b #191314 #241c1b #302623 #3d312c"), 12, 10, 7, 5)
    stones(g, 4, ramp("#0b0808 #261e1d #3c312d #544640 #705f54"), 3, 13)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#8a5058", 0.28, 7), "ground": g.image()}


def cobbles(g, tones, deep, rows, seed=2, wet=0.0):
    """A road of set stones, rounded and worn, each row lapped over the next."""
    r = np.random.default_rng(seed)
    tall = deep / rows
    for row in range(rows):
        cuts, x = [], row * 3.0
        while x < row * 3 + g.w - 5:
            cuts.append(x)
            x += r.uniform(6, 10)
        cuts.append(row * 3 + g.w)
        for a, b in zip(cuts, cuts[1:]):
            mid, half = (a + b) / 2, (b - a) / 2
            y0 = row * tall
            dx, dy = g.dx(mid) / half, (g.y - y0 - tall / 2 + 0.5) / (tall / 2)
            on = (np.abs(g.dx(mid)) <= half) & (g.y >= round(y0)) & (g.y < round(y0 + tall))
            g.paint(on, tones[0])
            v = 0.55 - 0.25 * dx - 0.32 * dy + r.uniform(-0.12, 0.12) + (g.noise(2.5, 2, row) - 0.5) * 0.25 - 0.08 * row
            g.tone(on & (np.abs(dx) ** 3 + np.abs(dy) ** 3 < 0.95), v, tones[1:], 0.3)
            if wet and r.random() < wet:
                g.dot(mid - 1, y0 + 1, tones[-1] * 1.25)
                g.dot(mid, y0 + 1, tones[-1] * 1.25)


# ---------------------------------------------------------------- The Plague Quarter

def house(g, x, w, floors, wall, timber, roof, lamp, seed, tall=17, pitch=1.15, jut=2, door=None, mark=""):
    """A crooked townhouse seen from its gable: timber and plaster, each floor jutting out over the last, slates on a steep roof.
    `door`: how far right of the middle its door is; `mark`: what the plague left on it, "boards", "cross" or "cloth"."""
    r = np.random.default_rng((g.seed, seed))
    y1, half = H, w / 2
    for k in range(floors):
        y0 = y1 - tall
        mask = g.box(x - half, y0, x + half, y1)
        g.tone(mask, 0.58 - 0.34 * g.dx(x) / half - 0.16 * np.clip(1 - (g.y - y0) / 4, 0, 1) + (g.noise(5, 5, seed + k, 2) - 0.5) * 0.4, wall)
        for q in np.linspace(-half, half, 4 if w > 20 else 3):
            g.tone(g.box(x + q - 0.5, y0, x + q + 0.5, y1), 0.55 - 0.3 * q / half + 0 * g.x, timber)
        g.tone(g.box(x - half - 0.5, y0, x + half + 0.5, y0 + 1), 0.75 - 0.3 * g.dx(x) / half - 0.3 * (g.y > y0), timber)
        side = 1 if k % 2 else -1
        if door is None or k:
            g.line((x - side * half, y1 - 2), (x - side * half * 0.4, y0 + 2), timber[1])
        for q in (-0.52, 0.14, 0.62) if w > 20 else (-0.4, 0.4):
            wx, wy = x + q * half * 1.05, y0 + 5
            if door is not None and k == 0 and abs(wx + 0.5 - x - door) < 9:
                continue
            on = r.random() < 0.38
            if on:
                g.glow(wx + 1, wy + 3, 10, lamp, 0.4)
            g.paint(g.box(wx - 1.6, wy - 1, wx + 2.6, wy + 6), timber[0])
            g.paint(g.box(wx - 1, wy, wx + 2, wy + 5), lamp if on else wall[0] * 0.75)
            g.line((wx + 0.5, wy), (wx + 0.5, wy + 5), timber[0])
            g.line((wx - 1, wy + 2), (wx + 2, wy + 2), timber[0])
        y1, half = y0, half + jut * (k < floors - 1)
    high, lean = half * 2 * pitch * 0.72, r.uniform(-2.5, 2.5)
    k = np.clip((g.y - (y1 - high)) / high, 0, 1)
    dx = g.dx(x + lean) + lean * k
    gable = (np.abs(dx) <= half * k) & (g.y >= y1 - high) & (g.y < y1)
    g.tone(gable, 0.5 - 0.3 * dx / half + (g.noise(5, 5, seed + 9, 2) - 0.5) * 0.4, wall)
    edge = (np.abs(dx) <= (half + 4) * k + 0.6) & (np.abs(dx) > (half + 4) * k - 3.4) & (g.y >= y1 - high - 1) & (g.y < y1 + 2)
    g.tone(edge, 0.6 - 0.4 * np.sign(dx) * (np.abs(dx) > 0.5) - 0.2 * (g.y % 3 < 1), roof)
    g.paint(g.box(x + lean * 0.5 - 1.5, y1 - high * 0.42, x + lean * 0.5 + 1.5, y1 - high * 0.42 + 4), lamp if r.random() < 0.4 else wall[0] * 0.7)
    cx = x + half * 0.55
    g.tone(g.box(cx - 2, y1 - high * 0.95, cx + 2, y1 - high * 0.36), 0.6 - 0.12 * g.dx(cx) - 0.2 * (g.y % 3 < 1), timber)
    if door is None:
        return
    d, red = x + door, ramp("#7c201e #a82a24")
    g.paint(g.box(d - 5, H - 17, d + 5, H), timber[0])
    g.tone(g.box(d - 4, H - 16, d + 4, H), 0.42 + 0.22 * (g.dx(d) % 3 < 2) - 0.03 * g.dx(d), wall)
    g.dot(d + 3, H - 8, wall[-1])
    g.paint(g.box(d - 6, H - 1, d + 6, H), wall[1])
    if mark == "boards":
        for y, t in ((13, 2), (6, -2)):
            for q, tone in enumerate((wall[-1] * 1.35, wall[-1], timber[0])):
                g.line((d - 7, H - y + q), (d + 7, H - y - t + q), tone)
    if mark == "cross":  # Daubed in a hurry: strokes of uneven weight, and it ran.
        for (a, b), wide in ((((-3, -13), (3, -5)), 2), (((3, -14), (-3, -4)), 1)):
            for t in range(wide):
                g.line((d + a[0] + t, H + a[1]), (d + b[0] + t, H + b[1]), red[1])
        g.line((d - 3, H - 4), (d - 3, H - 2), red[0])
        g.line((d + 3, H - 5), (d + 3, H - 1), red[0])
    if mark == "cloth":  # A red rag hung from the floor above: sickness here.
        cx, y0 = x - door * 0.75, H - tall * 2 + 9
        rag = (np.abs(g.dx(cx)) < 3.4) & (g.y >= y0) & (g.y < y0 + 15 + 2 * np.sin(g.dx(cx) * 1.3))
        g.tone(rag, 0.75 - 0.02 * (g.y - y0) - 0.35 * (np.abs(g.dx(cx) - 1) < 1), ramp("#3a1212 #6a1c1b #96302a"))
        g.line((cx - 5, y0 - 1), (cx + 5, y0 - 1), timber[-1])


def plague():
    sky = Layer(seed=81)
    sky.sky(ramp("#0b1011 #151c1b #222b25 #38432f #59623a #878a48 #b0aa58", 15), 1.35, 124)
    sky.stars(22, ramp("#98a090")[0], 36)
    sky.moon(210, 32, 13, ramp("#969660 #b8b878 #dcdca0 #f2f0c4"), ramp("#c0c470")[0], 0.36)
    sky.clouds(46, 96, ramp("#262f29 #37412f #4e5839 #767a42"), 0.6, 100, 9, 10, True, 0.92)

    far = Layer(seed=82)
    air, lamp = ramp("#8f9450")[0], ramp("#ecd860")[0]
    wall, timber, roof = ramp("#3c4236 #4e5542 #636a4e #7c8058"), ramp("#2c3029 #3b4034 #4e5340"), ramp("#2a2f2a #3a4036 #50563f #6c7048")
    thin = lambda t, much: between(t, air, much)
    for i, x in enumerate(range(8, 320, 29)):
        house(far, x + far.rng.uniform(-3, 3), far.rng.uniform(16, 20), int(far.rng.integers(2, 4)), thin(wall, 0.36), thin(timber, 0.3), thin(roof, 0.3), thin(lamp[None], 0.2)[0], i, 15, 1.3)
    far.haze(air, 84, 132, 0.55)
    church, slate = between(ramp("#262d29 #363e36 #485145 #5c6652"), air, 0.2), between(ramp("#1b211f #29302c #38413a #4a5448"), air, 0.2)
    face = far.box(267, H - 88, 283, H)
    far.tone(face, np.where(far.dx(279) < 0, 0.62, 0.3) - 0.01 * far.dx(275) + far.bricks(6, 5, 4), church, 0.3)
    lean = 3.5 * np.clip((H - 88 - far.y) / 34, 0, 1) ** 1.4  # Its spire has gone crooked.
    sharp = 10.5 * np.clip((far.y - H + 124) / 36, 0, 1) ** 1.25
    off = far.dx(275) + lean
    far.tone((np.abs(off) <= sharp) & (far.y >= H - 124) & (far.y < H - 88), np.where(off < sharp * 0.35, 0.72, 0.2) - 0.2 * (far.y % 4 < 1), slate, 0.2)
    far.line((271, H - 131), (272, H - 123), slate[0])
    far.line((269, H - 129), (274, H - 129), slate[0])
    for x in (267, 283):  # A pinnacle on each corner.
        far.tone(far.inside([(x - 2, H - 88), (x, H - 97), (x + 2, H - 88)]), 0.7 - 0.15 * far.dx(x), church, 0)
    far.tone(far.box(265, H - 89, 285, H - 87), 0.9 - 0.02 * far.dx(265) - 0.3 * (far.y > H - 88), church)
    # The church, darker than the houses round it, with nothing before its door.
    for y in (H - 66, H - 46, H - 28):  # Its storeys, each with a course of stone that throws a line of shade.
        far.tone(far.box(267, y, 283, y), 0.95 - 0.05 * far.dx(268), church)
        far.tone(far.box(268, y + 1, 282, y + 1), 0.12 - 0.01 * far.dx(268), church)
    for x in (271, 278):  # The bell loft, open on both sides of its pillar, slatted.
        far.paint(far.pointed(x, 2.4, H - 79, H - 68), slate[0] * 0.8)
        far.paint(far.pointed(x, 2.4, H - 79, H - 68) & (far.y % 3 < 1), church[1])
    far.tone(np.hypot(far.dx(274), far.y - H + 56) < 5, 0.95 - 0.06 * far.dx(274), church)  # A clock, stopped.
    far.paint(np.hypot(far.dx(274), far.y - H + 56) < 3.8, thin(lamp[None], 0.45)[0])
    far.line((274, H - 56), (274, H - 59), slate[0])
    far.line((274, H - 56), (276, H - 55), slate[0])
    wall_ = far.box(283, H - 50, 312, H)
    far.tone(wall_, 0.56 - 0.01 * far.dx(297) + far.bricks(6, 5, 7) - 0.42 * (far.dx(283) < 5) - 0.32 * (far.y < H - 46), church)  # Its nave, in the shade of the tower and the eaves.
    top, eave = H - 71, H - 49
    slope = (far.y - top) / (eave - top)
    far.tone((slope >= 0) & (slope <= 1) & (far.x >= 283) & (far.dx(311) < 3 * slope), 0.9 - 0.35 * slope - 0.22 * ((far.y - top) % 4 < 1) - 0.36 * (far.dx(283) < 4), slate)
    far.tone(far.box(283, top - 1, 283, eave), 0.02 + 0 * far.x, slate)  # The seam where it meets the tower, straight down, and the course of stone it's tucked under.
    far.tone(far.box(283, top - 3, 285, top - 2), 0.8 - 0.4 * (far.y > top - 3), church)
    far.tone(far.box(284, top - 1, 311, top - 1), 1.0 - 0.45 * (far.dx(283) < 4), church)  # The ridge, and the cross at its end.
    far.paint(far.box(309, top - 11, 310, top - 2) | far.box(306, top - 8, 313, top - 7), slate[0])
    for x in (291, 299, 307):
        far.paint(far.pointed(x, 3, H - 38, H - 25), slate[0] * 0.75)  # Set deep in the wall, with a stone bar down the middle.
        far.paint(far.pointed(x, 2, H - 37, H - 26), thin(lamp[None], 0.25)[0])
        far.paint(far.box(x, H - 40, x, H - 26), slate[1])
        far.tone(far.box(x - 3, H - 24, x + 3, H - 24), 0.95 + 0 * far.x, church)
    for x in (287, 295, 303, 311):  # Its buttresses step out toward the ground, lit on the left.
        for y0, w in ((H - 43, 0), (H - 26, 1)):
            far.tone(far.box(x - w, y0, x + 1, H), 0.95 - 0.4 * (far.x > x) - 0.08 * (far.y - y0) * (far.y < y0 + 2), church)
        far.tone(far.box(x + 2, H - 41, x + 2, H), 0.08 + 0 * far.x, church)
    far.paint(far.pointed(275, 5, H - 24, H), church[-1])
    far.paint(far.pointed(275, 4, H - 23, H), slate[0] * 0.7)
    far.tone(far.box(266, H - 5, 313, H), 0.85 - 0.14 * (far.y - H + 5), church)  # The step it stands on.
    far.haze(ramp("#767c42")[0], 104, 150, 0.2)
    keep = far.c[97:, 266:312].copy()
    for i, x in enumerate(range(26, 340, 41)):
        if i == 6:  # The churchyard.
            far.rng.uniform(0, 1, 2)
            continue
        x += 14 * (i == 7)
        house(far, x + far.rng.uniform(-4, 4), far.rng.uniform(18, 23), 2, wall, timber, roof, lamp, 30 + i, 14, 1.2)
    far.haze(ramp("#767c42")[0], 100, 137, 0.6)
    far.c[97:, 266:312] = keep * 0.7 + far.c[97:, 266:312] * 0.3  # The mist thins round the church, so it stands on the ground.

    mid = Layer(seed=83)
    dwall, dtim, droof = ramp("#171a17 #23261f #32352a #454735"), ramp("#0c0e0d #161815 #25271f #3b3c2e"), ramp("#0e100f #191c19 #282b23 #40422f")
    for x, w, n, s, tall, door, mark in ((20, 32, 3, 1, 18, -7, "boards"), (130, 38, 3, 5, 20, 8, "cross"), (242, 28, 2, 9, 23, 2, "cloth")):
        house(mid, x, w, n, dwall, dtim, droof, lamp, s, tall, 1.05, 2, door, mark)
    dark = ramp("#0b0c0b #171916 #262820 #3b3c2c #59583c")
    cart = Piece((62, 36), fit=60, yaw=-14, pitch=10, ground=True, kind="props")  # The corpse cart.
    cart.add(box(34, 2, 14), "old_wood", lies="x")
    for z in (-6.6, 6.6):
        cart.add(box(34, 3, 0.9).at(0, -2.6, z), "old_wood", tone=0.06, lies="x")
    for x, y, z, a in ((-9, -4.6, 1, 6), (0, -5.4, 2, -5), (9, -4.6, 0, 8), (-3, -8.4, -1, 14)):
        cart.add(rod((x - 6, y + 0.4, z), (x + 6, y, z), 3, 2.4).turn(z=a * 0.4), "sail", tone=-0.1)
        cart.add(ring(2.9, 0.5).turn(y=90).at(x + 2, y, z), "rope", tone=-0.1)
    for z in (-8, 8.6):
        cart.add(ring(6.6, 1).size(1, 1, 1.3).at(-1, 2.6, z) | ball(1.6).at(-1, 2.6, z), "wood", tone=-0.1)
        for k in range(4):
            cart.add(rod((-6, 0, 0), (6, 0, 0), 0.55).turn(z=45 * k + 12).at(-1, 2.6, z), "wood")
    cart.add(rod((16, 0, 5), (29, 7, 5), 0.9) | rod((16, 0, -5), (29, 7, -5), 0.9), "wood")
    mid.put(cart.draw(), 82, H - 1, dark, 0.4)
    green = ramp("#3c5a16 #6d8e22 #a8c838 #e0f07a #fbffd0")
    for x in (176,):  # A brazier of burning herbs.
        mid.glow(x, H - 26, 34, ramp("#b4d23c")[0], 0.42)
        mid.flame(x, H - 21, 12, 17, green, x)
        mid.tone((np.abs(mid.dx(x)) < 8 - (mid.y - H + 21) * 0.7) & (mid.y >= H - 21) & (mid.y < H - 14), 0.6 - 0.06 * mid.dx(x) + 0.25 * (mid.y < H - 20), dark)
        mid.limb([[(x + a, H - 15, 0.9), (x + a * 2.1, H, 0.9)] for a in (-3.4, 0.2, 3.4)], dark, 0.2, 1)
        mid.lit(x, H - 18, 26, ramp("#a8c03c")[0], 0.3)
    mid.limb([[(208, H, 1.7), (208, H - 44, 1.2)], [(204, H - 1, 1.6), (212, H - 1, 1.6)]], dark, 0.3, 3)  # A street lamp, out.
    mid.tone(mid.inside([(203, H - 55), (213, H - 55), (211, H - 44), (205, H - 44)]), 0.5 - 0.08 * mid.dx(208) - 0.35 * (np.abs(mid.dx(208)) < 3) * (mid.y > H - 54), dark)
    mid.tone(mid.inside([(201, H - 55), (208, H - 61), (215, H - 55)]), 0.6 - 0.07 * mid.dx(208), dark)
    for x, y in ((208, H - 61), (220, H - 1)):  # Crows.
        mid.paint(mid.box(x - 1, y - 2, x + 1, y) | mid.box(x + 1, y - 3, x + 2, y - 2), dark[0])
        mid.dot(x - 2, y, dark[0])
    mid.tone(mid.y > H - 2.6 - 2 * mid.wave(12, 3), 0.5 + (mid.noise(4, 2, 5) - 0.5) * 0.8, dark[:4])

    g = floor(ramp("#0d0e0c #161714 #20211b #2d2e25 #3d3e31"), 84)
    cobbles(g, ramp("#0b0c0a #2a2c25 #41443a #5a5d4c #787a5f"), 15, 3, 4, 0.4)
    pool = np.hypot(g.dx(27) / 13, (g.y - 11.5) / 2.4) + (g.noise(6, 3, 7) - 0.5) * 0.4 < 1
    g.tone(pool, 0.75 - 0.12 * (g.y - 9) + (g.noise(7, 1, 8) - 0.5) * 0.7, ramp("#2c3a12 #4c611c #75902c #a8c04a"))
    stones(g, 6, ramp("#0a0b09 #232520 #383b30 #505443 #6c7056"), 3, 18)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#98a050", 0.34, 8), "ground": g.image()}


# ---------------------------------------------------------------- The Bone Wastes

def bonewaste():
    sky = Layer(seed=91)
    sky.sky(ramp("#130b0c #241211 #421e14 #6c3018 #9c4c20 #cc7432 #eca050", 15), 1.2, 118)
    sky.stars(16, ramp("#a87a5c")[0], 28)
    sky.moon(200, 74, 27, ramp("#c86a34 #e08c48 #f0aa60 #f8c880"), ramp("#f0a050")[0], 0.42, craters=False)
    sky.clouds(34, 104, ramp("#53241a #7e3a1e #ae5a2a #dc8a44"), 0.57, 120, 7, 11, True, 0.95)

    far = Layer(seed=92)
    air = ramp("#d88a48")[0]
    rock = ramp("#4a2a22 #63382a #804c34 #a06640 #c4884f")
    for x0, x1, tall, s in ((92, 118, 40, 1), (150, 176, 32, 2), (222, 246, 44, 3), (300, 326, 34, 4)):
        far.cliff(x0, x1, tall, between(rock, air, 0.42), s, columns=6, broken=3)
    far.haze(air, 88, 128, 0.45)
    for x0, x1, tall, s in ((26, 78, 56, 5), (252, 298, 62, 6)):
        far.cliff(x0, x1, tall, between(rock, air, 0.1), s, broken=3, strata=8)
    far.cliff(118, 126, 47, between(rock, air, 0.16), 8, columns=5, lean=2)
    for k, (tall, tones, s) in enumerate(((26, "#7a4730 #96593a #b57144 #d28d54", 20), (15, "#5c3426 #77452f #945a38 #b07246", 30))):  # Dunes, a sharp crest to each.
        crest = tall + 9 * (np.abs((far.wave(70, s, 1) - 0.5) * 2) * -1 + 0.6)
        far.hills(crest, ramp(tones), 0.18, s, 0.35, 5)
        far.haze(air, 104, 137, 0.2)

    mid = Layer(seed=93)
    dark, pale = ramp("#1a0f0c #2c1a14 #45291c #643d28 #8a5836"), ramp("#2a1a14 #523a2a #86684a #b89a70 #dcc498")
    spine = [(36, H + 1, 1.2), (44, H - 14, 1.7), (52, H - 32, 2.2), (66, H - 48, 2.6), (86, H - 58, 3.0), (108, H - 58, 3.2), (126, H - 47, 3.4), (137, H - 26, 3.4), (145, H - 8, 3.2)]
    path = np.array(spine)
    long = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(path[:, :2], axis=0).T))])
    along = lambda t: tuple(np.interp(t * long[-1], long, path[:, k]) for k in range(3))

    def rib(t, bow, r, cut=1.0):
        """From the spine out, down and in again, one smooth bend, thinning to its tip."""
        x, y, _ = along(t)
        deep, run = H + 3 - y, []
        for i in range(12):
            q = i / 11 * cut
            run.append((x + bow * math.sin(q * math.pi * 0.86) * (1 + 0.25 * q), y + deep * q, r * (1 - 0.5 * q)))
        return run

    turns = (0.2, 0.3, 0.4, 0.5, 0.6, 0.7)
    mid.limb([rib(t + 0.045, -7, 1.4) for t in turns], ramp("#2c1a14 #45291c #643d28 #7a4c31"), 0, 5)  # The far side's, then the near's, all bending one way.
    mid.limb([rib(t, -11, 2.1) for t in turns], pale, 0, 6)
    mid.limb([spine], pale[:4], 0, 7)
    for i in range(27):  # Its spine, bone by bone, each with its thorn.
        t = 0.03 + i * 0.036
        (x, y, rad), (x1, y1, _) = along(t), along(t + 0.01)
        n = math.hypot(x1 - x, y1 - y)
        nx, ny = (y1 - y) / n, -(x1 - x) / n
        mid.limb([[(x + nx * rad * 0.6, y + ny * rad * 0.6, rad * 0.75), (x + nx * rad * 2.3, y + ny * rad * 2.3, 0.6)]], pale, 0, i)
        mid.limb([[(x, y, rad * 1.02), (x + (x1 - x) / n, y + (y1 - y) / n, rad * 1.02)]], pale, 0, i, 0.6)
    skull = Piece((58, 48), fit=56, yaw=14, pitch=4, ground=True, kind="props")  # And its skull, its jaw in the sand.
    skull.add(ball(10, 8.4, 8).at(6, 0, 0).melt(ball(10, 5, 5.6).at(-9, 5, 0), 4) - ball(3, 2.7, 6).at(1.5, -0.6, 7) - ball(1.2, 1, 5).at(-16, 3.4, 4), "bone")
    skull.paint(ball(3.3, 3, 9).at(1.5, -0.6, 5), "black")
    skull.add(tube([(8, -6, 4), (16, -12, 5), (24, -13, 4), (28, -20, 2)], 2.6, 0.5), "horn", tone=0.24)
    skull.add(tube([(6, -7, -4), (12, -15, -4), (20, -19, -4), (22, -27, -4)], 2.2, 0.5), "horn", tone=0.1)
    skull.add(rod((-16, 11.4, 2), (8, 9, 3), 2, 2.8), "bone", tone=-0.08)
    for i in range(6):
        skull.add(cone(1.1, 3.4).turn(z=180).at(-17 + i * 3, 9.6 - i * 0.2, 4.4), "tooth")
    mid.glow(172, H - 8, 26, ramp("#f0a050")[0], 0.2)
    mid.put(skull.draw(), 172, H + 1, ramp("#2a1a14 #4a3224 #705036 #967350 #b08e68"), 0.2, flip=True)
    for x, h, lean in ((228, 42, 5), (236, 30, -5), (242, 36, 9)):  # Spears left standing.
        mid.limb([[(x, H, 0.8), (x + lean, H - h, 0.7)]], dark, 0.3, x)
        mid.paint(mid.inside([(x + lean - 2, H - h), (x + lean + 0.5, H - h - 7), (x + lean + 3, H - h)]), dark[3])
    mid.limb([[(284, H, 1.3), (286, H - 56, 1.1)], [(280, H - 53, 0.9), (303, H - 54, 0.8)]], dark, 0.4, 9)
    cloth = ramp("#2a0c0c #4c1614 #74221c #9c3626")
    rag = (mid.y > H - 53) & (mid.y < H - 22 - 9 * np.abs(np.sin(mid.dx(287) * 0.55)) - 0.35 * mid.dx(287)) & (mid.dx(287) >= 0) & (mid.dx(287) < 14)
    mid.tone(rag & (mid.noise(4, 5, 4) < 0.76), 0.6 + 0.3 * np.sin(mid.dx(287) * 0.8 + mid.y * 0.09) - 0.008 * (mid.y - H + 53), cloth)
    mid.hills(5 + 5 * mid.wave(40, 3), ramp("#3a2218 #573524 #764a30 #94623c"), 0.35, light=4)
    for x, y in ((150, 44), (164, 38), (172, 50)):  # What waits above.
        mid.line((x - 4, y - 1), (x - 1, y), dark[0])
        mid.line((x - 1, y), (x + 3, y - 2), dark[0])
        mid.dot(x, y + 1, dark[0])

    g = floor(ramp("#2c1a11 #3f2718 #553622 #6c472c #845a38"), 94, 0.4)
    g.tone(g.y < 3 + 3 * g.wave(20, 5), 0.85 - 0.1 * g.y + (g.noise(9, 1.3, 6) - 0.5) * 0.5, ramp("#6c472c #8a5e38 #a87646 #c49258"))
    r = np.random.default_rng(4)
    for cx, cy in ((4, 10), (26, 15), (45, 9), (12, 24), (38, 28), (56, 21)):  # Cracked hardpan, light on each crack's far lip.
        x, y = cx, cy
        for i in range(13):
            g.dot(x, y + 1, ramp("#94683e")[0])
            g.dot(x, y, ramp("#1e110a")[0])
            x, y = x + 1, y + r.choice((-1, 0, 0, 1))
            if i == 6:
                for k in range(4):
                    g.dot(x + (k + 1) // 2, y + k, ramp("#1e110a")[0])
    stones(g, 6, ramp("#24140c #51331f #714a2d #95683f #ba8b58"), 3)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#d89458", 0.3, 9), "ground": g.image()}


# ---------------------------------------------------------------- Stormspire Peaks

FOLDS = ((1, 0.12), (0.25, 0.9), (1, -0.45), (1, 0.75), (0.6, 0.35))  # Its crags' grain, each its own: upright flutes, beds of rock, slabs that lean the one way or the other.


def stormspire():
    sky = Layer(seed=101)
    sky.sky(ramp("#0a0d16 #131927 #212b3e #36455e #566983 #7f92a8 #a4b2c0", 15), 1.3, 122)
    flash, air = ramp("#f4faff")[0], ramp("#8ab4f0")[0]
    storm = ramp("#10151f #1a2231 #273246 #3a4a63 #566a88 #7d93b2")
    lit = ramp("#161d2b #26324a #3c4e6b #5e7596 #8da5c4")
    sky.clouds(50, 92, between(storm[2:], ramp("#4d6080")[0], 0.6), 0.66, 74, 6, 9)
    sky.glow(76, 40, 46, air, 0.3)
    sky.glow(236, 40, 44, air, 0.26)
    sky.clouds(24, 48, storm[1:], 0.7, 110, 10, 5)
    r = np.random.default_rng(4)
    for y, tones, big in ((30, lit, 1.0), (18, between(lit[:5], storm[2], 0.25), 1.2), (6, between(storm[:4], storm[1], 0.4), 1.4)):  # Thunderheads, bank over bank, darker the nearer.
        for k in range(7):
            x, w = (k + r.uniform(0.1, 0.9)) / 7 * 320, r.uniform(24, 44) * big
            heaps = [(x + q * w * 0.8, y + r.uniform(-2, 2) + 4 * abs(q), (0.33 - 0.19 * abs(q)) * w * r.uniform(0.8, 1.2), 0) for q in np.linspace(-1, 1, 9)]
            heaps += [(x + q * w * 0.45, y - w * 0.22 + r.uniform(-2, 2), w * 0.22 * r.uniform(0.7, 1.2), 1) for q in np.linspace(-1, 1, 4)]
            sky.billows(heaps, tones, 9 + k, light=(-0.4, -0.7), v0=0.36, blend=1.0, soft=0.25)
    sky.paint(sky.y < 2, storm[0])
    sky.lit(78, 36, 44, ramp("#a8c8f4")[0], 0.42)
    sky.lit(236, 34, 40, ramp("#a8c8f4")[0], 0.36)
    sky.bolt([(240, 26), (235, 37), (242, 48), (236, 58), (241, 70), (238, 88)], flash, air, 2)

    far = Layer(seed=102)
    mist = ramp("#8496ae")[0]
    rock = ramp("#26334a #35455f #4a5c78 #667a94 #8d9fb4")
    for x, s, ridge in ((44, 1, ((-15, 20), (-7, 40), (-3, 37), (1, 52), (5, 39), (12, 18))), (110, 2, ((-24, 18), (-14, 43), (-9, 38), (4, 66), (9, 58), (12, 61), (24, 20))),
            (168, 3, ((-20, 20), (-8, 47), (-2, 41), (6, 56), (20, 18))), (220, 4, ((-17, 18), (-3, 70), (2, 60), (8, 50), (11, 53), (20, 20))), (268, 5, ((-19, 20), (-10, 38), (-4, 34), (3, 49), (18, 20))), (316, 6, ((-14, 22), (0, 60), (5, 46), (9, 49), (18, 20)))):
        far.massif(x, ridge, between(rock, mist, 0.42), seed=s * 9, grain=0.2, stray=0.45, soft=0.1, folds=FOLDS[s % 5])
    far.haze(mist, 74, 122, 0.5)
    far.bolt([(79, 24), (82, 33), (73, 42), (78, 50), (74, H - 75)], flash, air, 1)  # It finds the peaks.
    for x, s, ridge in (  # Crags the storm has gnawed at: needles, stumps and broken shoulders, no two alike.
            (40, 7, ((-27, 20), (-20, 46), (-16, 43), (-11, 60), (-7, 56), (0, 97), (3, 88), (6, 91), (13, 52), (17, 55), (27, 22))),
            (75, 8, ((-15, 18), (-7, 42), (-4, 41), (-1, 75), (4, 60), (11, 35), (14, 37), (22, 18))),
            (134, 9, ((-28, 18), (-19, 47), (-15, 43), (-3, 86), (0, 78), (3, 80), (11, 48), (15, 52), (27, 20))),
            (214, 10, ((-32, 22), (-22, 58), (-17, 54), (-8, 92), (-5, 89), (-1, 113), (3, 101), (9, 78), (13, 82), (22, 46), (34, 20))),
            (288, 12, ((-27, 20), (-15, 50), (-10, 47), (-3, 80), (1, 76), (7, 99), (10, 84), (18, 45), (27, 20)))):
        far.massif(x, ridge, rock, between(ramp("#6a7e98 #8fa1b6 #b6c4d2 #dbe4ec"), mist, 0.1), 0.31 if s == 10 else 0.2, seed=s * 9, rough=0.8, grain=0.26, stray=0.45, soft=0.1, folds=FOLDS[s % 5], drip=0.3 * (s == 10))
    far.haze(mist, 92, 130, 0.6)
    for k, (tall, tones) in enumerate((("26", "#5d7089 #74879e #92a4b6 #b4c2ce"), ("16", "#4b5d76 #62768e #8092a8 #a4b4c4"))):  # The sea of cloud they stand in.
        g = np.random.default_rng(k + 5)
        swell = np.clip(far.wave(30, 40 + k), 0, 1) ** 2  # It laps higher at some of their feet than at others.
        far.leaves(sorted([(x, H - float(tall) - (9 - 3 * k) * swell[int(x)] + 5 + g.uniform(-3, 3) + q * 9, g.uniform(12, 24), g.uniform(6, 10)) for q in range(3) for x in g.uniform(0, 320, 20)], key=lambda c: c[1]), ramp(tones), 60 + k, 9, 0.3, 0.1)

    mid = Layer(seed=103)
    dark = ramp("#0a0d14 #141a26 #212a3b #334058 #52627c")
    iron = ramp("#0b0d13 #191e28 #2d3543 #4c586a #8290a2")
    for x, h, live in ((26, 72, False), (182, 80, True)):  # Lightning rods on cairns.
        mid.limb([[(x, H - 8, 1.5), (x + 0.5, H - h, 1.0)]], iron, 0.2, x)
        for k, y in enumerate((h - 8, h - 15, h - 22)):
            mid.limb([[(x - 6 + k, H - y + 2, 0.7), (x, H - y, 0.8), (x + 7 - k, H - y + 2, 0.7)]], iron, 0.2, k)
        if live:
            mid.glow(x, H - h - 2, 30, air, 0.6)
            sky.bolt([(188, 28), (180, 38), (186, 48), (x + 1, H - h - 3)], flash, air, 5)
        mid.tone(np.hypot(mid.dx(x + 0.5), mid.y - H + h + 2) < 3, 0.6 - 0.1 * mid.dx(x) + 0.5 * live, ramp("#4a6e9c #8ab8f0 #d0e8ff #ffffff") if live else iron)
        for q, (dx, w, t) in enumerate(((-8, 13, 9), (8, 14, 8), (0, 16, 13), (-3, 9, 17), (4, 8, 15))):
            mid.boulder(x + dx, H - (0 if q < 3 else 7), w, t - (0 if q < 3 else 6), dark, x + q)
    for x, w, h, s in ((80, 25, 45, 1), (246, 28, 54, 2), (130, 19, 27, 3), (302, 20, 31, 4)):  # Standing rocks, split by the frost.
        mid.cliff(x - w / 2, x + w / 2, h, dark, s * 5, columns=5, strata=7, lean=3, broken=16)
    for k, (a, b, sag) in enumerate((((28, H - 58), (76, H - 38), 13), ((184, H - 66), (240, H - 46), 14))):  # Chains between them.
        for i in range(56):
            t = i / 55
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * math.sin(math.pi * t)
            mid.dot(x, y + 1, iron[1], 0.55)
            mid.dot(x, y, iron[1] if i % 3 else iron[4])  # Dark, with a glint on every link, so it shows on rock and cloud alike.
    mid.lit(182, H - 60, 60, ramp("#8ab0e0")[0], 0.22)
    mid.hills(4 + 4 * mid.wave(20, 3), dark[1:], 0.6)
    mid.grass(3, ramp("#28322f #3d4a42 #5a6a5a"), (2, 6), 3, 4, 1.5)

    g = floor(ramp("#0f1219 #181d27 #232a37 #313a49 #434e5f"), 104)
    r = np.random.default_rng(6)
    for row, (y0, deep) in enumerate(((0, 6), (6, 5))):  # Split slate.
        cuts = np.cumsum(r.uniform(8, 14, 5)) - 6 + row * 4
        cuts = np.append(cuts[cuts < 60], 64 + cuts[0])
        for a, b in zip(cuts, cuts[1:]):
            m, half = (a + b) / 2, (b - a) / 2
            on = (np.abs(g.dx(m)) <= half) & (g.y >= y0) & (g.y < y0 + deep)
            slant = (g.dx(m) * r.uniform(-0.12, 0.12))
            g.paint(on, ramp("#0b0e14")[0])
            g.tone(on & (np.abs(g.dx(m)) < half - 0.6) & (g.y < y0 + deep - 1 + slant), 0.75 - 0.1 * (g.y - y0) - 0.2 * g.dx(m) / half + 0.25 * (g.y == y0) - 0.12 * row + (g.noise(6, 1.2, 7) - 0.5) * 0.4, ramp("#262e3c #3a4557 #546175 #74839a #9fb0c2"))
    g.broken(ramp("#0d1017 #171d27 #222b38 #303b4b #43505f"), 11, 12, 7, 6)
    stones(g, 4, ramp("#0a0d13 #252d3a #3a4454 #566274 #7c8a9c"), 3, 13, (4, 9))
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#a8b8cc", 0.4, 10), "ground": g.image()}


# ---------------------------------------------------------------- Emberhold

def emberhold():
    sky = Layer(seed=111)
    sky.sky(ramp("#090506 #160809 #2c0c0c #521510 #862a14 #be4a1c #e87430", 15), 1.4, 126)
    sky.clouds(6, 88, ramp("#140a0b #281011 #4a1a16 #7c3018"), 0.5, 100, 12, 13, True, 0.95)

    far = Layer(seed=112)
    air, lava, hot = ramp("#b04a22")[0], ramp("#f07a28")[0], ramp("#ffd070")[0]
    rock = ramp("#2a1314 #3c1c1b #552826 #733830 #97503c")
    for x, tall, wide, s in ((70, 46, 52, 1), (262, 52, 56, 2), (4, 40, 44, 3)):
        far.peak(x, tall, wide, between(rock, air, 0.3), seed=s * 7)
    far.haze(air, 84, 128, 0.4)
    vx, top = 170, H - 92
    r = np.random.default_rng(5)
    dx = far.dx(vx)
    out = np.clip((np.abs(dx) - 15) / np.where(dx < 0, 128, 112), 0, 1)  # It falls away steep under the rim and long and shallow at its foot.
    rim = 3.2 * (far.noise(5, 1e6, 6) - 0.5) + 1.6 * (far.noise(2.4, 1e6, 7) - 0.5) + np.where(dx < 0, 1.5, -1.5)
    dip = 5 * np.clip(1 - (np.abs(dx + 4) / 9) ** 2, 0, 1)  # A breach in it, where the lava gets out.
    high = 92 * (1 - out) ** 1.75 + (rim * np.clip(1 - out * 7, 0, 1) - dip) + 3 * (far.wave(9, 9) - 0.5) * (out > 0.02)
    body = far.y >= H - high
    fan = dx / np.maximum(far.y - top + 20, 5)  # Everything on it runs out from the crater: gullies, ash and fire.
    ridge = far._along(fan * 26, 1.7, 3) * 0.6 + far._along(fan * 26 + far.y * 0.02, 0.8, 4) * 0.4
    smoke, ash = ramp("#2a100e #4e1d15 #84321a #c4561f #f08a34"), ramp("#1a0d0f #251314 #301919 #391e1d #432421")
    plume = []
    for row in range(10):  # The smoke fills the whole crater, climbs, spreads and leans with the wind.
        t = row / 9
        wide = 10 + 26 * t
        count = 3 + (row > 7)
        for k in range(count):
            q = (k + 0.5) / count * 2 - 1
            plume.append((vx + 56 * t ** 1.5 + wide * q + r.uniform(-2, 2), top + 4 - 64 * t + r.uniform(-3, 3), (6.5 + 10 * t) * r.uniform(0.6, 1.45), r.uniform(-1, 1) + 8 * (1 - t) - 4 * q * q))
    far.glow(vx, top, 74, lava, 0.34)
    plume += [(vx - 8, top + 1, 6, 11), (vx + 1, top - 2, 7, 11), (vx + 9, top + 2, 6, 11), (vx - 3, top - 7, 6, 10), (vx + 7, top - 8, 7, 10)]
    far.billows(plume, smoke, 31, light=(-0.4, 0.75), v0=0.42, fade=(ash, (vx, top + 4), (vx + 22, top - 34)), blend=0.7)
    far.glow(vx, top + 1, 22, hot, 0.6, 0.6)
    far.tone(body, 0.5 - 0.22 * np.tanh(fan * 1.5) + (ridge - 0.5) * 0.75 - 0.1 * out, rock, 0.25)
    far.tone(body & (far.y < H - high + 1.6) & (np.abs(dx) < 19), 0.95 - 0.02 * np.abs(dx), ramp("#8a3a22 #d8702c #ffc060"), 0)  # The rim, lit from inside.
    slopes = far.c.copy()
    for k, (start, bend, reach, thick) in enumerate(((-0.2, -0.24, 78, 3), (-0.24, -0.85, 46, 1.6), (-0.1, 0.22, 86, 2.2), (0.0, 0.62, 58, 1.7), (0.3, 1.0, 30, 1.2))):
        for y in range(int(top) + 3, int(top + reach)):  # Rivers of it, down the gullies, cooling as they go.
            t = (y - top) / reach
            f = start + (bend - start) * min(1, t * 1.6) ** 0.8 + 0.05 * math.sin(y * 0.3 + k * 2) + 0.03 * math.sin(y * 0.77 + k)
            x, w = vx + f * (y - top + 20), thick * (0.55 + 0.7 * t) * (1 if t < 0.85 else (1 - t) / 0.15)
            if H - high[0, int(x) % 320] > y:
                continue
            for q in range(-int(w) - 2, int(w) + 3):
                edge = abs(q) - w / 2
                heat = 1 - 0.75 * t - 0.25 * max(0, abs(q) / max(w, 1))
                if edge <= 0:
                    far.dot(x + q, y, ramp("#a8381a #d8561e #f08a30 #ffc25a #fff0b4")[int(np.clip(heat * 5, 0, 4))])
                elif edge < 1.7:
                    far.dot(x + q, y, lava, 0.34 * (1 - t))
    for x, y in ((150, 30), (158, 22), (163, 34), (186, 26), (180, 36), (194, 38), (146, 40)):  # Thrown up burning.
        far.dot(x, y, hot)
        far.dot(x, y + 1, lava, 0.7)
    far.haze(ramp("#8c361d")[0], 66, 122, 0.55)
    slopes, far.c = far.c, slopes
    far.haze(ramp("#8c361d")[0], 66, 122, 0.55)
    slopes, far.c = far.c, slopes
    for tall, tones, s in ((25, "#2f1514 #44201c #5c2c23 #78392a", 21), (18, "#271213 #391a19 #4e251f #672f25", 23)):  # Its broken skirts, one before the other.
        far.hills(tall + 11 * far.wave(24, s) + 3 * far.wave(6, s + 1), ramp(tones), 0.3, s, 0.3)
        far.haze(ramp("#8c361d")[0], 100, 134, 0.3)
    iron = ramp("#1c0e10 #30181a #4a2523 #6b352c #8f4c38")
    # The giants' foundry. A furnace as big as a hill, banded with iron, still burning,
    fx, foot, tall = 34, H - 14, 50
    down = far.y - foot + tall
    half = 30 * np.sqrt(np.clip(1 - np.clip(1 - down / 40, 0, 1) ** 2, 0.09, 1))  # A dome, with a short neck.
    u = far.dx(fx) / half
    far.glow(fx, foot - tall, 28, lava, 0.5)
    r = np.random.default_rng(9)
    far.billows([(fx + 3 + q * 4 + r.uniform(-3, 3), foot - tall - 4 - q * 5, 6 + q * 1.3, 0) for q in range(6)], ramp("#241012 #3c1a18 #5e2a1e #8c4024"), 12, light=(-0.2, 0.8))
    for side, w, h, k in ((-4, 7, 10, 2), (4, 7, 8, 3)):
        far.flame(fx + side, foot - tall + 1, w, h, ramp("#a8381a #d8561e #f08a30 #ffc25a #fff0b4"), k)
    turn = np.arcsin(np.clip(u, -1, 1))
    far.tone((np.abs(u) <= 1) & (down >= 0) & (far.y <= foot), 0.6 - 0.36 * u - 0.007 * down - 0.24 * ((turn + 3.2) % 0.52 < 0.09) + (far.noise(5, 4, 5) - 0.5) * 0.3, iron, 0.3)
    for y in (0, 14, 28):  # Bands, riveted.
        far.tone((np.abs(u) <= 1 + 1 / half) & (down >= y) & (down < y + 3), 0.85 - 0.42 * u - 0.3 * (down >= y + 2), iron, 0)
        for q in np.linspace(-0.85, 0.85, 5 if y == 0 else 9):
            far.dot(fx + q * half[int(foot - tall + y + 1), 0], foot - tall + y + 1, iron[0])
    mouth = far.pointed(fx, 9, foot - 13, foot)
    far.paint(far.pointed(fx, 12, foot - 13, foot), iron[0])
    far.tone(mouth, 0.4 + 0.045 * (far.y - foot + 18) - 0.05 * np.abs(far.dx(fx)), ramp("#d8561e #f08a30 #ffc25a #fff0b4"), 0.2)
    far.glow(fx, foot - 8, 26, lava, 0.45)
    # and the crane that carried its crucible, stopped in the middle of a pour.
    cx, beam = 280, H - 78
    for side in (-1, 1):
        far.limb([[(cx + side * 24, H - 14, 2.2), (cx + side * 17, beam, 1.8)], [(cx + side * 12, H - 14, 1.5), (cx + side * 17, beam + 14, 1.3)]], iron, 0.2, side + 3)
        far.line((cx + side * 17, beam + 14), (cx + side * 7, beam + 2), iron[2])
        for y in range(6):  # Chains to the crucible's ears.
            far.line((cx + side * 10, beam + 3 + y * 3), (cx + side * 10, beam + 4 + y * 3), iron[4 if y % 2 else 2])
    far.tone(far.box(cx - 23, beam - 2, cx + 23, beam + 2), 0.75 - 0.2 * (far.y - beam + 2) + 0.2 * (far.x % 8 < 1), iron, 0.1)
    pot = (np.abs(far.dx(cx)) <= 11 - 0.018 * np.maximum(far.y - beam - 20, 0) ** 2.05) & (far.y >= beam + 20) & (far.y <= beam + 38)
    far.glow(cx, beam + 19, 24, lava, 0.5)
    far.tone(far.box(cx - 9, beam + 17, cx + 9, beam + 19), 0.9 - 0.05 * np.abs(far.dx(cx)), ramp("#d8561e #f08a30 #ffc25a #fff0b4"), 0)
    far.tone(pot, 0.55 - 0.045 * far.dx(cx) - 0.014 * (far.y - beam - 28), iron, 0.2)
    far.tone(far.box(cx - 13, beam + 20, cx + 13, beam + 22), 0.85 - 0.03 * far.dx(cx) - 0.25 * (far.y > beam + 21), iron, 0)
    for y in range(beam + 20, H - 12):  # The metal runs over its lip.
        far.dot(cx - 13, y, ramp("#ffc25a")[0])
        far.dot(cx - 14, y, ramp("#f08a30")[0], 0.9)
    far.glow(cx - 13, H - 22, 18, lava, 0.6)
    plain = 17 + 10 * far.wave(44, 5)
    far.hills(plain, ramp("#241011 #341818 #4c2420 #6e3626"), 0.6)
    skirts = np.maximum(plain, 25 + 11 * far.wave(24, 21) + 3 * far.wave(6, 22))
    reach = 9 + (13 * far._along(fan * 26, 4.5, 41) + 9 * far._along(dx + 200, 3.4, 42) + 5 * far._along(dx + 200, 1.6, 43)) * np.clip(1.3 - np.abs(dx) / 95, 0, 1)  # Its slopes run out into the plain and break up into scree, so no line shows where the one ends and the other begins.
    kept = (body & (far.y >= H - skirts - 1) & (far.y - (H - 34) < reach)) * 0.9
    far.c = far.c + (slopes - far.c) * kept[..., None]
    r = np.random.default_rng(44)
    scree, rocks = ramp("#120809 #1f1011 #2e1919 #402523 #573630 #774c3f #9c6852"), []
    for k, (at, big, count) in enumerate(((-76, 7, 2), (-49, 9, 2), (-10, 14, 3), (11, 9, 2), (33, 10, 2), (62, 13, 3), (86, 8, 2))):  # What broke off it lies in heaps where the slope runs out: few, large and sharp-cornered, the big ones in front.
        x, y = vx + at, min(H - 34 + reach[0, int(vx + at) % 320] + 5, H - 9)
        far.paint(np.hypot(far.dx(x) / (big * 1.5), (far.y - y - 1) / 2.4) < 1, scree[0], 0.75)  # They stand in their own shade.
        for q in range(count):
            t = q / (count - 1)
            w = big * (0.75 + 0.5 * t) * r.uniform(0.9, 1.15)
            spot, up, tall = x + (q % 2 * 2 - 1) * big * (0.85 - 0.5 * t) + r.uniform(-1, 1), round(y - 2.5 * (1 - t)), w * r.uniform(0.7, 0.95)
            far.block(spot, up + 1, w + 2.6, tall + 2.2, scree[:1], 10 * k + q)  # A dark edge, or they melt into the slope and into each other.
            whole = far.block(spot, up, w, tall, scree, 10 * k + q)
            rocks = [old & ~whole for old in rocks] + [whole]
        for q in range(2):  # One or two that went further.
            far.block(x + r.uniform(-1.9, 1.9) * big, round(y + r.uniform(2, 5)), 4, 3, scree, 10 * k + q + 7)
    molten = np.zeros_like(far.a, bool)
    for k, (x0, to, late) in enumerate(((150, 102, 0), (187, 219, 0), (134, 152, 0.42))):  # The mountain's rivers come down over its skirts and wander out to the road, wider the nearer. The last parts from the first.
        y0 = H - skirts[x0] - 2
        y0 += (H - y0) * late
        last = x0
        for y in range(int(y0), H):
            t = max(y - y0, 0) / max(H - y0, 1)
            cx = x0 + (to - x0) * t ** 1.15 + min(1, 4 * t) * (1.3 + 2.4 * t) * (math.sin(y * 0.4 + k * 2.4) + 0.4 * math.sin(y * 0.9 + k))
            w = (0.9 + 3.6 * t) * (0.6 if late else 1)
            far.lit(cx, y, w * 3 + 4, lava, 0.075)
            a, b = min(last, cx) - w, max(last, cx) + w
            for x in range(math.ceil(a), int(b) + 1):
                heat = 0.5 - 0.12 * t + 0.14 * min(x - a, b - x, 2.4) + 0.2 * (far.noise(6, 1.6, 41)[y, x % 320] - 0.5)  # It skins over at its sides.
                far.dot(x, y, ramp("#6a2212 #a43a18 #d8601e #f08c34 #ffc05a")[int(np.clip(heat * 5, 0, 4))])
                molten[y, x % 320] = True
            last = cx
    for whole in rocks:  # The lava lights the side of a rock that's turned to it, brighter the nearer.
        for side in (-1, 1):
            edge = whole & ~np.roll(whole, -side, 1) & ~molten
            for y, x in zip(*np.nonzero(edge)):
                gap = next((q for q in range(1, 22) if molten[y, (x + side * q) % 320]), None)
                if gap:
                    far.dot(x, y, hot if gap < 7 else lava, 0.8 - 0.02 * gap)
                    far.dot(x - side, y, lava, (0.55 - 0.02 * gap) * whole[y, (x - side) % 320])
    far.haze(ramp("#a03e1c")[0], 108, 137, 0.4)

    mid = Layer(seed=113)
    dark = ramp("#0b0607 #160c0c #241413 #3b201b #623424")
    glow = ramp("#ff8a30")[0]
    for x, columns in ((48, (12, 27, 41, 58, 66, 52, 33, 15)), (216, (18, 36, 60, 74, 68, 45, 38, 20, 9))):  # Basalt, cooled into columns, the fire still in the joints.
        for i in sorted(range(len(columns)), key=lambda i: -columns[i]):
            at, tall = x + (i - len(columns) / 2 + 0.5) * 6, columns[i]
            dx, down = mid.dx(at), mid.y - (H - tall)
            on = (np.abs(dx) <= 3.2) & (down >= np.abs(dx) * 0.35 - 1)
            joint = (mid.y + 5 * i) % 15 < 1
            mid.tone(on, np.where(dx < -1.2, 0.66, np.where(dx < 1.6, 0.44, 0.14)) - 0.2 * joint + (mid.noise(3, 6, i) - 0.5) * 0.2, dark, 0.2)
            mid.tone(on & (down < 1.6 - np.abs(dx) * 0.35 + 1), 0.95 - 0.06 * dx, dark, 0)
        for i, y, n in ((2, 8, 18), (4, 20, 26), (6, 6, 14)):
            at = round(x + (i - len(columns) / 2) * 6)
            mid.glow(at, H - y - n / 2, n * 0.7, glow, 0.3)
            for q in range(n):
                mid.dot(at, H - y - q, ramp("#a03414 #e06a20 #ffb048")[min(2, int(3 * (1 - abs(q - n / 2) / (n / 2))))])
    for x, tall, s in ((124, 44, 1), (262, 52, 2)):
        mid.tree(x, H - 2, tall, 2.6, dark[:4], s, 0.95, 5)
    anvil = piece("anvil")
    mid.glow(306, H - 8, 30, glow, 0.3)
    mid.put(anvil, 306, H - 1, ramp("#0d0708 #1c0f0f #331a17 #5a2c20 #96502c"), 0.3)
    mid.hills(4 + 4 * mid.wave(18, 3), dark[:4], 0.6)
    for x in (30, 108, 238, 280):  # Lava between the rocks.
        mid.glow(x, H - 1, 18, glow, 0.4, 0.6)
        mid.tone((np.abs(mid.dx(x)) < 9 + 4 * mid.noise(5, 1, 4)) & (mid.y > H - 3), 0.9 - 0.06 * np.abs(mid.dx(x)), ramp("#a03414 #e06a20 #ffb048 #ffe898"))
    for i in range(26):  # Sparks.
        mid.dot(mid.rng.uniform(0, 320), mid.rng.uniform(24, H - 10), ramp("#ffb050")[0], mid.rng.uniform(0.5, 1))

    g = Layer(GROUND_TILE_W, GROUND_H, 114)
    seams = ramp("#5e1c10 #a83a16 #e87a28 #ffc864")
    g.broken(ramp("#0a0707 #171011 #251a19 #342523 #493630"), 0, 13, 9, 8, 0.5, seams)
    slabs = Layer(GROUND_TILE_W, GROUND_H, 115)  # The road over it: great worn slabs, whole but for a crack or two.
    cuts = [0, 14, 25, 41, 52, 64]
    for a, b in zip(cuts, cuts[1:]):
        m, half = (a + b) / 2, (b - a) / 2
        low = 7 + (a % 3 == 1)
        on = (slabs.x >= a) & (slabs.x < b) & (slabs.y < low)
        slabs.tone(on, 0.72 - 0.09 * slabs.y - 0.14 * slabs.dx(m) / half + 0.22 * (slabs.y == 0) + (slabs.noise(4, 2, 6) - 0.5) * 0.35 - 0.5 * (slabs.x == b - 1) - 0.3 * (slabs.y == low - 1), ramp("#120c0c #221817 #362825 #4d3a34 #67503f"))
    on = slabs.a > 0
    g.c[on] = slabs.c[on]
    for x, y, n in ((41, 1, 7), (13, 2, 5)):  # Heat showing through.
        for k in range(n):
            g.dot(x - (k % 3 == 2), y + k, seams[min(3, k // 2 + 1)])
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#c05a28", 0.24, 11), "ground": g.image()}


# ---------------------------------------------------------------- The Sunken Library

def books(g, x0, x1, foot, tall, tones, seed, dim=0.0, air=None, gaps=0.16, sets=False):
    """A row of them on a shelf: their backs round, some leaning, some gone. `sets`: they stand in sets of nearly one height and color, plain backs: from afar, single ones are confetti, and sets all alike are railings."""
    r = np.random.default_rng((g.seed, seed))
    x, left = x0, 0
    while x < x1 - 1:
        w, h = int(r.integers(2, 5)), int(tall * r.uniform(0.62, 0.98))
        if sets:
            if left <= 0:
                left, tone_, tall_, there = int(r.integers(3, 8)), tones[int(r.integers(len(tones)))], h, r.random() > gaps
            left, w, h = left - 1, int(r.integers(2, 5)), tall_ - int(r.random() < 0.3) - 2 * int(r.random() < 0.12)
        w = min(w, int(x1 - x))
        if there if sets else r.random() > gaps:
            tone = tone_ * r.uniform(0.8, 1.15) if sets else tones[int(r.integers(len(tones)))]
            tone = tone if air is None else between(tone, air, dim)
            for k in range(w):
                shade = (1.0, 1.3, 0.8, 0.62)[min(k + (w < 3), 3)]
                for y in range(h):
                    g.dot(x + k, foot - y, np.clip(tone * shade * (1.35 if y in (h - 3, 2) and w > 2 and not sets else 1), 0, 235))
        x += w + (r.random() < (0.1 if sets else 0.2))


def passage(g, cx, spring, foot, inside, kind, wall, inks):
    """What's to be seen through an arch: the thickness of its wall on the left, a floor that runs in, and at its end a stair, a lit door or a hall of shelves."""
    glow = ramp("#7ce4d2")[0]
    dx = g.dx(cx)
    g.tone(inside & (dx < -6.5), 0.52 + 0.05 * (dx + 9) - 0.12 * ((g.y - spring) % 6 < 1), wall)  # Its side, where the light falls.
    g.tone(inside & (dx >= -6.5) & (g.y > foot - 5 + 0 * dx), 0.34 + 0.05 * (g.y - foot + 5), wall)
    back = inside & (dx >= -6.5) & (g.y <= foot - 5)
    if kind == "stair":  # Steps up to the left, each lit along its edge.
        for k in range(6):
            step = back & (dx > 8 - 2.6 * (k + 1)) | (inside & (dx >= -6.5) & (dx > 8 - 2.6 * (k + 1)) & (g.y > foot - 5))
            top = foot - 17 + 3 * k
            g.tone(step & (g.y >= top) & (g.y < top + 3), 0.5 - 0.17 * (g.y - top) - 0.015 * dx, wall)
    elif kind == "lamp":  # A door at the far end with a lamp behind it.
        door = (np.hypot(g.dx(cx + 2), np.minimum(g.y - spring - 7, 0)) < 3.6) & (g.y <= foot - 5)
        g.paint(back & (np.hypot(g.dx(cx + 2), (g.y - spring - 11) * 0.8) < 8), glow, 0.18)
        g.tone(door, 0.95 - 0.03 * (g.y - spring), ramp("#3a948c #58b8aa #8ce4d4"))
        g.paint(door & ((np.abs(g.dx(cx + 2)) < 0.8) | (g.y == spring + 10)), wall[1])  # Barred, so it isn't a slab of light.
        g.paint(inside & (g.y > foot - 5) & (np.abs(g.dx(cx + 2)) < 2.5 + (g.y - foot + 5) * 0.6), glow, 0.4)  # It falls on the floor.
    else:  # Shelves down the one side, smaller the further, and light on the water between.
        for k, (at, w) in enumerate(((-5, 4), (0, 3), (3.5, 2))):
            y0, y1 = spring - 5 + 2 * k, foot - 3 - k
            g.tone(back & (dx >= at) & (dx < at + w), 0.3 - 0.03 * k, wall)
            for y in range(int(y0) + 3, int(y1), 4):
                for q in range(w - 1):
                    g.dot(cx + at + 1 + q, y, between(inks[(y + q + k) % 6], glow, 0.25 + 0.12 * k))
                    g.dot(cx + at + 1 + q, y + 1, between(inks[(y + q + k) % 6], wall[1], 0.4))
        g.paint(back & (dx >= 5.5), glow, 0.4)
        g.paint(inside & (g.y > foot - 5) & (dx > 1) & ((g.y + np.floor(dx / 3)) % 2 < 1), glow, 0.35)


def library():
    sky = Layer(seed=121)
    sky.sky(ramp("#060e12 #0a171d #10252c #183840 #245058 #347074", 14), 1.1)
    stone = ramp("#0a171c #122830 #1c3c44 #2a565c #40787a")
    sky.tone((sky.y < 44) & (sky.y > 0), 0.5 - 0.008 * np.abs(sky.dx(96)) + (sky.noise(30, 5, 4, 2) - 0.5) * 0.3, ramp("#0f262e #17363e #20484f #2c5c62"))  # Deep water outside.
    drowned = ramp("#0c2128 #15323a #1e444b")
    for x, w, up, lean in ((22, 4, 17, 0), (31, 4, 10, 0), (48, 5, 21, 0), (150, 5, 19, 0), (159, 4, 12, 0), (178, 5, 23, 0), (216, 4, 11, 0), (228, 5, 20, 0), (237, 5, 15, 0), (262, 4, 9, 0), (296, 5, 22, 0), (306, 4, 14, 0)):  # The rest of it, standing broken in the lake outside.
        shaft = (np.abs(sky.dx(x)) <= w / 2) & (sky.y >= 40 - up + 2 * sky.noise(3, 1e6, x)) & (sky.y < 44)
        sky.tone(shaft, 0.75 - 0.2 * sky.dx(x), drowned, 0.2)
        if up > 18:  # One that still has its head.
            sky.tone((np.abs(sky.dx(x)) <= w / 2 + 2) & (sky.y >= 38 - up) & (sky.y < 41 - up), 0.95 - 0.2 * (sky.y - 38 + up), drowned, 0.2)
    for x, up in ((12, 15), (39, 13), (140, 14), (168, 16), (207, 17), (247, 14), (284, 16), (316, 13)):  # Weed.
        for q in (-2, 0, 2):
            for y in range(int(up * (1 - 0.13 * abs(q)))):
                sky.dot(x + q + 1.6 * math.sin(y * 0.45 + q + x), 43 - y, drowned[1 + (q < 0)])
    cx, cy = 96, 21  # The moon, through the bay under it.
    sky.glow(cx, cy, 60, ramp("#6cc8b8")[0], 0.4)
    sky.moon(98, 17, 7, ramp("#a8dcd0 #ccf0e4 #ecfff6 #ffffff"), ramp("#c8fff0")[0], 0.4)

    far = Layer(seed=122)
    deep = ramp("#2c7074")[0]
    inks = [ramp(t)[0] for t in ("#6a3434", "#3a5c80", "#8a7440", "#54406c", "#3c6a50", "#7a5236")]
    wall = ramp("#0d2026 #173239 #234a50 #35686a #4f8a88 #78b0a6")
    far.tone(far.y >= 40, 0.22 + 0 * far.x, wall)
    span = np.abs((far.x + 37.5) % 80 - 40) / 37  # Every arch springs from one column and comes down on the next but one, so they slide by together.
    rib = np.where(span < 0.9, 29 - 24 * np.sqrt(np.clip(1 - (span / 0.9) ** 2, 0, 1)), 40)
    far.tone((far.y < 35) & (far.y <= rib - 3), 0.34 + far.bricks(11, 6, 3) + 0.004 * far.y, stone[:4])
    far.tone((far.y < 35) & (far.y > rib - 3) & (far.y < rib + 1), 0.7 - 0.17 * (far.y - rib + 2), wall[:5])
    far.tone((far.y < 35) & (span >= 0.92), 0.5 - 0.07 * ((far.x + 77.5) % 80 - 40), wall[:5])
    far.tone((far.y < 35) & (far.y > 26) & (far.y < 31) & (span >= 0.85 + 0.02 * (far.y - 27)), 0.85 - 0.14 * (far.y - 27), wall[:5])  # Where the arches spring.
    far.tone((far.y >= 34) & (far.y < 40), 0.9 - 0.16 * (far.y - 34) - 0.25 * (far.y == 36), wall)  # The beam the vault stands on.
    for x in range(0, 320, 40):
        for y in range(52, H - 8, 11):
            if 84 < y < 96:
                continue
            far.tone(far.box(x + 8, y - 9, x + 37, y), 0.12 + 0.02 * (far.y - y + 9), wall)
            if (x, y < 90) in ((120, True), (280, True), (200, False)):
                continue
            books(far, x + 9, x + 37, y, 8, inks, x + y, 0.45, deep, 0.22, True)
            far.tone(far.box(x + 7, y + 1, x + 38, y + 2), 0.62 - 0.25 * (far.y > y + 1) - 0.004 * far.dx(x + 20), wall)
        for at, spring, foot in ((120, 60, 82), (280, 60, 82), (200, 106, H - 15)):  # A few bays are passages instead, for the eye to rest on.
            if x == at:
                far.tone(far.box(x + 8, foot - 40 if foot < 90 else 97, x + 37, foot), 0.3 + far.bricks(9, 5, 4), wall)
                arch = lambda half: (np.hypot(far.dx(x + 22.5), np.minimum(far.y - spring, 0)) < half) & (far.y <= foot)
                far.tone(arch(11.5), 0.75 - 0.03 * far.dx(x + 22.5), wall)
                far.tone(arch(9.5), 0.02 + 0.012 * (far.y - spring), wall)
                passage(far, x + 22.5, spring, foot, arch(9.5), ("lamp", "stair", "hall")[(120, 280, 200).index(at)], wall, inks)
        pillar = far.box(x - 1, 40, x + 6, H)
        far.tone(pillar, 0.66 - 0.085 * far.dx(x + 2.5) - 0.12 * (far.dx(x + 2.5) % 3 < 1), wall)
        for y0, y1, w in ((38, 41, 6), (42, 43, 4.5), (H - 18, H - 15, 5.5)):
            far.tone(far.box(x + 2.5 - w, y0, x + 2.5 + w, y1), 0.8 - 0.06 * far.dx(x + 2.5) - 0.18 * (far.y - y0), wall)
    far.tone(far.box(0, 91, 319, 94) | (far.y == 92), 0.85 - 0.18 * (far.y - 91), wall)  # The gallery's floor, and its rail.
    far.tone((far.y > 83) & (far.y < 91) & (far.x % 5 < 1), 0.6 + 0 * far.x, wall)
    far.tone((far.y == 83) | (far.y == 82), 0.85 - 0.25 * (far.y - 82), wall)
    far.haze(deep, 60, 128, 0.42)
    far.c, far.a = np.roll(far.c, 15, 1), np.roll(far.a, 15, 1)  # So the moon hangs in the middle of an arch.
    for a, w0, w1, s in ((-16, 10, 26, 0.3), (6, 12, 34, 0.34), (34, 7, 20, 0.22)):  # The moon falling through the water.
        far.beam((cx - 4 + a * 0.3, 0), (cx + a * 2.2, H), w0, w1, ramp("#9cecd8")[0], s)
    water = far.y > H - 15
    far.tone(water, 0.45 - 0.02 * (far.y - H + 15) + (far.noise(20, 1.3, 7) - 0.5) * 0.6 + 0.3 * np.exp(-(far.dx(cx + 8) / 26) ** 2), ramp("#16343a #22505a #347074 #559a94 #90d4c4"))

    mid = Layer(seed=123)
    dark = ramp("#050c0f #0b171b #142429 #213a3f #38585a")
    lamp = ramp("#7cf0dc")[0]
    dimmed = [between(c, dark[1], 0.35) for c in inks]

    def case(x, w, h, gaps=0.25, fallen=False):
        """A great bookcase, or one that fell flat on its side: whichever it is, it stands square on the floor."""
        own = Layer(seed=int(x))
        own.tone(own.box(160 - w / 2, H - h, 160 + w / 2, H), 0.62 - 0.02 * own.dx(160) + (own.noise(2, 9, 3) - 0.5) * 0.4, dark)
        own.paint(own.box(163 - w / 2, H - h + 4, 157 + w / 2, H - 3), dark[0])
        for y in range(H - h + 16, H - 2, 13):
            books(own, 163 - w / 2, 158 + w / 2, y - 1, 10, dimmed, y, gaps=gaps)
            own.tone(own.box(162 - w / 2, y, 158 + w / 2, y + 1), 0.85 - 0.35 * (own.y > y), dark)
        for y0, y1, over in ((h + 3, h + 2, 3), (h + 1, h, 2), (h - 1, h - 2, 1), (3, 0, 2)):  # Its cornice, stepped, and its foot.
            own.tone(own.box(160 - w / 2 - over, H - y0, 160 + w / 2 + over, H - y1), 0.95 - 0.1 * over + 0.12 * (own.y == H - y0) - 0.012 * own.dx(160), dark)
        im = own.image().crop((160 - w // 2 - 3, H - h - 3, 160 + w // 2 + 4, H))
        if fallen:
            im = im.transpose(Image.Transpose.ROTATE_90)
        mid.put(im, x, H)
        if fallen:  # The light finds what is now its top.
            mid.tone(mid.box(x - im.width / 2 + 3, H - im.height + 2, x + im.width / 2 - 1, H - im.height + 3), 0.95 - 0.3 * (mid.y - H + im.height - 2), dark)

    case(38, 36, 86)
    case(302, 30, 73, 0.3)
    case(154, 32, 72, 0.3, True)
    for x, h in ((214, 36), (268, 42)):  # Lamps of glowing water.
        mid.glow(x, H - h, 32, lamp, 0.5)
        mid.limb([[(x, H - h + 4, 0.9), (x, H - 3, 1.1)], [(x - 5, H - 1, 1.3), (x, H - 4, 1.2), (x + 5, H - 1, 1.3)]], dark, 0.2, 1)
        mid.tone(np.hypot(mid.dx(x), mid.y - H + h) < 4.6, 0.85 - 0.09 * (mid.dx(x) + mid.y - H + h), ramp("#2a9c94 #58d4c4 #a4f8e8 #f0fffa"))
        mid.paint(mid.box(x - 2, H - h - 6, x + 2, H - h - 5) | mid.box(x - 3, H - h + 4, x + 3, H - h + 4), dark[1])
    r = np.random.default_rng(3)
    for x in (70, 160, 238):  # Heaps of ruined ones.
        for row in range(4):
            for q in range(4 - row):
                bx = x + (q - (3 - row) / 2) * 8 + r.uniform(-1.5, 1.5)
                tone = dimmed[int(r.integers(6))]
                mid.paint(mid.box(bx - 4, H - 3 - row * 3, bx + 3, H - 1 - row * 3), tone * 0.7)
                mid.paint(mid.box(bx - 4, H - 3 - row * 3, bx + 3, H - 3 - row * 3), tone * 1.35)
                mid.line((bx + 4, H - 3 - row * 3), (bx + 4, H - 2 - row * 3), ramp("#a89c78")[0])
    mid.tone(mid.y > H - 2, 0.5 + (mid.noise(9, 1, 5) - 0.5), ramp("#122a30 #22484e #3f7474"))

    g = Layer(GROUND_TILE_W, GROUND_H, 124)
    tile = (g.x // 16 + (g.y - 4) // 8) % 2
    edge = (g.x % 16 < 1) | ((g.y - 4) % 8 < 1)
    u, w = (g.x % 16 - 8) / 8, ((g.y - 4) % 8 - 4) / 4
    star = np.abs(u) + np.abs(w) < 0.62
    g.tone(g.a >= 0, 0.7 - 0.011 * g.y - 0.36 * tile + 0.16 * star * (1 - 2 * tile) * -1 - 0.35 * edge + 0.1 * (w < -0.6) + (g.noise(5, 3, 2) - 0.5) * 0.25, ramp("#081216 #10232a #1b383e #2a5257 #417270"))
    g.tone(g.y < 4, 0.75 - 0.18 * g.y + (g.noise(9, 1, 5) - 0.5) * 0.5, ramp("#1a383e #2f5e62 #509088 #98dccc"))
    shine = g.noise(13, 1.6, 8, 2)
    g.paint((shine > 0.74) & (g.y > 4), ramp("#7cd0c0")[0], 0.28)
    g.paint((shine > 0.84) & (g.y > 4), ramp("#b0f0e0")[0], 0.4)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#64b0a8", 0.26, 12), "ground": g.image()}


# ---------------------------------------------------------------- The Hollow Cathedral

GLASS = [ramp(t)[0] for t in ("#b02c3c", "#3660b4", "#e0aa44", "#3a8a60", "#6a4aa8", "#4a86c8")]


BEATS = 8  # How many pictures a flying book has.


def flying_book(frame=0):
    """A book on the wing, seen from a little above: its covers beat down hard and come up slowly, and it rises on every beat."""
    turn = frame / BEATS * 2 * math.pi
    lift = 0.95 * math.sin(turn + 0.5 * math.sin(turn))
    im = Image.new("RGBA", (22, 30))
    page, cover = ramp("#6e705e #a09c80 #cfc6a4 #ece4c6"), ramp("#4a2024 #7a3436")

    def put(x, y, color):
        if 0 <= x < 22 and 0 <= y < 30:
            im.putpixel((int(x), int(y)), (*(int(c) for c in color), 255))

    base = 9 + round(1.5 * math.sin(turn + 0.4))
    for side in (-1, 1):
        px, py = 0.0, 0.0
        for k in range(1, 41):  # Out along the page: it bends, its edge trailing behind the beat.
            t = k / 40
            slope = lift * (1.15 - 0.3 * t) - 0.75 * t * math.cos(turn) * 0.8
            px, py = px + 0.225 * math.cos(slope), py + 0.225 * math.sin(slope)
            x, y = 10.5 + side * (px + 0.3), base - round(py)
            face = 2.4 + 0.7 * (side < 0) - 0.9 * abs(slope) - (t < 0.12)
            for q in range(6):
                put(x, y + q, page[int(np.clip(face - (q in (2, 4) and 0.25 < t < 0.85), 0, 3))])
            put(x, y + 6, cover[int(side < 0)])
            if t > 0.94:
                for q in range(1, 6):
                    put(x, y + q, page[0])
    for q in range(7):
        put(10, base + q, page[0])
        put(11, base + q, page[0])
    put(10, base + 7, cover[0])
    put(11, base + 7, cover[0])
    over = max(im.getbbox()[3] - 22, 0)  # At the end of the beat its wings hang low: it's lifted so their tips aren't cut off.
    return im.crop((0, over, 22, 22 + over))


def flying_books():
    """The frames of a book flying near, and of one far off: smaller, and gone into the library's air."""
    near = [flying_book(i) for i in range(BEATS)]
    far = [Image.fromarray(np.uint8(np.dstack([np.array(b)[..., :3] * 0.62 + np.array([44, 112, 116]) * 0.38, np.array(b)[..., 3]]))).resize((14, 14), 0) for b in near]
    return near, far


def adrift(steps=96):
    """The library's pictures with its books on the wing, for showing: each goes its own round, and comes back to where it began."""

    layers = LANDS["library"]()
    book, far = flying_books()
    flock = ((0.0, 62, 58, 26, 9, 1, 0, True), (0.45, 128, 42, 34, 7, -1, 3, True), (0.7, 196, 60, 30, 8, 1, 5, True), (0.15, 160, 74, 40, 6, 1, 2, False), (0.6, 84, 88, 30, 5, -1, 6, False))
    still = scene(layers, dict(crossed())["library"])
    out = []
    for i in range(steps):
        im = still.copy()
        for start, x, y, wide, tall, way, beat, near in flock:
            a = 2 * math.pi * (start + way * i / steps)
            pic = (book if near else far)[(i + beat) % BEATS]
            im.alpha_composite(pic, (round(x + wide * math.cos(a)) - pic.width // 2, round(y + tall * math.sin(2 * a)) - pic.height // 2))
        out.append(im)
    return out


def cathedral():
    sky = Layer(seed=131)
    stone = ramp("#0c0a12 #151220 #211c30 #312a44 #463c5c #64587c")
    lead = ramp("#0b0910")[0]
    sky.tone(sky.a >= 0, 0.2 + 0.0016 * sky.y + sky.bricks(12, 7, 3) * 0.7 * (sky.y > 1), stone, 0.3)
    cx, cy, R = 160, 46, 27  # The rose window, whole.
    dx, dy = sky.dx(cx), sky.y - cy
    d, a = np.hypot(dx, dy), (np.arctan2(dy, dx) / (2 * math.pi)) % 1
    sky.glow(cx, cy, 72, ramp("#a078c0")[0], 0.36)
    sky.tone(d < R + 4, 0.75 - 0.012 * (dx + dy) - 0.2 * (np.abs(d - R - 1.5) > 1.6), stone)
    sky.paint(d < R, lead)
    leaf12, leaf8 = np.abs((a * 12) % 1 - 0.5), np.abs((a * 8) % 1 - 0.5)
    outer = (d > R * 0.56) & (d < R - 1.2) & (leaf12 < 0.5 - 1.05 / np.maximum(d * 0.52, 1))
    inner = (d > 5.2) & (d < R * 0.52) & (leaf8 < 0.5 - 0.95 / np.maximum(d * 0.78, 1))
    pick = np.where(outer, np.floor(a * 12) * 5 % 6, np.floor(a * 8) * 2 % 6 + 0).astype(int) % 6
    light = 1.12 - 0.28 * (d / R) + (sky.noise(3, 3, 5) - 0.5) * 0.3
    glass = np.array(GLASS)[pick] * light[..., None]
    sky.paint(outer | inner, np.clip(glass, 0, 255))
    sky.paint(outer & (np.abs(d - R * 0.8) < 2.6) & (leaf12 < 0.2), np.clip(np.array(GLASS)[(pick + 2) % 6] * 1.25, 0, 255))
    sky.tone(d < 4, 0.9 - 0.1 * d, ramp("#c08030 #ecc060 #fff0b8"))

    far = Layer(seed=132)
    cold = ramp("#8f80c8")[0]
    for x in range(0, 320, 40):  # The arcade, open before the rose.
        if x not in (160,):
            px = x
            far.tone(far.box(px - 3, 34, px + 3, H - 18), 0.66 - 0.1 * far.dx(px) - 0.16 * (far.dx(px) % 3 < 1), stone)
            for y0, y1, w in ((31, 35, 5.5), (36, 37, 4), (H - 24, H - 18, 5)):
                far.tone(far.box(px - w, y0, px + w, y1), 0.85 - 0.07 * far.dx(px) - 0.12 * (far.y - y0), stone)
        if x in (120, 160):
            continue
        ring_out, ring_in = far.pointed(x + 20, 20, 33, 33), far.pointed(x + 20, 16.5, 33, 34)
        far.tone(ring_out & ~ring_in & (far.y < 34), 0.7 - 0.012 * far.dx(x + 20), stone)
        win = far.pointed(x + 20, 8, 60, H - 26)
        far.glow(x + 20, 80, 40, cold, 0.24)
        far.tone(far.pointed(x + 20, 10, 60, H - 25), 0.62 - 0.03 * far.dx(x + 20), stone)
        far.paint(win, lead)
        k = x // 40
        u, w = far.dx(x + 20), far.y - 50
        lat = ((u + w * 0.5) % 6 < 1) | ((u - w * 0.5) % 6 < 1)
        pane = np.floor((u + w * 0.5) / 6) * 2 + np.floor((u - w * 0.5) / 6) * 3 + k
        tint = np.array([between(c, ramp("#8c7cc0")[0], 0.62) for c in GLASS])[pane.astype(int) % 6] * (1.1 - 0.006 * w)[..., None]
        far.paint(win & ~lat & (np.abs(u) > 0.6) & far.pointed(x + 20, 7, 60, H - 27), np.clip(tint, 0, 255))
        far.paint(win & (np.abs(far.y - 78) < 1) | win & (np.abs(far.y - 96) < 1), lead)
    far.tone(far.y > H - 19, 0.6 - 0.02 * (far.y - H + 19) + far.bricks(15, 6, 4) * 0.8 + 0.25 * (far.y < H - 17), stone)
    for i in range(9):  # Kings of stone in a row under the rose, no two whole.
        if i in (2, 6):
            continue
        x = 128 + i * 8
        far.tone(far.box(x - 2, 92 + (i % 3), x + 2, H - 19), 0.68 - 0.12 * far.dx(x) - 0.1 * (far.dx(x) % 2 < 1), stone)
        far.tone(np.hypot(far.dx(x), far.y - 89 - (i % 3)) < 2.4, 0.74 - 0.13 * far.dx(x), stone)
    far.tone(far.box(122, H - 22, 198, H - 19) | far.box(122, 80, 198, 82), 0.85 - 0.15 * (far.y % 3), stone)
    for a0, col, s in ((-24, "#c84858", 0.2), (-8, "#e8b860", 0.24), (10, "#5a88d8", 0.22), (28, "#58a880", 0.16)):  # Colored light, slanting down.
        far.beam((cx + a0 * 0.5, 60), (cx + a0 * 2.6 - 14, H), 7, 20, ramp(col)[0], s)
    far.haze(ramp("#5a4a78")[0], 90, 137, 0.35)

    mid = Layer(seed=133)
    dark = ramp("#08060c #110e18 #1c1826 #2c2539 #453a56")
    flame = ramp("#ffc860")[0]
    for x in (38, 262):  # The great piers.
        dxx = mid.dx(x)
        mid.tone(np.abs(dxx) < 9, 0.55 - 0.045 * dxx - 0.3 * (np.abs(dxx) % 4.5 < 1) + mid.bricks(40, 17, 3) * 0.7, dark)
        for y0, y1, w in ((H - 12, H, 13), (H - 16, H - 13, 11), (22, 25, 11.5), (18, 21, 13)):
            mid.tone((np.abs(dxx) < w) & (mid.y >= y0) & (mid.y <= y1), 0.8 - 0.04 * dxx - 0.07 * (mid.y - y0), dark)
    red = ramp("#22080e #40101a #641a26 #8a2a34 #ac4644")
    for x in (102, 222):  # Torn banners, a sun on each.
        dxx = mid.dx(x)
        hem = 58 - 10 * np.abs(np.sin(dxx * 0.62 + x)) - 4 * (np.abs(dxx) < 2)
        on = (np.abs(dxx) < 9.5) & (mid.y < hem) & ((mid.noise(3, 6, 5) < 0.8) | (mid.y < 34))
        mid.tone(on, 0.55 + 0.24 * np.sin(dxx * 0.75 + 1) - 0.02 * dxx - 0.003 * mid.y, red)
        mid.paint(on & (np.abs(np.abs(dxx) - 8) < 0.6), ramp("#8a6a34")[0])
        sun = np.hypot(dxx, mid.y - 24)
        ray = (sun < 7.2) & (sun > 4.4) & ((np.arctan2(mid.y - 24, dxx) * 8 / (2 * math.pi)) % 1 < 0.45)
        mid.tone(on & ((sun < 3.6) | ray), 0.7 - 0.05 * dxx, ramp("#6a4a20 #a07c38 #ccaa58"))
        mid.paint((np.abs(dxx) < 12) & (mid.y < 2) & (mid.y > 0), ramp("#8a6a34")[0])
    for x in (142, 304):  # Candelabra.
        iron = ramp("#0c0a10 #1f1a24 #3a3036 #6a5638 #a8883e")
        mid.glow(x, H - 42, 34, flame, 0.42)
        mid.limb([[(x, H - 2, 1.4), (x, H - 34, 1.0)], [(x - 6, H - 1, 1.1), (x, H - 5, 1.3), (x + 6, H - 1, 1.1)]] + [[(x, H - 28, 0.9), (x + s * 5, H - 27, 0.9), (x + s * 9, H - 33, 0.9)] for s in (-1, 1)], iron, 0.2, 1)
        for dxc, y in ((-9, 34), (0, 37), (9, 34)):
            mid.paint(mid.box(x + dxc - 1, H - y - 5, x + dxc + 1, H - y), ramp("#d8c8a0")[0])
            mid.paint(mid.box(x + dxc + 1, H - y - 4, x + dxc + 1, H - y), ramp("#9a8468")[0])
            mid.dot(x + dxc, H - y - 6, ramp("#ff9a30")[0])
            mid.dot(x + dxc, H - y - 7, ramp("#ffe898")[0])
            mid.dot(x + dxc, H - y - 8, flame)
        mid.lit(x, H - 36, 16, flame, 0.3)
    wood = ramp("#0b0809 #1c1518 #32262a #4e3b3f #72585a")
    for x, broken in ((78, 0), (190, 9)):  # Pews, turned to the altar: their backs, two boards between carved ends.
        for y0, y1, lift in ((19, 17, 0.3), (16, 11, 0.02), (9, 5, -0.06)):
            on = mid.box(x - 15, H - y0, x + 15 - (broken if y0 == 16 else 0), H - y1)
            mid.tone(on, 0.5 + lift - 0.05 * (mid.y - H + y0) - 0.006 * mid.dx(x) + (mid.noise(12, 1, y0 + x) - 0.5) * 0.4, wood, 0.2)
        for side in (-1, 1):
            ex = x + side * 16
            mid.tone(mid.box(ex - 2, H - 20, ex + 2, H), 0.62 - 0.12 * mid.dx(ex) + 0.1 * (mid.y < H - 18), wood, 0)
            mid.tone(np.hypot(mid.dx(ex), mid.y - H + 22) < 2.4, 0.75 - 0.12 * (mid.dx(ex) + mid.y - H + 22), wood, 0)
            mid.tone(mid.box(ex - 3, H - 2, ex + 3, H), 0.7 - 0.1 * mid.dx(ex), wood, 0)
    for x in (118, 206, 288, 12):  # Fallen stone.
        for q, (dxr, w, h) in enumerate(((-5, 9, 5), (3, 11, 7), (9, 7, 4))):
            mid.boulder(x + dxr, H, w, h, dark, x + q)
    mid.tone(mid.y > H - 2, 0.55 + (mid.noise(5, 1, 5) - 0.5) * 0.7, dark)

    g = Layer(GROUND_TILE_W, GROUND_H, 134)
    tile = (g.x // 16 + (g.y - 5) // 8) % 2
    u, w = g.x % 16, (g.y - 5) % 8
    vein = np.abs(g.noise(9, 6, 3, 2) - 0.5) < 0.025
    g.tone(g.a >= 0, 0.74 - 0.38 * tile - 0.008 * g.y - 0.4 * ((u < 1) | (w < 1)) + 0.12 * ((w >= 1) & (w < 2)) + 0.12 * vein + (g.noise(7, 4, 4) - 0.5) * 0.18, ramp("#0b0910 #17141e #26222e #3a3544 #524c5e #6e6678"))
    g.tone(g.y < 5, 0.85 - 0.13 * g.y - 0.3 * (g.x % 21 < 1) * (g.y > 0), ramp("#0d0b12 #262130 #40394c #5c5468 #7c7288"))
    for x, y, col in ((9, 9, "#c84858"), (30, 17, "#e8b860"), (50, 10, "#5a88d8"), (20, 27, "#7a68c0"), (54, 28, "#c84858")):  # The window's colors lying on it.
        g.paint(np.abs(g.dx(x) + (g.y - y) * 0.8) / 7 + np.abs(g.y - y) / 3.4 < 1, ramp(col)[0], 0.16)
    r = np.random.default_rng(8)
    for cx0, cy0 in ((14, 11), (42, 21)):
        x, y = cx0, cy0
        for i in range(9):
            g.dot(x, y, ramp("#08060c")[0])
            x, y = x + r.choice((0, 1)), y + r.choice((0, 1, 1))
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#8068a0", 0.24, 13), "ground": g.image()}


# ---------------------------------------------------------------- The Abyssal Spire

def abyss():
    sky = Layer(seed=141)
    sky.sky(ramp("#040308 #0a0713 #130b22 #211238 #351d54 #542c74 #7c4494", 15), 1.45, 128)
    dust = sky.noise(80, 26, 4, 4)
    sky.paint((dust > 0.52) & (sky.y > 1), ramp("#6a3c98")[0], np.floor(np.clip((dust - 0.52) * 16 + sky.bayer * 0.7, 0, 3)) / 3 * 0.3)
    sky.stars(80, ramp("#c4b8ec")[0], 96)
    cyan, pale = ramp("#4fd1e0")[0], ramp("#c8fbff")[0]
    cx, cy, R = 90, 40, 17  # The black sun.
    d = np.hypot(sky.dx(cx), sky.y - cy)
    sky.glow(cx, cy, 62, cyan, 0.42)
    a = np.arctan2(sky.y - cy, sky.dx(cx))
    flare = 2 + 4.5 * (0.5 + 0.5 * np.sin(a * 7 + 1)) ** 3 + 3 * (0.5 + 0.5 * np.sin(a * 11 + 2)) ** 3
    sky.paint((d >= R) & (d < R + np.clip(flare, 0.8, 9)), ramp("#2f9cb4")[0], 0.6)
    sky.paint((d >= R) & (d < R + np.clip(flare * 0.45, 0.6, 5)), cyan, 0.85)
    sky.paint((d >= R - 0.8) & (d < R + 0.7), pale)
    sky.paint(d < R - 0.6, ramp("#030206")[0])
    r = np.random.default_rng(6)
    for x, y, n in ((184, 10, 30), (252, 52, 28)):  # Rifts, light behind them.
        run, x0 = [], x
        for i in range(n * 2):  # Close enough together to be one tear.
            run.append((x, y, 3.0 * math.sin(math.pi * (i + 0.5) / n / 2) ** 1.2 * r.uniform(0.8, 1.05)))
            x, y = x + 0.7, y + (0.32 if x0 < 200 else 0.12) + 0.6 * math.sin(i * (0.4 if x0 < 200 else 0.27) + x0)
        mx, my = run[n][0], run[n][1]
        sky.glow(mx, my, 34, ramp("#8c5ad8")[0], 0.5)
        for x, y, w in run:
            for k in range(-int(w) - 1, int(w) + 2):
                sky.dot(x, y + k, pale if abs(k) < w * 0.5 else cyan if abs(k) <= w else ramp("#2c6c94")[0], 1 if abs(k) <= w else 0.7)

    far = Layer(seed=142)
    air = ramp("#5c3684")[0]
    rock, lip = ramp("#181126 #271c3c #3a2b56 #544074 #7a609a"), ramp("#3c2e58 #5a4680 #8068a8 #a890cc")
    for x, tall, wide, s in ((14, 34, 40, 1), (92, 26, 44, 2), (180, 38, 46, 3), (262, 30, 44, 4)):
        far.peak(x, tall, wide, between(rock, air, 0.35), seed=s * 5)
    far.haze(air, 100, 132, 0.4)
    for x, y, w, deep, s in ((142, 50, 30, 26, 2), (300, 58, 26, 22, 4), (56, 70, 44, 38, 1), (230, 76, 52, 44, 3)):
        tones = between(rock, air, 0.3 if w < 35 else 0.05)
        far.glow(x, y + deep * 0.8, w * 0.7, cyan, 0.24)
        lit = between(lip, air, 0.3 if w < 35 else 0.05)
        if s == 1:  # Each carried off something else: a crown of claws that still holds what it was built to hold,
            for step in range(3):
                far.tone(far.box(x - 13 + step * 3, y - 2 - step * 2, x + 13 - step * 3, y - step * 2), 0.9 - 0.25 * (far.y - y + 2 + step * 2) - 0.015 * far.dx(x), tones)
            far.glow(x, y - 23, 24, cyan, 0.5)
            for side in (-1, 1):
                for out, tall, thick in ((17, 41, 2.3), (10, 27, 1.7)):
                    curve = [(x + side * (3 + (out - 3) * math.sin(math.pi * min(t * 1.25, 1.35) / 2.1) - out * 0.62 * max(0, t - 0.55) ** 1.3 * 2.4), y - 3 - tall * t, thick * (1 - t) ** 0.7 + 0.4) for t in np.linspace(0, 1, 12)]
                    far.limb([curve], tones, 0.3, out, 0.62 if side < 0 else 0.42)
            far.tone(far.inside([(x, y - 34), (x + 4, y - 24), (x, y - 13), (x - 4, y - 24)]), np.where(far.dx(x) < 0, 0.9, 0.5) - 0.012 * (far.y - y + 24), ramp("#26697a #2f9cb4 #4fd1e0 #c8fbff"), 0)
        if s == 2:  # a tree that died standing,
            far.tree(x - 1, y, 27, 2, tones, 4, 0.7, 4, bare=0.5)
        if s == 3:  # a gate to nowhere and the stairs up to it,
            for step in range(4):
                far.tone(far.box(x - 15 + step * 2, y - 2 - step * 2, x + 15 - step * 2, y - step * 2), 0.9 - 0.25 * (far.y - y + 2 + step * 2) - 0.012 * far.dx(x), tones)
            gate, hole = far.pointed(x, 8.5, y - 23, y - 8), far.pointed(x, 4.6, y - 22, y - 8)
            far.tone(gate & ~hole, 0.6 - 0.035 * far.dx(x) + far.bricks(5, 4, 2, far.dx(x) + 50), tones, 0.2)
            far.glow(x, y - 17, 13, cyan, 0.4)
            far.paint(hole, ramp("#2f9cb4")[0], 0.75)
            far.paint(far.pointed(x, 2.4, y - 20, y - 9), pale, 0.55)
            for dx, tall in ((-20, 19), (19, 10)):
                far.tone(far.box(x + dx - 1.5, y - tall, x + dx + 1.5, y), 0.65 - 0.14 * far.dx(x + dx), tones)
                far.tone(far.box(x + dx - 2.5, y - tall, x + dx + 2.5, y - tall + 1), 0.9 - 0.1 * far.dx(x + dx), tones)
        if s == 4:  # and a needle of black stone with its rune still lit.
            far.tone(far.inside([(x - 3.4, y), (x - 2.2, y - 24), (x, y - 29), (x + 2.2, y - 24), (x + 3.4, y)]), np.where(far.dx(x) < 0.5, 0.85, 0.25), tones, 0)
            far.glow(x, y - 14, 9, cyan, 0.4)
            for q in ((0, 0), (0, 1), (0, 2), (0, 3), (-1, 1), (1, 2)):
                far.dot(x + q[0], y - 16 + q[1], cyan)
        far.island(x, y, w, deep, tones, lit, s)
        for q in range(2):
            far.island(x + (q - 0.5) * w * 0.7, y + deep * (0.75 + 0.35 * q) + 3, 6 - q, 5, tones, tones[2:], s + 9 + q)
    for x, y, n in ((133, 52, 7), (292, 60, 8), (213, 80, 5), (40, 72, 6)):  # Chains hang from them, holding nothing.
        for i in range(n):
            top = y + i * 4
            for q in ((0, 0), (-1, 1), (1, 1), (-1, 2), (1, 2), (0, 3)) if i % 2 else ((0, -1), (0, 0), (0, 1), (0, 2), (0, 3), (0, 4)):
                far.dot(x + q[0], top + q[1], lip[2 if q[0] <= 0 else 1])
    far.hills(12 + 8 * far.wave(44, 5), ramp("#1a1229 #291d3e #3c2b56 #573f74"), 0.6)
    far.haze(ramp("#5a3480")[0], 112, 137, 0.4)

    mid = Layer(seed=143)
    dark = ramp("#07050c #0f0b18 #1a1429 #2b2142 #4a3a6c")
    for x, tall, wide, s in ((98, 74, 13, 1), (216, 60, 12, 2), (306, 68, 13, 3)):  # Obsidian, sharp as it broke.
        mid.peak(x, tall, wide, dark, seed=s * 7, steep=1.1)
        mid.peak(x + 9, tall * 0.45, wide * 0.6, dark, seed=s * 7 + 1, steep=1.0)
        for k in range(4):  # Runes down each.
            y = H - tall * 0.62 + k * 10
            mid.glow(x - 1, y + 1, 6, cyan, 0.3)
            for q in ((0, 0), (0, 1), (0, 2), (1, k % 3), (-1, (k + 1) % 3)):
                mid.dot(x - 1 + q[0], y + q[1], cyan)
    gem = ramp("#0c1c2c #123348 #1a4c60 #26697a #3b8f9c #74c4cc")
    for x, k, flip in ((36, 1.0, 1), (156, 1.15, -1), (262, 0.72, 1), (188, 0.5, -1)):  # Crystals, broken up through the rock.
        mid.glow(x, H - 12, 34 * k, cyan, 0.34)
        for dx, tall, wide, lean in ((-9, 17, 5, -7), (8, 21, 5.5, 6), (-4, 29, 6.5, -4), (3, 38, 8, 2), (12, 11, 4, 6), (-13, 9, 4, -5)):
            mid.crystal(x + dx * k * flip, H + 1, tall * k, max(3, wide * k), lean * k * flip, gem)
        for dx, w, h in ((-13, 13, 7), (12, 14, 8), (0, 17, 6), (-5, 9, 5)):
            mid.boulder(x + dx * k * flip, H, w * k, h * k, dark, int(x + dx))
        mid.lit(x, H - 4, 20 * k, cyan, 0.3, 0.4)
    mid.hills(3 + 4 * mid.wave(16, 3), dark[:4], 0.65)

    g = floor(ramp("#07050b #0e0a15 #171120 #22192f #322544"), 144)
    for x in range(0, 64, 16):  # Obsidian slabs, a rune in every second.
        m = x + 7.5
        g.tone(g.box(x, 0, x + 14, 8), 0.7 - 0.06 * g.y - 0.03 * g.dx(m) + 0.25 * (g.y == 0) + (g.noise(6, 3, 6) - 0.5) * 0.35, ramp("#120d1c #1f182e #302544 #493a66 #6c5a90"))
        g.paint(g.box(x + 15, 0, x + 15, 9), ramp("#050308")[0])
        if x % 32 == 0:
            g.glow(m, 4, 7, cyan, 0.36)
            for q in ((0, 0), (0, 1), (0, 2), (0, 3), (1, 0), (-1, 2), (1, 3)) if x else ((-1, 0), (1, 0), (0, 1), (0, 2), (0, 3), (-1, 3)):
                g.dot(m + q[0], 2 + q[1], pale if q == (0, 1) else cyan)
    g.paint(g.y == 9, ramp("#050308")[0])
    r = np.random.default_rng(5)
    for cx0, cy0 in ((6, 16), (36, 21), (18, 30)):  # Cracks, something glowing in them.
        x, y = cx0, cy0
        for i in range(14):
            bright = 1 - abs(i - 7) / 8
            g.dot(x, y + 1, cyan, 0.25 * bright)
            g.dot(x, y, between(ramp("#0a2030")[0], cyan, bright ** 1.5))
            x, y = x + 1, y + r.choice((-1, 0, 0, 1))
    stones(g, 6, ramp("#050308 #171022 #261b38 #3c2c54 #5a4478"), 3, 12)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#7c50b0", 0.28, 14), "ground": g.image()}


PAINTED = (kingswood, warrens, road, blightwood, mire, frostpass, keep, plague, bonewaste, stormspire, emberhold, library, cathedral, abyss)
LANDS = {f.__name__: lambda f=f: lost(f(), dark=0.45 if f is library else 1) for f in PAINTED}


def layers(land):
    return LANDS[land]()


def crossed():
    """[(id, its first enemy), ...] in the order the knight crosses them, from biomes.gd."""
    text = (Path(__file__).resolve().parents[2] / "scripts" / "systems" / "biomes.gd").read_text()
    return re.findall(r'"id": "(\w+)".*?"enemies": \["(\w+)"', text, re.S)


def scene(layers, enemy, hero_x=40):
    """A land roughly as the game shows it (with the hero and an enemy), 240 art px wide."""
    root = Path(__file__).resolve().parents[2]
    img = Image.new("RGBA", (240, SKY_H + GROUND_H), (0, 0, 0, 255))
    for name in ("sky", "far", "mid"):
        img.alpha_composite(layers[name].crop((0, 0, 240, SKY_H)), (0, 0))
    for x in range(0, 240, GROUND_TILE_W):
        img.alpha_composite(layers["ground"], (x, SKY_H))
    import player_preview as knight
    hero = knight.frame(knight.dressed("coat"), "idle", 0, 8)
    img.alpha_composite(hero, (hero_x - knight.MARGIN, SKY_H - 60 + 2 - knight.MARGIN))
    folder = root / "assets" / "sprites" / "enemies"
    feet = json.loads((folder / "enemies.json").read_text())[enemy]["feet"]
    img.alpha_composite(Image.open(folder / (enemy + ".png")).convert("RGBA").crop((0, 0, 64, 64)), (160, SKY_H - feet + 1))
    img.alpha_composite(layers["fog"].crop((0, 0, 240, 30)), (0, SKY_H - 22))
    return img


def preview(path):
    """Every land with a fight in it, two to a row, at twice the size."""
    shots = [scene(layers(land), enemy) for land, enemy in crossed()]
    w, h = shots[0].size
    sheet = Image.new("RGBA", (w * 2, h * ((len(shots) + 1) // 2)), (0, 0, 0, 255))
    for i, shot in enumerate(shots):
        sheet.alpha_composite(shot, ((i % 2) * w, (i // 2) * h))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(path)


def main():
    """The layers of every land, and the library's books: near ones in the first row, far ones in the middle of the second's frames."""
    root = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "world"
    with ProcessPoolExecutor(4) as pool:
        for land, made in zip(LANDS, pool.map(layers, LANDS)):
            (root / land).mkdir(parents=True, exist_ok=True)
            for name, picture in made.items():
                picture.save(root / land / f"{name}.png")
    sheet = Image.new("RGBA", (22 * BEATS, 44))
    for row, kind in enumerate(flying_books()):
        for i, book in enumerate(kind):
            sheet.paste(book, (22 * i + (22 - book.width) // 2, 22 * row + (22 - book.height) // 2))
    sheet.save(root / "library" / "books.png")
    print("wrote", len(LANDS), "lands to", root)


if __name__ == "__main__" and len(sys.argv) < 2:
    main()
elif __name__ == "__main__" and sys.argv[1] == "--preview":
    preview(sys.argv[2])
elif __name__ == "__main__":
    shots = [im.convert("RGB").resize((im.width * 4, im.height * 4), 0) for im in adrift()]
    shots = [im.quantize(255, dither=Image.Dither.NONE) for im in shots]
    shots[0].save(sys.argv[1], save_all=True, append_images=shots[1:], duration=80, loop=0)
