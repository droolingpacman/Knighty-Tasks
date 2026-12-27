"""The game's fourteen lands painted anew with the forge's kit (forge_scene.py). Samples: the lands in the game are still biomes.py's and world.py's.

Each keeps what made it itself: its colors, where its moon hangs, and the things the game's lines speak of. `LANDS` gives a land's five layers by its id.
"""

import math

import numpy as np

from forge import Piece, ball, box, cone, plate, ring, rod, shard, tube
from forge_scene import Layer, between, fog, piece, ramp
from world import GROUND_H, GROUND_TILE_W

H = 137


def floor(tones, seed, dark=0.5):
    """The earth under the road: rough, darker the deeper."""
    g = Layer(GROUND_TILE_W, GROUND_H, seed)
    v = 0.62 - dark * g.y / GROUND_H + (g.noise(7, 4, 1, 2) - 0.5) * 0.4
    g.tone(g.a >= 0, v, tones, 0.5)
    return g


def stones(g, count, tones, seed, top=7, size=(3, 7)):
    """Stones lying in it, lit on top, each with its own shade below."""
    r = np.random.default_rng(seed)
    for i in range(count):
        w = r.uniform(*size)
        x, y = (i * 23.6 + r.uniform(0, 9)) % g.w, r.uniform(top + 3, g.h - 1)
        g.paint(g.box(x - w / 2, y, x + w / 2 + 1, y + 1), tones[0], 0.7)
        g.boulder(x, y, w, w * 0.5, tones[1:], seed + i)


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
    far.tower(88, 10, 74, between(ramp("#3e4c3a #4c5b41 #5f6e49 #7b8453 #a39a5c"), warm, 0.08), windows=(9, 24), lamp=ramp("#ffd27a")[0], seed=4)
    far.haze(warm, 92, 128, 0.3)
    far.woods(15 + 10 * far.wave(60, 7), ramp("#33422f #3f5036 #4e603d #637346"), 6, 8, 4)
    far.haze(ramp("#7a7a48")[0], 112, 137, 0.35)

    mid = Layer(seed=13)
    bark = ramp("#0f120f #191b14 #26241a #3a3322 #5a4c2e")
    leaf = ramp("#10180f #1a2615 #28381b #3b4d22 #56652b #7f8238")
    for x, tall, wide, r, s in ((34, 88, 35, 5, 1), (150, 98, 41, 6, 2), (264, 86, 34, 5, 3)):
        mid.crown(x + 3, H - tall * 0.72, wide * 0.8, 17, leaf[:3], s + 20, 12)
        tips = mid.tree(x, H - 2, tall, r, bark, s, 0.85, 4, bare=0.42)
        mid.leaves([(a, b, 7, 5.4) for a, b in sorted(tips, key=lambda t: -t[1]) if math.hypot((a - x) / wide, (b - H + tall * 0.8) / 27) < 1.08], leaf, s + 60)
        mid.crown(x, H - tall * 0.8, wide, 21, leaf, s, 30)
    for x in (118, 228):  # The foresters' fence.
        for k in range(4):
            mid.limb([[(x + k * 11, H, 1.5), (x + k * 11 + (-1) ** k * 0.6, H - 15, 1.2)]], bark, 0.5, k)
        for y in (12, 6):
            mid.limb([[(x - 4, H - y + 1, 0.9), (x + 17, H - y - 0.6, 1.0), (x + 37, H - y + 0.8, 0.9)]], bark, 0.4, y)
    bush = [(x + dx, H - 3 - 3 * (dx % 3 == 0), 5, 4.4) for x in (90, 104, 206, 304, 66) for dx in (-7, 0, 6)]
    mid.leaves(bush, leaf[:5], 31)
    mid.hills(3 + 3 * mid.wave(20, 3), leaf[:4], 0.5)
    mid.grass(3, leaf[1:5], (4, 9), 1.6, 4)
    for x in (72, 187, 193, 297):  # Toadstools.
        mid.line((x, H - 2), (x, H - 5), ramp("#b8a888")[0])
        mid.paint(mid.box(x - 2, H - 7, x + 2, H - 6) | mid.box(x - 1, H - 8, x + 1, H - 8), ramp("#8a3a28")[0])
        mid.dot(x - 1, H - 7, ramp("#d8b890")[0])

    g = floor(ramp("#17100b #20170f #2c2015 #3a2b1b #4a3824"), 14)
    path = 4 + 2 * g.wave(12, 5)
    g.tone(g.y < path, 0.75 - 0.1 * g.y + (g.noise(4, 2, 6) - 0.5) * 0.5, ramp("#3a2b1b #523f28 #6a5334 #826a42"))
    g.tone(g.y < 1.4 + 2.2 * g.wave(6, 7), 0.8 - 0.25 * g.y + (g.noise(2, 2, 8) - 0.5) * 0.5, ramp("#2c3a1a #43552a #5f7230 #82893c"))
    stones(g, 9, ramp("#120c08 #2f2619 #4a3d2a #66573a #857349"), 3)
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
    for x0, x1, tall, s in ((60, 98, 50, 1), (118, 168, 40, 2), (232, 262, 46, 3)):
        far.cliff(x0, x1, tall, pale, s, columns=6)
    far.haze(air, 85, 130, 0.45)
    stone = ramp("#3f3536 #534540 #6d5a4b #8b7359 #ad9068")
    for x0, x1, tall, s in ((8, 60, 72, 4), (100, 128, 54, 5), (174, 232, 78, 6), (268, 306, 62, 7)):
        far.cliff(x0, x1, tall, stone, s)
    far.tower(203, 11, 104, between(stone, ramp("#2a2226")[0], 0.25), top="teeth", windows=(8, 24), lamp=ramp("#ffc766")[0], seed=3)
    far.line((206, H - 121), (206, H - 105), stone[0])
    for y in range(6):  # The robbers' flag.
        far.line((207, H - 121 + y), (217 - abs(y - 3) + y % 2, H - 121 + y + 1), ramp("#a03a30" if y < 3 else "#74262a")[0])
    rope = ramp("#2e2628")[0]
    for i in range(45):  # What's left of the bridge.
        y = H - 52 + 12 * math.sin(i / 44 * math.pi)
        if not 19 < i < 27:
            far.line((59 + i, y), (59 + i, y + 1), rope if i % 3 else stone[2])
            far.dot(59 + i, y - 7, rope)
            if i % 5 == 0:
                far.line((59 + i, y - 7), (59 + i, y), rope)
        elif i < 22:
            far.line((59 + i, y), (59 + i + 1, y + 9), rope)
    far.hills(13 + 9 * far.wave(50, 9), ramp("#41373a #524543 #65544b #7c6654"), 0.5)
    far.haze(ramp("#a07a5a")[0], 112, 137, 0.35)

    mid = Layer(seed=23)
    dark = ramp("#120e0f #1d1717 #2b2220 #40332a #5e4b39")
    for x, tall, s in ((112, 58, 1), (243, 70, 2), (300, 56, 3)):
        mid.tree(x, H - 2, tall, 3, dark, s, 0.9, 5)
    wagon = Piece((64, 48), fit=60, yaw=-24, pitch=9, ground=True, kind="props")
    wagon.add(box(34, 1.6, 13).turn(z=-7), "old_wood", lies="x")
    for z in (-6.6, 6.6):
        for y in (-2.4, -5.4):
            wagon.add(box(34, 2.6, 0.9).at(0, y, z).turn(z=-7), "old_wood", tone=0.08 * (y < -3), lies="x")
    for x in (-15, -5, 5, 15):  # Its hoops, half of the canvas gone.
        wagon.add((ring(7.4, 0.6).turn(y=90).at(x, -6, 0) - box(60, 40, 40).at(0, 14.5, 0)).turn(z=-7), "wood")
    wagon.add(((rod((-15, -6, 0), (4, -6, 0), 7.4) - rod((-18, -6, 0), (8, -6, 0), 6.8)) & box(18, 12, 30).at(-6, -11, 0)).turn(z=-7), "canvas")
    for x, z, a in ((-11, 8.4, 0), (13, 9.4, 18)):
        y = 3.4
        wagon.add((ring(5.4, 0.9).size(1, 1, 1.3) | ball(1.4)).turn(z=a).at(x, y - x * 0.12, z), "wood", tone=-0.1)
        for k in range(4):
            wagon.add(rod((-5, 0, 0), (5, 0, 0), 0.5).turn(z=45 * k + a).at(x, y - x * 0.12, z), "wood", tone=-0.05)
    wagon.add(rod((17, -1, 3), (29, 7, 5), 0.9), "wood")
    mid.put(wagon.draw(), 50, H - 1, dark, 0.4, high=0.9)
    mid.limb([[(142, H, 2.2), (143, H - 40, 1.9), (142, H - 66, 1.7)], [(140, H - 64, 1.5), (168, H - 65, 1.2)], [(143, H - 50, 1), (155, H - 64, 0.9)]], dark, 0.6, 5)
    iron = dark[3]  # The gibbet's cage.
    mid.line((164, H - 64), (164, H - 56), iron)
    for dx in (-5, -2, 2, 5):
        mid.line((164 + dx * 0.4, H - 56), (164 + dx, H - 51), iron)
        mid.line((164 + dx, H - 51), (164 + dx, H - 35), iron)
        mid.line((164 + dx, H - 35), (164 + dx * 0.4, H - 32), iron)
    for y in (51, 43, 35):
        mid.line((159, H - y), (169, H - y), dark[4])
    mid.put(piece("sign"), 208, H - 1, dark, 0.4, high=0.85)
    for x, w, h in ((116, 22, 13), (128, 13, 8), (256, 26, 16), (272, 15, 9), (312, 14, 9), (4, 18, 10)):
        mid.boulder(x, H, w, h, dark[1:], x)
    mid.hills(3 + 3 * mid.wave(22, 3), dark[:4], 0.5)
    mid.grass(3, ramp("#2b2618 #453d24 #655a34"), (4, 9), 2.2, 4)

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
    for x, tall, wide, s in ((58, 78, 44, 1), (128, 72, 40, 2), (205, 84, 46, 3), (284, 74, 42, 4)):
        far.peak(x, tall, wide, between(rock, air, 0.4), between(snow, air, 0.3), 0.75, seed=s * 10)
    far.haze(air, 70, 120, 0.45)
    for x, tall, wide, s in ((20, 100, 50, 5), (95, 84, 42, 6), (160, 108, 56, 7), (240, 92, 46, 8), (300, 74, 36, 9)):
        far.peak(x, tall, wide, rock, snow, 0.62, seed=s * 10)
    far.haze(ramp("#587690")[0], 84, 128, 0.75)
    far.hills(13 + 7 * far.wave(60, 4), ramp("#4c647c #5d768e #748ea4 #90a9bc"), 0.3)
    for i in range(46):
        x = i * 7 + far.rng.uniform(-3, 3)
        far.spruce(x, H - 6 - 5 * far.wave(60, 4)[int(x) % 320], far.rng.uniform(13, 24), 8, ramp("#38506a #48627c #5c7890"), None, i)

    mid = Layer(seed=43)
    dark, cold = ramp("#080d15 #0f1822 #182632 #263844"), ramp("#5f7890 #8aa2b6 #b4c8d6 #dfeaf0")
    dull = ramp("#33475c #465d74 #5f788e #7f98ac")
    for i, x in enumerate((6, 34, 108, 126, 190, 214, 268, 309)):
        mid.spruce(x + mid.rng.uniform(-3, 3), H - 2, mid.rng.uniform(36, 62), mid.rng.uniform(19, 26), dark, dull, i, 0.42)
    ice = Piece((34, 36), fit=32, ground=True, kind="props")
    for x, h, a, w in ((0, 22, 3, 4.4), (-6.5, 14, -16, 3.2), (6.4, 16, 15, 3.4), (11, 8, 32, 2.4), (-11, 7, -34, 2.2)):
        ice.add(shard(w, h).turn(z=a).at(x, -h * 0.72 + 2, 2 - abs(x) * 0.2), "ice", tone=-0.2)
    icy = ramp("#1c3a52 #2a5470 #3f7590 #5f9ab0 #8cc4d4 #c4e8f0")
    for x, flip in ((82, False), (238, True)):
        mid.glow(x, H - 14, 24, ramp("#78c4e0")[0], 0.3)
        mid.put(ice.draw(), x, H - 1, icy, 0.25, flip=flip)
    mid.hills(5 + 5 * mid.wave(34, 3), cold, 0.25, light=3)
    mid.boulder(150, H, 16, 8, dark, 5)
    mid.boulder(290, H, 20, 10, dark, 6)
    mid.tone(mid.box(143, H - 8, 156, H - 6) & (mid.a > 0), mid.noise(4, 2, 7) + 0.2, cold)

    g = floor(ramp("#12161d #1a2029 #252d38 #323c48 #434f5c"), 44)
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
    for x, up in ((62, 44), (188, 48), (164, 62), (252, 26)):  # Small windows.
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

    for x, tall, s in ((92, 44, 1), (160, 40, 2), (312, 46, 3)):
        mid.tree(x, H - 2, tall, 2.6, dark, s, 0.95, 5)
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
    palisade(8, 54)
    palisade(196, 238)
    pale = ramp("#120d0b #2a201a #55432f #8f7a58 #cbb88c")
    mid.put(totem, 68, H - 2, pale, 0.45)
    mid.put(totem, 182, H - 2, pale, 0.45, flip=True)
    mid.put(piece("tent"), 274, H - 1, dark, 0.45, 0.8)
    mid.glow(131, H - 12, 34, ramp("#ff9a3c")[0], 0.42)
    mid.put(piece("spit"), 131, H - 1, dark, 0.5, 0.75)
    mid.hills(3 + 3 * mid.wave(18, 3), dark[:4], 0.6)
    mid.lit(131, H - 6, 30, ramp("#e8842e")[0], 0.4, 0.5)
    mid.grass(3, ramp("#2a2114 #453a1f #6b5a2c"), (3, 8), 2.2, 4)

    g = floor(ramp("#150e0a #20160e #302113 #43301c #594226"), 34)
    g.tone(g.y < 5 + 3 * g.wave(9, 5), 0.8 - 0.1 * g.y + (g.noise(5, 2, 6) - 0.5) * 0.7, ramp("#332314 #4a341f #66492b #866239"))
    for x in (5, 19, 34, 49):  # Small feet.
        g.paint(g.box(x, 2, x + 1, 2) | g.box(x + 6, 3, x + 7, 3), ramp("#1c120b")[0])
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
    air = ramp("#7f9860")[0]
    for i in range(32):
        far.spruce(i * 10 + far.rng.uniform(-3, 3), H, far.rng.uniform(52, 82), 14, between(ramp("#3c5444 #4a6350 #5a735a"), air, 0.3), None, i)
    far.haze(air, 72, 122, 0.6)
    for i in range(22):
        far.spruce(i * 14.6 + far.rng.uniform(-4, 4), H, far.rng.uniform(34, 58), 15, ramp("#1b2b26 #263a30 #34503d #4a6549"), None, 50 + i)
    far.haze(ramp("#6a8656")[0], 104, 137, 0.55)
    for i in range(20):  # Fireflies.
        x, y = far.rng.uniform(0, 320), far.rng.uniform(62, H - 14)
        far.glow(x, y, 5, ramp("#d8e070")[0], 0.35, steps=3)
        far.dot(x, y, ramp("#eef59a")[0])

    mid = Layer(seed=53)
    bark = ramp("#090d0b #121814 #1d261e #2d3a2b #44553a #62744a")
    moss = ramp("#1a2517 #28371e #3b4b27 #566632")
    glow = ramp("#c070d8")[0]
    for x, r, s in ((34, 7, 1), (156, 9, 2), (259, 6.5, 3)):
        g = np.random.default_rng(s)
        boughs = []
        for y, side, long in ((26, 1, 40), (46, -1, 34), (70, 1, 20)):
            boughs.append([(x, y + 8, r * 0.5), (x + side * long * 0.4, y - 2, r * 0.36), (x + side * long * 0.75, y - 5, r * 0.24), (x + side * long, y - 14, 0.7)])
            boughs.append([(x + side * long * 0.6, y - 4, r * 0.22), (x + side * long * 0.85, y + 3, 0.6)])
        trunk = [(x + 2.5 * math.sin(k * 1.3 + s), k * 24 - 4, r * (1 + 0.05 * k)) for k in range(5)] + [(x, 118, r * 1.2), (x, H + 1, r * 1.6)]
        roots = [[(x + side * r * 0.7, 119, r * 0.5), (x + side * r * 1.7, 130, r * 0.34), (x + side * r * 2.7, H + 1, 1.2)] for side in (-1, 1)]
        mid.limb([trunk] + boughs + roots, bark, 0.95, s)
        mid.tone((mid.a > 0) & (np.abs(mid.dx(x)) < r * 1.1) & (mid.noise(4, 22, s + 5, 2) - 0.022 * mid.dx(x) + 0.0008 * mid.y > 0.7), mid.noise(3, 3, 9) * 0.7 + 0.15, moss)
        for run in boughs[::2]:  # Moss hanging off the boughs.
            for k in range(9):
                t = g.uniform(0.1, 1)
                i = min(int(t * 3), 2)
                f = t * 3 - i
                bx, by = run[i][0] + (run[i + 1][0] - run[i][0]) * f, run[i][1] + (run[i + 1][1] - run[i][1]) * f
                mid.line((bx, by), (bx, by + g.uniform(5, 15)), moss[int(g.integers(3))])
        for y, side in mid.rng.permutation([(76, 1), (84, -1), (92, -1), (97, 1), (106, 1), (109, -1), (113, 1)])[:int(mid.rng.integers(2, 5))]:  # Shelves of glowing fungus.
            fx = x + side * r * 1.05
            big = 3 + (y * 7 + x) % 3
            mid.glow(fx, y, 10, glow, 0.22)
            out = mid.dx(fx) * side
            dome = (out > -2) & (out < big) & (mid.y <= y) & (mid.y > y - (big * 0.8) * np.sqrt(np.clip(1 - (out / big) ** 2, 0, 1)) - 0.3)
            mid.tone(dome, 0.45 + 0.22 * (y - mid.y) - 0.05 * mid.dx(fx), ramp("#33203e #54346a #7a4c90 #a474b4"), 0.2)
            mid.paint((out > -2) & (out < big - 1) & (mid.y == y + 1), ramp("#b48cc4")[0], 0.7)
    for x, tall, s in ((92, 48, 1), (208, 56, 2), (302, 50, 3)):
        mid.tree(x, H - 2, tall, 2.6, bark[:5], s, 1.0, 5)
    eerie = ramp("#120c18 #261a30 #3f2a4c #62406c #8c5c94 #bc88bc")
    for x, size, wide in ((66, (26, 30), 1.0), (80, (16, 18), 1.1), (184, (30, 24), 1.3), (285, (24, 32), 0.95), (112, (14, 14), 1.1)):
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
    far.tower(222, 11, 47, hut, foot=H - 23, top="cone", windows=(18,), lamp=light, seed=2, stones=(6, 4), flare=0.6)  # The mill, its sails in rags.
    for k, a in enumerate((0.5, 2.07, 3.64, 5.21)):
        ax, ay = math.cos(a), math.sin(a)
        cx, cy = 222, H - 72
        far.line((cx, cy), (cx + ax * 27, cy + ay * 27), hut[0])
        for q in range(7, 27, 2):
            if (q * 7 + k * 5) % 11 > 2:
                far.line((cx + ax * q, cy + ay * q), (cx + ax * q - ay * 6, cy + ay * q + ax * 6), hut[1 if q % 4 else 2])
        far.line((cx + ax * 7 - ay * 6, cy + ay * 7 + ax * 6), (cx + ax * 26 - ay * 6, cy + ay * 26 + ax * 6), hut[0])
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
    for x, h, lit in ((26, 54, True), (146, 30, False), (178, 60, True), (300, 26, False)):
        mid.limb([[(x, H, 2), (x + 0.6, H - h * 0.5, 1.8), (x - 0.4, H - h, 1.7)]], dark, 0.7, x)
        mid.line((x - 2, H - h * 0.55), (x + 2, H - h * 0.55 + 1), ramp("#6a5a40")[0])
        if lit:
            lx, ly = x + 9, H - h + 10
            mid.limb([[(x, H - h + 3, 1.1), (lx + 1, H - h + 1, 0.8)]], dark, 0.3, 2)
            mid.line((lx, H - h + 2), (lx, ly - 4), dark[3])
            mid.glow(lx, ly, 26, light, 0.5)
            mid.paint(mid.box(lx - 2, ly - 3, lx + 2, ly + 4), dark[0])
            mid.paint(mid.box(lx - 1, ly - 2, lx + 1, ly + 2), light)
            mid.paint(mid.box(lx, ly - 1, lx, ly + 1), ramp("#fff0c0")[0])
            mid.line((lx - 1, ly - 5), (lx + 1, ly - 5), dark[2])
            mid.lit(lx - 6, ly, 12, light, 0.35)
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
    for x, w, tall, top in ((140, 9, 66, "broken"), (206, 9, 52, "broken"), (292, 9, 80, "broken"), (240, 8, 44, "cone")):
        far.tower(x, w, tall, faint, top=top, windows=(12, 26), lamp=lamp if x != 206 else None, seed=x)
    far.haze(air, 70, 126, 0.4)
    for x, w, tall, top, win in ((26, 13, 74, "cone", (14, 32)), (48, 16, 58, "teeth", (12,)), (66, 11, 94, "cone", (14, 34, 52)), (90, 14, 52, "broken", ()), (192, 14, 72, "cone", (16, 36)), (268, 12, 56, "cone", (14, 30))):
        far.tower(x, w, tall, stone, top=top, roof=ramp("#22151f #34202c #4b2f3a #6a4548"), windows=win, lamp=lamp, seed=x)
    wall = (far.y > H - 40) & (np.abs(far.dx(58)) < 40)
    teeth = (far.y > H - 44) & (far.y <= H - 40) & (np.abs(far.dx(58)) < 40) & (far.x % 7 < 4)
    far.tone(wall | teeth, 0.62 + far.bricks(7, 4, 3) - 0.012 * (far.y - H + 44) + 0.15 * (far.y < H - 38) - 0.002 * far.dx(58), stone)
    gate = far.pointed(58, 6, H - 18, H)
    far.paint(far.pointed(58, 8, H - 18, H), stone[1])
    far.paint(gate, ramp("#1a1018")[0])
    far.paint(gate & ((far.x % 3 < 1) | (far.y % 5 < 1)), stone[1])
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
        side = np.where(mid.dx(x) < 0, mid.dx(x) + half + 2.5, mid.dx(x) - half - 2.5)
        side = np.clip(side, -4, 4) - 1.4 * (mid.y < H - spring) * np.sign(mid.dx(x))
        v = 0.5 - 0.07 * side + mid.bricks(5, 5, seed, mid.dx(x) + 100) + 0.12 * (cap | base)
        mid.tone((whole | cap | base) & ~broken, v, dark, 0.3)

    ruin(40, 14, 38, 1, (2, 13))
    ruin(217, 13, 32, 2, (-13, -1))
    for x, w, tall in ((114, 11, 36), (127, 8, 19), (280, 10, 48)):
        mid.tower(x, w, tall, dark, top="broken", seed=x)
    for x, tall, s in ((80, 64, 1), (160, 58, 2), (252, 74, 3), (311, 60, 4)):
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
    stones(g, 7, ramp("#0b0808 #261e1d #3c312d #544640 #705f54"), 3, 13)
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

def house(g, x, w, floors, wall, timber, roof, lamp, seed, tall=17, pitch=1.15, jut=2, door=False):
    """A crooked townhouse seen from its gable: timber and plaster, each floor jutting out over the last, slates on a steep roof."""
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
        if not (door and k == 0):
            g.line((x - side * half, y1 - 2), (x - side * half * 0.4, y0 + 2), timber[1])
        for q in (-0.52, 0.14, 0.62) if w > 20 else (-0.4, 0.4):
            if door and k == 0 and abs(q) < 0.4:
                continue
            wx, wy = x + q * half * 1.05, y0 + 5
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
    if door:
        g.paint(g.box(x - 6, H - 17, x + 6, H), timber[0])
        g.tone(g.box(x - 5, H - 16, x + 5, H), 0.5 + 0.2 * (g.dx(x) % 3 < 2) - 0.02 * g.dx(x), wall)
        for y in (17, 2):  # Boarded shut, and marked.
            g.line((x - 8, H - y), (x + 8, H - y - 1), wall[-1])
            g.line((x - 8, H - y + 1), (x + 8, H - y), timber[0])
        for a, b in (((-4, -14), (3, -4)), ((3, -14), (-4, -4))):
            for t in (0, 1):
                g.line((x + a[0] + t, H + a[1]), (x + b[0] + t, H + b[1]), ramp("#a82a24")[0])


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
    far.tower(130, 15, 88, thin(wall, 0.3), roof=thin(roof, 0.25), windows=(), seed=4)
    far.paint(far.pointed(130, 3, H - 74, H - 68), thin(roof, 0.1)[0])
    for i, x in enumerate(range(8, 320, 29)):
        house(far, x + far.rng.uniform(-3, 3), far.rng.uniform(16, 20), int(far.rng.integers(2, 4)), thin(wall, 0.36), thin(timber, 0.3), thin(roof, 0.3), thin(lamp[None], 0.2)[0], i, 15, 1.3)
    far.haze(air, 84, 132, 0.55)
    for i, x in enumerate(range(26, 340, 41)):
        house(far, x + far.rng.uniform(-4, 4), far.rng.uniform(18, 23), 2, wall, timber, roof, lamp, 30 + i, 14, 1.2)
    far.haze(ramp("#767c42")[0], 100, 137, 0.6)

    mid = Layer(seed=83)
    dwall, dtim, droof = ramp("#171a17 #23261f #32352a #454735"), ramp("#0c0e0d #161815 #25271f #3b3c2e"), ramp("#0e100f #191c19 #282b23 #40422f")
    for x, w, n, s in ((20, 32, 3, 1), (130, 36, 3, 5), (242, 32, 3, 9)):
        house(mid, x, w, n, dwall, dtim, droof, lamp, s, 19, 1.05, 2, True)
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
    for x in (176, 294):  # Braziers of burning herbs.
        mid.glow(x, H - 26, 34, ramp("#b4d23c")[0], 0.42)
        mid.flame(x, H - 21, 12, 17, green, x)
        mid.tone((np.abs(mid.dx(x)) < 8 - (mid.y - H + 21) * 0.7) & (mid.y >= H - 21) & (mid.y < H - 14), 0.6 - 0.06 * mid.dx(x) + 0.25 * (mid.y < H - 20), dark)
        mid.limb([[(x + a, H - 15, 0.9), (x + a * 2.1, H, 0.9)] for a in (-3.4, 0.2, 3.4)], dark, 0.2, 1)
        mid.lit(x, H - 18, 26, ramp("#a8c03c")[0], 0.3)
    mid.limb([[(208, H, 1.7), (208, H - 44, 1.2)], [(204, H - 1, 1.6), (212, H - 1, 1.6)]], dark, 0.3, 3)  # A street lamp, out.
    mid.tone(mid.inside([(203, H - 55), (213, H - 55), (211, H - 44), (205, H - 44)]), 0.5 - 0.08 * mid.dx(208) - 0.35 * (np.abs(mid.dx(208)) < 3) * (mid.y > H - 54), dark)
    mid.tone(mid.inside([(201, H - 55), (208, H - 61), (215, H - 55)]), 0.6 - 0.07 * mid.dx(208), dark)
    for x, y in ((207, H - 62), (178, H - 1)):  # Crows.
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
    spine = [(38, H + 2, 3.2), (42, H - 26, 3.4), (52, H - 47, 3.4), (70, H - 58, 3.2), (92, H - 58, 3.0), (112, H - 48, 2.6), (126, H - 32, 2.2), (134, H - 14, 1.7), (142, H + 1, 1.2)]
    ribs, back = [], []
    for i in range(8):  # A dead giant: the ribs bow out from an arched spine and into the sand.
        t = 0.2 + i * 0.075
        k = min(int(t * 8), 7)
        f = t * 8 - k
        x, y = spine[k][0] + (spine[k + 1][0] - spine[k][0]) * f, spine[k][1] + (spine[k + 1][1] - spine[k][1]) * f
        long = (H + 2 - y) * (0.99 if i not in (2, 6) else 0.6)
        ribs.append([(x, y, 2.4), (x + 7, y + long * 0.2, 2.3), (x + 9, y + long * 0.5, 2.0), (x + 5, y + long * 0.8, 1.5), (x - 1, y + long, 0.8)])
        back.append([(x - 1, y, 1.6), (x - 8, y + long * 0.22, 1.4), (x - 10, y + long * 0.5, 1.1), (x - 8, y + long * 0.82, 0.8)])
    mid.limb(back, dark[1:], 0.1, 5)
    mid.limb(ribs, pale, 0.08, 6)
    knobs = []
    for (x0, y0, r0), (x1, y1, r1) in zip(spine, spine[1:]):
        for f in (0.15, 0.5, 0.85):
            x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
            nx, ny = (y1 - y0), -(x1 - x0)
            n = math.hypot(nx, ny)
            knobs.append([(x, y, r0 * 0.9), (x + nx / n * r0 * 1.45, y + ny / n * r0 * 1.45, 1.1)])
    mid.limb(knobs + [spine], pale, 0.6, 7)
    skull = Piece((58, 48), fit=56, yaw=14, pitch=4, ground=True, kind="props")  # And its skull, its jaw in the sand.
    skull.add(ball(10, 8.4, 8).at(6, 0, 0).melt(ball(10, 5, 5.6).at(-9, 5, 0), 4) - ball(3, 2.7, 6).at(1.5, -0.6, 7) - ball(1.2, 1, 5).at(-16, 3.4, 4), "bone")
    skull.paint(ball(3.3, 3, 9).at(1.5, -0.6, 5), "black")
    skull.add(tube([(8, -6, 4), (16, -12, 5), (24, -13, 4), (28, -20, 2)], 2.6, 0.5), "horn", tone=0.24)
    skull.add(tube([(6, -7, -4), (12, -15, -4), (20, -19, -4), (22, -27, -4)], 2.2, 0.5), "horn", tone=0.1)
    skull.add(rod((-16, 11.4, 2), (8, 9, 3), 2, 2.8), "bone", tone=-0.08)
    for i in range(6):
        skull.add(cone(1.1, 3.4).turn(z=180).at(-17 + i * 3, 9.6 - i * 0.2, 4.4), "tooth")
    mid.glow(207, H - 8, 26, ramp("#f0a050")[0], 0.2)
    mid.put(skull.draw(), 208, H + 1, ramp("#2a1a14 #4a3224 #705036 #967350 #b08e68"), 0.2)
    for x, h, lean in ((158, 42, 5), (166, 30, -5), (172, 36, 9)):  # Spears left standing.
        mid.limb([[(x, H, 0.8), (x + lean, H - h, 0.7)]], dark, 0.3, x)
        mid.paint(mid.inside([(x + lean - 2, H - h), (x + lean + 0.5, H - h - 7), (x + lean + 3, H - h)]), dark[3])
    mid.limb([[(284, H, 1.3), (286, H - 56, 1.1)], [(280, H - 53, 0.9), (303, H - 54, 0.8)]], dark, 0.4, 9)
    cloth = ramp("#2a0c0c #4c1614 #74221c #9c3626")
    rag = (mid.y > H - 53) & (mid.y < H - 22 - 9 * np.abs(np.sin(mid.dx(287) * 0.55)) - 0.35 * mid.dx(287)) & (mid.dx(287) >= 0) & (mid.dx(287) < 14)
    mid.tone(rag & (mid.noise(4, 5, 4) < 0.76), 0.6 + 0.3 * np.sin(mid.dx(287) * 0.8 + mid.y * 0.09) - 0.008 * (mid.y - H + 53), cloth)
    mid.hills(4 + 5 * mid.wave(40, 3), ramp("#3a2218 #573524 #764a30 #94623c"), 0.35, light=4)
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

def stormspire():
    sky = Layer(seed=101)
    sky.sky(ramp("#0a0d16 #131927 #212b3e #36455e #566983 #7f92a8 #a4b2c0", 15), 1.3, 122)
    flash, air = ramp("#f4faff")[0], ramp("#8ab4f0")[0]
    n = sky.noise(70, 22, 3, 4)
    low = 40 + 16 * (sky.wave(60, 4) - 0.5) * 2 + 7 * (sky.wave(17, 5) - 0.5) * 2
    puff = sky.noise(26, 13, 6, 3)
    v = 0.3 + (puff - puff[np.clip(np.arange(sky.h) - 3, 0, None)]) * 4 + 0.35 * np.clip((sky.y - low + 14) / 14, 0, 1)
    sky.tone((sky.y < low), v * (sky.y > 1), ramp("#0f1420 #182031 #243048 #374662 #52658a"), 0.5)  # The thunderhead, its belly lit.
    sky.clouds(50, 104, ramp("#2b3850 #42536e #63778f #8a9cb0"), 0.58, 90, 8, 12, False, 0.9)
    sky.glow(112, 34, 44, air, 0.36)
    sky.glow(236, 32, 34, air, 0.3)
    sky.bolt([(116, 34), (108, 48), (112, 60), (102, 76), (104, 90), (99, 102), (103, 118)], flash, air, 1)
    sky.bolt([(236, 32), (242, 44), (236, 56), (241, 68)], flash, air, 2)

    far = Layer(seed=102)
    mist = ramp("#8496ae")[0]
    rock = ramp("#26334a #35455f #4a5c78 #667a94 #8d9fb4")
    for x, tall, wide, s in ((50, 64, 17, 1), (100, 56, 15, 2), (158, 74, 18, 3), (222, 60, 16, 4), (272, 70, 17, 5), (4, 58, 15, 6)):
        far.peak(x, tall, wide, between(rock, mist, 0.42), seed=s * 9, steep=1.25)
    far.haze(mist, 74, 122, 0.5)
    for x, tall, wide, s in ((26, 98, 24, 7), (74, 74, 19, 8), (128, 86, 22, 9), (188, 112, 28, 10), (247, 80, 21, 11), (298, 94, 24, 12)):
        far.peak(x, tall, wide, rock, between(ramp("#6a7e98 #8fa1b6 #b6c4d2 #dbe4ec"), mist, 0.1), 0.2, seed=s * 9, steep=1.2)
    far.haze(mist, 92, 130, 0.6)
    for k, (tall, tones) in enumerate((("26", "#5d7089 #74879e #92a4b6 #b4c2ce"), ("16", "#4b5d76 #62768e #8092a8 #a4b4c4"))):  # The sea of cloud they stand in.
        g = np.random.default_rng(k + 5)
        far.leaves(sorted([(g.uniform(0, 320), H - float(tall) + g.uniform(-3, 3) + q * 9, g.uniform(12, 24), g.uniform(6, 10)) for q in range(3) for _ in range(20)], key=lambda c: c[1]), ramp(tones), 60 + k, 9, 0.3, 0.1)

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
            mid.dot(x, y, iron[3 if i % 3 else 1])
            if i % 3 == 0:
                mid.dot(x, y + 1, iron[2])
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
    stones(g, 9, ramp("#0a0d13 #252d3a #3a4454 #566274 #7c8a9c"), 3, 13, (4, 9))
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
    vx, top = 170, H - 84
    r = np.random.default_rng(5)
    far.peak(vx, 112, 104, rock, seed=77, steep=0.8, foot=H)
    far.a[(far.y < top) & (np.abs(far.dx(vx)) < 60)] = 0  # Its head is blown off.
    for i in range(26):  # The plume, lit from below.
        t = i / 25
        x, y, big = vx + t * 34 + r.uniform(-5, 5) * (0.4 + t), top - 2 - i * 2, 5 + 11 * t
        far.leaves([(x, y, big, big * 0.8)], between(ramp("#2c1414 #4a1f1b #76331f #b85a28"), ramp("#1a0c0e #261214 #371a1a #4a2420"), min(1, t * 1.5)), 40 + i, 4, 0.45, 0)
    far.glow(vx, top, 42, lava, 0.55)
    lip = 1.6 * (far.noise(5, 1e6, 6) - 0.5)
    bowl = (far.dx(vx) / 25) ** 2 + ((far.y - top - 1) / 4.4) ** 2 < 1  # Its bowl: the far wall lit, the lava low in it.
    far.tone(bowl, 0.95 - 0.5 * np.abs(far.dx(vx)) / 25 + 0.1 * (far.y - top), ramp("#3a1712 #6a2616 #a23c1c #d0601f"))
    far.tone((far.dx(vx) / 21) ** 2 + ((far.y - top - 2.2) / 2.4) ** 2 < 1, 1.05 - 0.7 * np.abs(far.dx(vx)) / 21 + (far.noise(5, 1.5, 7) - 0.5) * 0.4, ramp("#d8561c #f08a30 #ffba50 #ffe49c"))
    far.tone(((far.dx(vx) / 26) ** 2 + ((far.y - top - 1) / 5.6) ** 2 < 1.12) & (far.y > top + 3 + lip) & ~((far.dx(vx) / 21) ** 2 + ((far.y - top - 2.2) / 2.4) ** 2 < 1), 0.7 - 0.012 * far.dx(vx), rock)
    for start, drift, s in ((-9, -0.5, 1), (2, 0.28, 2), (11, 0.62, 3)):  # Rivers of it.
        x = vx + start
        for y in range(int(top) + 4, H - 6):
            t = (y - top) / 84
            x += drift + r.uniform(-0.9, 0.9)
            w = 1 + (t > 0.4) + (r.random() < 0.2)
            for k in range(w):
                far.dot(x + k, y, hot if t < 0.35 and k == 0 else lava if t < 0.75 else ramp("#c04c1c")[0])
            far.dot(x - 1, y, lava, 0.35)
            far.dot(x + w, y, lava, 0.35)
    for x, w, tall, t, win in ((24, 13, 66, "teeth", (12, 28, 44)), (44, 10, 50, "broken", (16, 30)), (272, 14, 78, "teeth", (12, 30, 50)), (292, 10, 56, "cone", (18, 32))):
        far.tower(x, w, tall, rock, top=t, windows=win, lamp=ramp("#ffb050")[0], seed=x)
    far.hills(17 + 10 * far.wave(44, 5), ramp("#241011 #341818 #4c2420 #6e3626"), 0.6)
    far.haze(ramp("#a03e1c")[0], 108, 137, 0.4)

    mid = Layer(seed=113)
    dark = ramp("#0b0607 #160c0c #241413 #3b201b #623424")
    glow = ramp("#ff8a30")[0]
    for x, w, tall, win in ((48, 18, 66, (18, 36)), (216, 16, 74, (16, 40))):
        mid.tower(x, w, tall, dark, top="broken", windows=win, lamp=ramp("#ffa040")[0], seed=x)
    for x, long, s in ((98, 62, 1), (140, 40, 2), (276, 60, 3)):  # Chains from above, a hook on one.
        for y in range(0, long):
            mid.dot(x, y, dark[3 if y % 4 < 2 else 1])
            if y % 4 < 3:
                mid.dot(x + 1, y, dark[2])
                if y % 8 < 3:
                    mid.dot(x - 1, y, dark[2])
        if s != 2:
            mid.limb([[(x, long, 0.9), (x + 1, long + 6, 1.1), (x - 3, long + 9, 1.0), (x - 5, long + 5, 0.6)]], dark, 0.2, s)
    for x, tall, s in ((124, 44, 1), (262, 52, 2)):
        mid.tree(x, H - 2, tall, 2.6, dark[:4], s, 0.95, 5)
    anvil = piece("anvil")
    mid.glow(306, H - 8, 30, glow, 0.3)
    mid.put(anvil, 306, H - 1, ramp("#0d0708 #1c0f0f #331a17 #5a2c20 #96502c"), 0.3)
    for x0, x1, s in ((66, 92, 1), (184, 202, 2), (150, 166, 3)):  # Basalt, in columns.
        mid.cliff(x0, x1, 18 + 5 * (s % 2), dark, s * 3, columns=4, strata=40, lean=0, broken=13)
    mid.hills(4 + 4 * mid.wave(18, 3), dark[:4], 0.6)
    for x in (30, 108, 238, 280):  # Lava between the rocks.
        mid.glow(x, H - 1, 18, glow, 0.4, 0.6)
        mid.tone((np.abs(mid.dx(x)) < 9 + 4 * mid.noise(5, 1, 4)) & (mid.y > H - 3), 0.9 - 0.06 * np.abs(mid.dx(x)), ramp("#a03414 #e06a20 #ffb048 #ffe898"))
    for i in range(26):  # Sparks.
        mid.dot(mid.rng.uniform(0, 320), mid.rng.uniform(24, H - 10), ramp("#ffb050")[0], mid.rng.uniform(0.5, 1))

    g = floor(ramp("#0b0808 #130e0e #1d1514 #2a1f1c #3a2b26"), 114)
    cuts, seams = [0, 11, 20, 33, 42, 53, 64], ramp("#7a2410 #c84c18 #f48a30 #ffd070")
    for a, b in zip(cuts, cuts[1:]):
        m, half = (a + b) / 2, (b - a) / 2
        on = (g.x >= a) & (g.x < b - 1) & (g.y < 8)
        g.tone(on, 0.7 - 0.09 * g.y - 0.2 * g.dx(m) / half + 0.2 * (g.y == 0) + (g.noise(3, 2, 6) - 0.5) * 0.4, ramp("#191212 #2a1f1d #40302b #5a453c"))
        g.tone((g.x == b - 1) & (g.y < 8), 0.3 + 0.08 * g.y, seams)
    g.tone(g.y == 8, 0.4 + (g.noise(8, 1, 7) - 0.3), seams)
    g.tone(g.y == 9, 0.05 + (g.noise(8, 1, 7) - 0.3) * 0.8, seams[:3])
    r = np.random.default_rng(3)
    for cx, cy in ((3, 15), (28, 19), (47, 14), (14, 29), (40, 30)):
        x, y = cx, cy
        for i in range(15):
            bright = 1 - abs(i - 7) / 8
            g.dot(x, y - 1, seams[0], 0.5 * bright)
            g.dot(x, y + 1, seams[0], 0.5 * bright)
            g.dot(x, y, seams[min(3, int(bright * 4))])
            x, y = x + 1, y + r.choice((-1, 0, 0, 1))
    stones(g, 6, ramp("#080606 #1e1615 #30241f #483731 #684f42"), 3, 11)
    return {"sky": sky.even().image(), "far": far.image(), "mid": mid.image(), "fog": fog("#c05a28", 0.24, 11), "ground": g.image()}


# ---------------------------------------------------------------- The Sunken Library

def books(g, x0, x1, foot, tall, tones, seed, dim=0.0, air=None, gaps=0.16):
    """A row of them on a shelf: their backs round, some leaning, some gone."""
    r = np.random.default_rng((g.seed, seed))
    x = x0
    while x < x1 - 1:
        w, h = int(r.integers(2, 5)), int(tall * r.uniform(0.62, 0.98))
        w = min(w, int(x1 - x))
        if r.random() > gaps:
            tone = tones[int(r.integers(len(tones)))]
            tone = tone if air is None else between(tone, air, dim)
            for k in range(w):
                shade = (1.0, 1.3, 0.8, 0.62)[min(k + (w < 3), 3)]
                for y in range(h):
                    g.dot(x + k, foot - y, np.clip(tone * shade * (1.35 if y in (h - 3, 2) and w > 2 else 1), 0, 235))
        x += w + (r.random() < 0.2)


def library():
    sky = Layer(seed=121)
    sky.sky(ramp("#060e12 #0a171d #10252c #183840 #245058 #347074", 14), 1.1)
    stone = ramp("#0a171c #122830 #1c3c44 #2a565c #40787a")
    vault = np.abs((sky.x % 64) - 32) / 32
    rib = 40 - 34 * np.sqrt(np.clip(1 - vault ** 2, 0, 1))
    sky.tone((sky.y > rib - 3) & (sky.y < rib + 1), 0.62 - 0.2 * (sky.y - rib), stone)
    sky.tone((sky.y <= rib - 3) & (sky.y > 0), 0.3 + sky.bricks(11, 6, 3) + 0.004 * sky.y, stone[:3])
    cx, cy = 96, 21  # The hole in the dome, the moon behind it.
    ang = np.arctan2(sky.y - cy, sky.dx(cx))
    d = np.hypot(sky.dx(cx) / 1.6, sky.y - cy) + 1.2 * np.sin(ang * 5 + 1) + 1.1 * np.sin(ang * 11)
    sky.glow(cx, cy, 60, ramp("#6cc8b8")[0], 0.4)
    sky.tone((d < 16.5) & (sky.y > 1), 0.8 - 0.3 * (sky.y - cy) / 16, ramp("#2c5a5e #4a8684 #74b0a4"))
    sky.tone((d < 13.5) & (sky.y > 2), 0.55 - 0.02 * (sky.y - cy) + (sky.noise(16, 5, 4, 2) - 0.5) * 0.7, ramp("#143640 #1e4a56 #2f6670 #468488"))
    sky.moon(98, 17, 7, ramp("#a8dcd0 #ccf0e4 #ecfff6 #ffffff"), ramp("#c8fff0")[0], 0.4)

    far = Layer(seed=122)
    deep = ramp("#2c7074")[0]
    inks = [ramp(t)[0] for t in ("#6a3434", "#3a5c80", "#8a7440", "#54406c", "#3c6a50", "#7a5236")]
    wall = ramp("#0d2026 #173239 #234a50 #35686a #4f8a88 #78b0a6")
    far.tone(far.y >= 40, 0.22 + 0 * far.x, wall)
    for x in range(0, 320, 40):
        for y in range(52, H - 8, 11):
            if 84 < y < 96:
                continue
            far.tone(far.box(x + 8, y - 9, x + 37, y), 0.12 + 0.02 * (far.y - y + 9), wall)
            books(far, x + 9, x + 37, y, 8, inks, x + y, 0.42, deep)
            far.tone(far.box(x + 7, y + 1, x + 38, y + 2), 0.62 - 0.25 * (far.y > y + 1) - 0.004 * far.dx(x + 20), wall)
        pillar = far.box(x - 1, 40, x + 6, H)
        far.tone(pillar, 0.66 - 0.085 * far.dx(x + 2.5) - 0.12 * (far.dx(x + 2.5) % 3 < 1), wall)
        for y0, y1, w in ((38, 41, 6), (42, 43, 4.5), (H - 18, H - 15, 5.5)):
            far.tone(far.box(x + 2.5 - w, y0, x + 2.5 + w, y1), 0.8 - 0.06 * far.dx(x + 2.5) - 0.18 * (far.y - y0), wall)
    far.tone(far.box(0, 91, 319, 94) | (far.y == 92), 0.85 - 0.18 * (far.y - 91), wall)  # The gallery's floor, and its rail.
    far.tone((far.y > 83) & (far.y < 91) & (far.x % 5 < 1), 0.6 + 0 * far.x, wall)
    far.tone((far.y == 83) | (far.y == 82), 0.85 - 0.25 * (far.y - 82), wall)
    far.haze(deep, 60, 128, 0.42)
    for a, w0, w1, s in ((-16, 10, 26, 0.3), (6, 12, 34, 0.34), (34, 7, 20, 0.22)):  # The moon falling through the water.
        far.beam((cx - 4 + a * 0.3, 0), (cx + a * 2.2, H), w0, w1, ramp("#9cecd8")[0], s)
    water = far.y > H - 15
    far.tone(water, 0.45 - 0.02 * (far.y - H + 15) + (far.noise(20, 1.3, 7) - 0.5) * 0.6 + 0.3 * np.exp(-(far.dx(cx + 8) / 26) ** 2), ramp("#16343a #22505a #347074 #559a94 #90d4c4"))

    mid = Layer(seed=123)
    dark = ramp("#050c0f #0b171b #142429 #213a3f #38585a")
    lamp = ramp("#7cf0dc")[0]
    dimmed = [between(c, dark[1], 0.35) for c in inks]

    def case(x, w, h, lean):
        """A great bookcase, or one toppling: drawn upright on a layer of its own, then slid over."""
        own = Layer(seed=int(x))
        own.tone(own.box(160 - w / 2, H - h, 160 + w / 2, H), 0.5 - 0.02 * own.dx(160) + (own.noise(2, 9, 3) - 0.5) * 0.4, dark)
        own.paint(own.box(163 - w / 2, H - h + 4, 157 + w / 2, H - 3), dark[0])
        for y in range(H - h + 16, H - 2, 13):
            books(own, 163 - w / 2, 158 + w / 2, y - 1, 10, dimmed, y, gaps=0.25)
            own.tone(own.box(162 - w / 2, y, 158 + w / 2, y + 1), 0.8 - 0.35 * (own.y > y), dark)
        own.tone(own.box(158 - w / 2, H - h - 2, 162 + w / 2, H - h + 1), 0.85 - 0.2 * (own.y - H + h + 2), dark)
        for y in range(H):
            shift = round((H - y) / h * lean) + round(x) - 160
            on = np.roll(own.a[y] > 0, shift)
            mid.c[y][on], mid.a[y][on] = np.roll(own.c[y], shift, 0)[on], 1

    case(38, 36, 86, 0)
    case(208, 38, 66, 17)
    mid.boulder(238, H, 26, 10, dark, 4)
    page, back = ramp("#5e6458 #8c8c74 #b4ae8e #cfc8a6"), ramp("#5e2c2c")[0]
    for x, y, a in ((82, 72, 2), (112, 50, -2), (152, 82, 0), (174, 44, 2), (276, 66, 0), (302, 86, -2)):  # Books adrift, open.
        for side, tone in ((-1, 3), (1, 2)):
            for k in range(1, 8):
                up = (1, 2, 3, 3, 3, 2, 2)[k - 1] - round(side * a * k / 7)
                for q in range(5):
                    mid.dot(x + side * k, y - up + q, page[tone - (k < 2) - (q == 2 and 2 < k < 7)])
                mid.dot(x + side * k, y - up + 5, back)
        mid.line((x, y), (x, y + 5), page[0])
    for x, h in ((128, 36), (262, 42)):  # Lamps of glowing water.
        mid.glow(x, H - h, 32, lamp, 0.5)
        mid.limb([[(x, H - h + 4, 0.9), (x, H - 3, 1.1)], [(x - 5, H - 1, 1.3), (x, H - 4, 1.2), (x + 5, H - 1, 1.3)]], dark, 0.2, 1)
        mid.tone(np.hypot(mid.dx(x), mid.y - H + h) < 4.6, 0.85 - 0.09 * (mid.dx(x) + mid.y - H + h), ramp("#2a9c94 #58d4c4 #a4f8e8 #f0fffa"))
        mid.paint(mid.box(x - 2, H - h - 6, x + 2, H - h - 5) | mid.box(x - 3, H - h + 4, x + 3, H - h + 4), dark[1])
    r = np.random.default_rng(3)
    for x in (72, 160, 178, 250):  # Heaps of ruined ones.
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
    pew = Piece((38, 24), fit=37, yaw=-34, pitch=14, ground=True, kind="props")  # Pews, pushed about.
    pew.add(box(26, 12, 1.6).at(0, -5, -5) | box(26, 1.6, 9).at(0, 0, 0), "old_wood", lies="x")
    for x in (-12.6, 12.6):
        pew.add(box(1.8, 17, 11, 0.4).at(x, -1.6, 0), "old_wood", tone=0.08)
    pew = pew.draw()
    wood = ramp("#0b0809 #1a1316 #2d2125 #473439 #6a5054")
    for x, flip in ((76, False), (190, True)):
        mid.put(pew, x, H - 1, wood, 0.25, flip=flip)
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
        run = []
        for i in range(n):
            run.append((x, y, 2.6 * math.sin(math.pi * (i + 0.5) / n) ** 1.4 * r.uniform(0.6, 1.1)))
            x, y = x + r.uniform(0.6, 2.0), y + r.uniform(-0.6, 2.0)
        mx, my = run[n // 2][0], run[n // 2][1]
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
        for q, (dxt, tw, th, top) in enumerate(((-0.2, 0.2, 0.62, "cone"), (0.12, 0.17, 0.4, "broken"))):  # What once stood on them.
            far.tower(x + dxt * w, max(5, tw * w), th * w, tones, foot=y + 1, top=top, windows=(7,), lamp=cyan, seed=s * 3 + q)
        far.island(x, y, w, deep, tones, between(lip, air, 0.25 if w < 35 else 0), s)
        far.line((x + 1, y + deep), (x + 1, y + deep + 7), cyan, 0.8)
        for q in range(3):
            far.island(x + (q - 1) * w * 0.4 + 3, y + deep * (0.8 + 0.3 * (q % 2)) + 5, 5, 5, tones, tones[2:], s + 9 + q)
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
    clump = Piece((32, 44), fit=43, ground=True, kind="props")
    for x, h, a, w in ((0, 34, 4, 5), (-7, 21, -15, 3.8), (7, 24, 14, 4), (12, 12, 33, 2.8), (-12, 11, -32, 2.6)):
        clump.add(shard(w, h).turn(z=a).at(x, -h * 0.72 + 2, 2 - abs(x) * 0.2), "ice", tone=-0.12)
    clump = clump.draw()
    small = clump.resize((22, 30), 0)
    gem = ramp("#0a1626 #0f2a3c #164152 #1f5a6a #2f7c8a #58a8b4")
    for x, im, flip in ((36, clump, False), (156, clump, True), (264, small, False), (184, small, True)):
        mid.glow(x, H - 14, 30, cyan, 0.3)
        mid.put(im, x, H - 1, gem, 0.2, flip=flip)
    mid.hills(4 + 4 * mid.wave(16, 3), dark[:4], 0.65)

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


LANDS = {f.__name__: f for f in (kingswood, warrens, road, blightwood, mire, frostpass, keep, plague, bonewaste, stormspire, emberhold, library, cathedral, abyss)}
