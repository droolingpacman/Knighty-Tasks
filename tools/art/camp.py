"""The camp in the woods by Vesper's shop, in layers the game stacks and lights (scripts/ui/camp_scene.gd).

Run from the project root (no network, no cost), after pixellab.py:
    python3 tools/art/camp.py

PixelLab drew the pieces (images.json "camp"); this trims them, brings their greens together, hangs leaves across the top
and plants the undergrowth in mixed clusters. Every tree is a whole one, so only the edge of the screen ever cuts one off. Everything is drawn in plain daylight: the game's shader
darkens it for dusk and night and adds the fire's light.

Coordinates: the camp is laid out on 240 pixels, a phone's width at 3x, with the horizon at row 205. The wide layers go on
for SIDE pixels at each side, further than any screen shows, and below and above for a tall one.

assets/sprites/camp/
    sky_day.png, sky_dusk.png   the camp's own skies, down to the horizon (at night it's the land's)
    stars.png                   for the night sky above the land's own
    far_cathedral.png, far_library.png   the Hollow Cathedral and the Sunken Library from outside: their own layers are their insides
    woods_0..2.png, mist.png    the wood behind in three depths and the mist between, in greys the game tints
    ground.png, trees.png       the clearing, and the great trees behind the shop and the tent
    front.png, canopy.png       the nearest tree and plants, and the leaves across the top
    shop.png, tent.png          standing pieces
    hem.png                     the grass and plants growing up over the feet of those two
    <piece>_snow.png            the same under snow, for each of the last four rows but the canopy
    doorway.png, counter.png    the lit room in the shop's open doorway, and what's nearer than Vesper in it: counter, skull, lantern
    vesper.png                  her behind that counter, 4 frames: two of walking to the left, facing us, and a blink;
    vesper_<outfit>.png         and the same in each of her outfits
    spill.png                   the room's light on the steps and the ground
    shop_name.png               the letters and the moon on the shop's board, which the night darkens less
    weapons.png                 the knight's weapons standing in the ground, by rank, with their shadow and grass; and _snow
    door_rim.png                the gold edge round the doorway and its door, which says they can be tapped (ShopDoor)
    shop_lit.png                the shop's lit window and lamp, which the night doesn't darken
    shade_knight.png, _cat.png  their shadows on the ground
    fire.png                    the campfire, 8 frames; and pumpkin.png and fir.png for the holidays
"""

import json
import math
import random
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

import weapons
from forge_scene import SKY_H as LAND_H, Layer as Land, ramp
from pixel import dither

ROOT = Path(__file__).resolve().parents[2]
RAW = Path(__file__).resolve().parent / "pixellab" / "camp"
OUT = ROOT / "assets" / "sprites" / "camp"
WIDE, SIDE = 800, 280
HORIZON = 205
BOTTOM = 440        # The ground's last row.
GROUND_TOP = 180    # Row of the ground layer's top edge...
FRONT_TOP = -100    # ...and of the front one's.
WOODS_TOP = -60
FIRE = (158, 254)
SHOP, TENT = (14, 226), (158, 231)  # The left column and the lowest row of each.
INK = (12, 14, 14, 255)
OLIVE = (74, 84, 54)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def load(name, cut=0):
    """The largest connected piece of a drawing, once its lowest `cut` rows (a strip of ground) are off."""
    im = Image.open(RAW / (name + ".png")).convert("RGBA")
    im = im.crop((0, 0, im.width, im.getbbox()[3] - cut))
    px, seen, best = im.load(), set(), []
    for start in ((x, y) for y in range(im.height) for x in range(im.width)):
        if start in seen or not px[start][3]:
            continue
        queue, part = deque([start]), []
        seen.add(start)
        while queue:
            x, y = queue.popleft()
            part.append((x, y))
            for q in ((x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                if 0 <= q[0] < im.width and 0 <= q[1] < im.height and q not in seen and px[q][3]:
                    seen.add(q)
                    queue.append(q)
        best = max(best, part, key=len)
    out = Image.new("RGBA", im.size)
    for q in best:
        out.putpixel(q, px[q][:3] + (255,))
    return out.crop(out.getbbox())


def muted(im, amount, to=OLIVE, dark=1.0):
    """Pulls a plant's colors toward one olive, so that pieces drawn apart belong together. Warm ones stay."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and max(r, g, b) > 30:
                light = (r * 3 + g * 6 + b) / 900
                k = 0 if r > g + 25 else amount
                px[x, y] = tuple(min(255, round((v + (w * light - v) * k) * dark)) for v, w in zip((r, g, b), to)) + (a,)
    return im


def clump(im, box, seed):
    """One of the rounded clumps of leaves of a tree's crown, cut out with a leafy edge of its own."""
    x0, y0, x1, y1 = box
    im = im.crop(box)
    px, rng = im.load(), random.Random(seed)
    w, h = im.size
    lobes = [rng.uniform(.86, 1) for _ in range(round((w + h) / 5))]
    inside = set()
    for y in range(h):
        for x in range(w):
            dx, dy = (x + .5 - w / 2) / (w / 2), (y + .5 - h / 2) / (h / 2)
            turn = (math.atan2(dy, dx) / math.tau % 1) * len(lobes)
            edge = lobes[int(turn)] - .09 * (2 * (turn % 1) - 1) ** 2  # Each lobe is the tip of a leaf.
            if math.hypot(dx, dy) < edge and px[x, y][3]:
                inside.add((x, y))
    out = Image.new("RGBA", im.size)
    for x, y in inside:
        rim = any(q not in inside for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
        out.putpixel((x, y), INK if rim else px[x, y][:3] + (255,))
    return out


def flip(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def sized(im, k):
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.NEAREST)


def snowed(im, ledges=False):
    """Snow on whatever faces the sky: the top of each column and, with `ledges`, wherever a branch or leaf juts out."""
    im = im.copy()
    px = im.load()
    solid = {(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3]}
    for x in range(im.width):
        first = True
        for y in range(im.height):
            if (x, y) not in solid or (x, y - 1) in solid:
                continue
            open_above = all((x, y - k) not in solid for k in range(1, 6))
            if not first and not (ledges and open_above):
                continue
            first = False
            for k in range(3 if (x * 7 // 3) % 3 else 4):
                if (x, y + k) in solid:
                    px[x, y + k] = ((222, 231, 241), (206, 217, 232), (164, 180, 204), (164, 180, 204))[k] + (255,)
    return im


class Layer:
    """A layer whose pixel (0, 0) is at column `left` and row `top` of the camp; a wide one unless told otherwise."""

    def __init__(self, top, bottom, width=WIDE, left=-SIDE):
        self.top, self.left = top, left
        self.im = Image.new("RGBA", (width, bottom - top))
        self.px = self.im.load()

    def set(self, x, y, c):
        x, y = x - self.left, y - self.top
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.px[x, y] = tuple(c[:3]) + (255,)

    def shade(self, x, y, c, t):
        """Darkens a spot toward `c`, or on an empty one lays `c` itself."""
        if 0 <= x - self.left < self.im.width and 0 <= y - self.top < self.im.height:
            old = self.px[x - self.left, y - self.top]
            self.set(x, y, lerp(old[:3], c, t) if old[3] else c)

    def add(self, im, x, base):
        self.im.paste(im, (int(x) - self.left, int(base) - im.height - self.top), im)

    def save(self, name):
        self.im.save(OUT / (name + ".png"))


def blades(layer, rng, colors, y0, y1, count, clear):
    """Tufts of grass between two rows, nearest last; `clear(x, y)` keeps a spot bare."""
    for y in sorted(rng.randrange(y0, y1) for _ in range(count)):
        x = rng.randrange(-SIDE, WIDE - SIDE)
        spread = [(rng.randrange(-3, 4), rng.randrange(3, 6 + (y - HORIZON) // 22), rng.choice((-1, -.5, .5, 1)),
                   colors[rng.randrange(len(colors))]) for _ in range(rng.randrange(3, 7))]
        if clear(x, y):
            continue
        for dx, h, lean, c in spread:
            for j in range(h):
                layer.set(x + dx + round(lean * j * j / 9), y - j, lerp(c, (20, 22, 20), .35) if j < h // 3 else c)


GRASS = [rgb(c) for c in ("#6b7a45", "#566638", "#435030", "#7d8450")]
SNOWY = [rgb(c) for c in ("#dfe7f0", "#b8c4d6", "#8d9c86")]
SHADE, SNOW_SHADE = rgb("#1f2419"), rgb("#76859f")


ROOTS = 12  # How far up a great tree's foot grass grows.


def pool(layer, x, y, rx, ry, c):
    """A soft shadow on the ground, darkest in the middle and dithered out to an uneven rim."""
    for j in range(-math.ceil(ry), math.ceil(ry) + 1):
        for i in range(-math.ceil(rx), math.ceil(rx) + 1):
            d = math.hypot(i / rx, j / ry) + .12 * math.sin((x + i) * .9 + j)
            if dither(round(x + i), round(y + j), max(0, min(1, 1.6 * (1 - d)))):
                layer.shade(round(x + i), round(y + j), c, .75)


def rooted(layer, rng, im, x, base, snow, deep=4, shadow=True):
    """Stands a piece in the grass rather than on it: a shadow under it, its lowest edge curved and uneven, and tufts growing
    up over whatever of it is within `deep` rows of the ground."""
    x, base, w, h = int(x), int(base), im.width, im.height
    im = im.copy()
    px = im.load()
    feet = [i for i in range(w) if any(px[i, j][3] for j in range(max(0, h - deep), h))]
    left, right = feet[0], feet[-1]
    mid, half = (left + right) / 2, (right - left) / 2 + 1
    lift = min(6, half * .22)
    for i in feet:
        for j in range(h - round(lift * (1 - math.sqrt(max(0, 1 - ((i - mid) / half) ** 2)))) - rng.randrange(2), h):
            px[i, j] = (0, 0, 0, 0)
    if shadow:
        reach = max(half, w * .36)
        pool(layer, x + mid, base - 1 - lift / 3, reach + 4, max(2.5, reach * .16), SNOW_SHADE if snow else SHADE)
    layer.add(im, x, base)
    overgrown(layer, rng, im, x, base, snow, deep)


def overgrown(layer, rng, im, x, base, snow, deep, clear=lambda x, y: False):
    """Tufts along the foot of a piece that's `im` standing with its corner at column x and its lowest row over `base`."""
    px, h = im.load(), im.height
    foot = {}
    for i in range(im.width):
        low = next((j for j in range(h - 1, max(-1, h - deep - 4), -1) if px[i, j][3]), None)
        if low is not None:
            foot[i] = low
    tufts = []
    i = min(foot, default=0) - 2
    while foot and i < max(foot) + 3:
        near = foot.get(i, foot[min(foot, key=lambda k: abs(k - i))])
        # Most stand at the very edge, a few in front of it; under a tree they come up between the roots too.
        tufts.append((x + i, base - h + near + rng.choice((0, 1, 1, 2, 3)) - (rng.randrange(deep // 2) if deep == ROOTS else 0)))
        i += rng.choice((1, 2, 2, 3, 4))
    for tx, ty in sorted(tufts, key=lambda t: t[1]):
        if clear(tx, ty):
            continue
        for _ in range(rng.randrange(2, 4)):
            c, lean, tall = rng.choice(SNOWY if snow else GRASS), rng.choice((-1, -.5, .5, 1)), rng.choice((2, 3, 3, 4, 5, 6))
            dx = rng.randrange(-1, 2)
            for j in range(tall):
                layer.set(tx + dx + round(lean * j * j / 9), ty - j, lerp(c, (20, 22, 20), .35) if j < tall // 3 else c)
        if snow and rng.random() < .6:  # Snow drifted against it.
            for k in range(-2, 3):
                layer.set(tx + k, ty + 1, SNOWY[0 if abs(k) < 2 else 1])


def bare(x, y):
    """Whether feet have worn this spot bare: round the fire, and from there to the shop's door."""
    near = math.hypot((x - (FIRE[0] - 16)) / 70, (y - FIRE[1]) / 22) < 1
    return near or math.hypot((x - 188) / 22, (y - 234) / 8) < 1 or 222 < y < 250 and 92 + (y - 222) < x < 114 + (y - 222)


def skies():
    bands = {"day": "#6f7c8a #7f8b96 #929ca3 #a5acae #b7bab6 #c4c4ba", "dusk": "#262338 #3d2e48 #64404f #965649 #c67a4c #dba063"}
    clouds = {"day": (235, 232, 222), "dusk": (225, 140, 110)}
    for name, colors in bands.items():
        b = [rgb(c) for c in colors.split()]
        rng = random.Random(4)
        layer = Layer(FRONT_TOP, HORIZON)
        for y in range(FRONT_TOP, HORIZON):
            t = max(0, y / (HORIZON - 1)) ** 1.2 * (len(b) - 1)
            i = min(int(t), len(b) - 2)
            for x in range(-SIDE, WIDE - SIDE):
                layer.set(x, y, b[i + 1] if dither(x, y, t - i) else b[i])
        for _ in range(22):
            cx, cy, w = rng.randrange(-SIDE, WIDE - SIDE), rng.randrange(-60, 150), rng.randrange(35, 90)
            base = layer.px[5, cy - FRONT_TOP]
            for x in range(cx - w // 2, cx + w // 2):
                h = int(3 * math.sin(math.pi * (x - cx + w / 2) / w) + 1.5 * math.sin(x / 5))
                for y in range(cy - max(h, 0), cy + 1):
                    layer.set(x, y, lerp(base[:3], clouds[name], .28))
        layer.save("sky_" + name)
    rng = random.Random(6)
    stars = Layer(FRONT_TOP, HORIZON - 137)
    for _ in range(150):
        stars.set(rng.randrange(-SIDE, WIDE - SIDE), rng.randrange(FRONT_TOP, HORIZON - 137),
                  rng.choice(((110, 112, 136), (110, 112, 136), (150, 152, 172))))
    stars.save("stars")


def cathedral():
    """The Hollow Cathedral on the horizon, 320 wide to tile like the lands' own far layers, and painted with the forge's kit as they are."""
    g = Land(seed=151)
    far, stone = ramp("#352d49 #3d3454 #483e61 #54496f"), ramp("#241d34 #322945 #433758 #584a70 #74638f")
    slate, glass = ramp("#1c172b #29213a #382e4c #4b3f62"), ramp("#7c5cb8 #a486dc #d0b8f8")
    g.hills(16 + 9 * g.wave(70, 1), far, 0.4)
    for x, w, tall, gone in ((34, 15, 30, 5), (58, 12, 22, 20), (294, 16, 28, -3), (276, 11, 19, 20)):  # What's left of its town: the gable ends of houses, a corner fallen from some.
        end = g.inside([(x - w / 2, LAND_H), (x - w / 2, LAND_H - tall * 0.6), (x, LAND_H - tall), (x + w / 2, LAND_H - tall * 0.6), (x + w / 2, LAND_H)])
        end &= ~((g.dx(x) > gone) & (g.y < LAND_H - tall * 0.5 + 3 * g.wave(3, x)))
        g.tone(end & ~g.box(x - 1, LAND_H - tall * 0.62, x + 1, LAND_H - tall * 0.42), 0.55 - 0.03 * g.dx(x) + g.bricks(4, 3, x) * 0.6, far, 0.2)

    def window(x, spring, foot, half):
        """A lancet: a frame of light stone, glass set deep, a bar down the middle."""
        g.paint(g.pointed(x, half + 1, spring - 1, foot + 1), stone[4])
        g.paint(g.pointed(x, half, spring, foot), slate[0])
        light = g.pointed(x, half - 0.6, spring + 1, foot)
        g.tone(light, 0.9 - 0.03 * (g.y - spring), glass, 0.2)
        if half > 2:
            g.paint(light & (g.dx(x) == 0), slate[0])

    def wall(x0, x1, top, seed, shade=0.0):
        g.tone(g.box(x0, top, x1, LAND_H), 0.62 - shade - 0.4 * (g.x - x0) / (x1 - x0) + g.bricks(5, 4, seed) * 0.7, stone, 0.2)

    # The nave behind, under a steep roof, with a thin spire where its arms cross.
    wall(182, 250, 95, 3, 0.1)
    g.tone(g.inside([(180, 95), (180, 74), (246, 74), (252, 95)]), 0.8 - 0.022 * (g.y - 74) - 0.2 * ((g.y - 74) % 4 < 1), slate, 0.2)
    g.tone(g.box(180, 73, 246, 73), 0.9 + 0 * g.x, stone)
    g.tone(g.box(180, 95, 252, 96), 0.95 - 0.4 * (g.y - 95), stone)
    g.tone(g.inside([(212, 75), (217, 36), (222, 75)]), 0.62 - 0.12 * g.dx(217), slate, 0.2)
    g.line((217, 30), (217, 37), slate[2])
    for x in (194, 206, 218, 230, 242):
        window(x, 105, 119, 2.6)
    for x in (188, 200, 212, 224, 236, 248):  # Its buttresses, stepping out toward the ground, each with a small spire.
        for y, w in ((90, 1), (107, 2)):
            g.tone(g.box(x - w, y, x + w, LAND_H), 0.78 - 0.17 * g.dx(x), stone, 0.1)
        g.tone(g.inside([(x - 1.6, 90), (x, 83), (x + 1.6, 90)]), 0.7 - 0.2 * g.dx(x), stone, 0)
    # Its front: a gable with the rose window, between two towers.
    wall(140, 172, 72, 5)
    g.tone(g.inside([(138, 74), (156, 50), (174, 74)]), 0.6 - 0.012 * g.dx(156), stone, 0.2)
    for side in (-1, 1):
        g.line((156, 50), (156 + side * 18, 74), stone[4] if side < 0 else stone[1])
    d, a = np.hypot(g.dx(156), g.y - 78), np.arctan2(g.y - 78, g.dx(156))
    g.paint(d < 10, stone[4])
    g.paint(d < 9, slate[0])
    g.tone((d < 8.4) & (np.abs((a * 8 / (2 * math.pi)) % 1 - 0.5) < 0.38) & (np.abs(d - 4.4) > 0.6) | (d < 2), 0.95 - 0.05 * (g.dx(156) + g.y - 78 + 6), glass, 0.2)
    g.tone(g.box(140, 91, 172, 92), 0.95 - 0.4 * (g.y - 91), stone)
    window(147, 98, 108, 1.8)
    window(165, 98, 108, 1.8)
    g.paint(g.pointed(156, 6, 107, LAND_H), stone[4])
    g.paint(g.pointed(156, 4, 109, LAND_H), slate[0])
    for x, top, high in ((134, 60, 34), (178, 60, 34)):  # The right one has lost its spire.
        whole = x < 156
        g.tone(g.box(x - 8, top, x + 8, LAND_H), 0.56 - 0.045 * g.dx(x) + g.bricks(5, 4, x) * 0.7, stone, 0.2)
        for y in (top, top + 28, top + 48):
            g.tone(g.box(x - 9, y, x + 9, y + 1), 0.95 - 0.4 * (g.y - y) - 0.02 * g.dx(x), stone)
        for q in (-8, 8):  # Corner piers, and their little spires.
            g.tone(g.box(x + q - 1, top - 4, x + q + 1, LAND_H), 0.74 - 0.18 * g.dx(x + q), stone, 0.1)
            g.tone(g.inside([(x + q - 1.6, top - 4), (x + q, top - 11), (x + q + 1.6, top - 4)]), 0.7 - 0.2 * g.dx(x + q), stone, 0)
        if whole:
            g.tone(g.inside([(x - 7, top), (x, top - high), (x + 7, top)]), 0.62 - 0.085 * g.dx(x) - 0.16 * ((g.y - top) % 4 < 1), slate, 0.2)
            g.line((x, top - high - 5), (x, top - high), slate[2])
        else:
            rag = top - 13 + 9 * g.wave(5, 9) + 0.5 * (g.x - x + 7)
            g.tone(g.inside([(x - 7, top), (x - 3.6, top - 16), (x + 3.6, top - 16), (x + 7, top)]) & (g.y > rag), 0.62 - 0.085 * g.dx(x) - 0.16 * ((g.y - top) % 4 < 1), slate, 0.2)
        window(x, top + 9, top + 24, 3)
        window(x, top + 35, top + 44, 1.8)
    g.hills(7 + 6 * g.wave(36, 7), stone[:4], 0.5)
    g.image().save(OUT / "far_cathedral.png")


def library():
    """The Sunken Library on the horizon, its cracked dome standing in a lake. 320 wide to tile, as above."""
    g = Land(seed=161)
    bank, stone = ramp("#1c353b #234046 #2b4d52 #35595d"), ramp("#152a30 #20404a #315a60 #487a7c #6ea29e")
    glow, dark, shore, cx = ramp("#3f9c92 #70ccbc #b4f4e4"), ramp("#0e1f25")[0], LAND_H - 20, 156
    g.hills(27 + 8 * g.wave(60, 1), bank, 0.4)

    def column(x, top, w, whole=False):
        ragged = top + (0 if whole else 3 * g.noise(3, 1e6, x))
        g.tone((np.abs(g.dx(x)) <= w / 2) & (g.y >= ragged) & (g.y < shore + 1), 0.68 - 0.8 * g.dx(x) / w - 0.1 * (g.dx(x) % 2 < 1), stone, 0.1)
        if whole:
            g.tone((np.abs(g.dx(x)) <= w / 2 + 1.5) & (g.y >= top - 2) & (g.y < top + 1), 0.95 - 0.25 * (g.y - top + 2), stone, 0)

    # Wings to either side, roofless, some of their columns still up.
    for x, top, whole in ((92, 96, 0), (102, 88, 1), (112, 88, 1), (200, 88, 1), (210, 88, 1), (220, 99, 0), (232, 105, 0), (30, 103, 0), (284, 100, 1), (296, 107, 0)):
        column(x, top, 5, whole)
    for x0, x1 in ((98, 124), (188, 214)):  # The beams they carry.
        g.tone(g.box(x0, 83, x1, 86), 0.9 - 0.2 * (g.y - 83), stone, 0.1)
    # The hall under the dome: columns, and light between them.
    g.tone(g.box(cx - 32, 84, cx + 32, shore), 0.3 - 0.005 * g.dx(cx), stone, 0.2)
    for i, x in enumerate(range(cx - 25, cx + 26, 10)):
        g.paint(g.pointed(x, 2.6, 93, shore), dark)
        if i in (1, 3, 4):
            g.tone(g.pointed(x, 2, 94, shore), 0.95 - 0.028 * (g.y - 92), glow, 0.3)
    for x in range(cx - 30, cx + 31, 10):
        column(x, 88, 4, True)
    for y0, y1, w in ((79, 81, 36), (82, 84, 34)):
        g.tone(g.box(cx - w, y0, cx + w, y1), 0.95 - 0.2 * (g.y - y0) - 0.006 * g.dx(cx), stone, 0.1)
    # The dome: a round thing in one light, with ribs that run up to its top and a side of it fallen in.
    R, foot = 30, 78
    u, v = g.dx(cx) / R, (foot - g.y) / (R * 1.02)
    inside = (np.hypot(u, v) <= 1) & (v >= 0)
    across = np.clip(u / np.sqrt(np.clip(1 - v * v, 1e-3, 1)), -1, 1)
    rib = np.abs((np.arcsin(across) / (math.pi / 7) + 50.5) % 1 - 0.5) < 0.09 + 0.06 * v
    g.tone(inside, 0.5 - 0.42 * u + 0.24 * v + 0.16 * rib - 0.12 * ((foot - g.y) % 7 < 1), stone, 0.25)
    away = np.hypot(g.dx(cx + 14), (g.y - 57) * 0.9)
    ragged = 9.5 + 5 * (g.noise(4, 4, 3) - 0.5)
    g.paint(inside & (away < ragged + 1.3), stone[4])  # Its broken edge...
    g.paint(inside & (away < ragged), dark)
    rim = ragged - away + 1.6 * (g.noise(3, 3, 6) - 0.5)  # How far in from the edge.
    g.tone(inside & (away < ragged) & (g.y > 55) & (rim < 3.6 - 0.3 * np.abs(g.dx(cx + 13)) ** 0.8 + 0.12 * (g.y - 58)), 0.8 - 0.2 * rim, glow, 0.2)  # ...and the light inside.
    gone = (away < ragged) & (np.hypot(u, v) > 0.86) & (g.y < 60)
    g.a = np.where(gone, 0.0, g.a)  # Open to the sky at its rim.
    g.tone(g.box(cx - 6, 44, cx + 4, 48), 0.9 - 0.2 * (g.y - 44) - 0.05 * g.dx(cx), stone, 0.1)  # The lantern on top.
    g.tone(g.box(cx - 4, 36, cx + 2, 43), 0.6 - 0.1 * g.dx(cx - 1), stone, 0.1)
    g.paint(g.box(cx - 2, 38, cx, 43), glow[1])
    g.tone(g.inside([(cx - 6, 36), (cx - 1, 28), (cx + 4, 36)]), 0.65 - 0.1 * g.dx(cx - 1), stone, 0.1)
    # The lake: everything over it stands in it, upside down and broken by ripples.
    top = g.c.copy()
    lake = g.y >= shore
    deep = (g.y - shore).astype(int)
    rows = np.clip(shore - 1 - 2 * deep, 0, LAND_H - 1)
    shift = np.round(1.3 * np.sin(g.y * 1.9 + g.x * 0.12)).astype(int)
    seen = top[rows, (g.x.astype(int) + shift) % 320]
    g.tone(lake, 0.6 - 0.02 * deep, ramp("#1a343b #21424a #2a5058"), 0.3)
    g.paint(lake, seen, 0.45)
    shine = (g.noise(16, 1.1, 5) > 0.72) & lake
    g.paint(shine, stone[3], 0.8)
    g.paint((deep == 0) & lake, stone[3], 0.7)
    g.image().save(OUT / "far_library.png")


def woods(trees):
    """Three rows of whole trees as flat shapes, thin where the land shows (columns 128 to 180)."""
    rng = random.Random(21)
    for depth, (step, size) in enumerate(((22, .52), (34, .66), (52, .82))):
        layer = Layer(WOODS_TOP, HORIZON + 12)
        x, last = -SIDE - 40, None
        while x < WIDE - SIDE + 40:
            tree = rng.choice([t for t in trees if t is not last])
            last = tree
            tree = sized(tree, size * rng.uniform(.8, 1.15))
            tree = flip(tree) if rng.random() < .5 else tree
            if not (x + tree.width / 2 > 128 - depth * 9 and x - tree.width / 2 < 180 + depth * 9):
                grey = tree.copy()
                px = grey.load()
                for q in ((i, j) for j in range(grey.height) for i in range(grey.width)):
                    if px[q][3]:
                        v = 200 + round((max(px[q][:3]) - 60) * .16)
                        px[q] = (v, v, v, 255)
                layer.add(grey, x - tree.width // 2, HORIZON + 2 + depth * 3)
            x += round(step * rng.uniform(.7, 1.4))
        layer.save("woods_%d" % depth)
    mist = Layer(HORIZON - 46, HORIZON + 6)
    for y in range(HORIZON - 46, HORIZON + 6):
        for x in range(-SIDE, WIDE - SIDE):
            # Whole waves across the layer, so that it tiles as it drifts.
            if dither(x, y, (y - (HORIZON - 46)) / 50 * .42 * (.6 + .4 * math.sin((x + SIDE) * 2 * math.pi * 6 / WIDE))):
                mist.set(x, y, (255, 255, 255))
    mist.save("mist")


def ground(snow):
    rng = random.Random(8)
    layer = Layer(GROUND_TOP, BOTTOM)
    earth = [rgb(c) for c in (("#aab6c8", "#c3cedd", "#8b99b0") if snow else ("#3f4230", "#4c5038", "#2f3226"))]
    grass = SNOWY if snow else GRASS
    dirt = rgb("#6a5a48")
    for x in range(-SIDE, WIDE - SIDE):
        for y in range(HORIZON - 2 + int(2 * math.sin(x / 17)), BOTTOM):
            c = earth[2] if dither(x, y, min(.8, max(0, (y - HORIZON) / 158) * .8)) else earth[0]
            if rng.random() < .06:
                c = earth[1]
            worn = 1.35 - math.hypot((x - (FIRE[0] - 16)) / 62, (y - FIRE[1]) / 17)
            t = (y - 222) / 34
            if 0 < t < 1:
                worn = max(worn, 1.2 - abs(x - (100 + t * 30)) / (9 + t * 8))
            worn = max(worn, 1.25 - math.hypot((x - 188) / 24, (y - 234) / 9))  # The tent's mouth.
            speck = rng.random() < .2
            if dither(x, y, max(0, min(1, worn * 1.4))):
                c = lerp(dirt, c, .25 + .25 * speck)
            layer.set(x, y, c)
    pool(layer, FIRE[0], FIRE[1] - 1, 29, 8, rgb("#33291f"))  # Soot round the fire.
    if not snow:  # Fallen leaves and clover, so the grass isn't one even green.
        for _ in range(900):
            x, y = rng.randrange(-SIDE, WIDE - SIDE), rng.randrange(HORIZON + 6, BOTTOM)
            c = rng.choice([rgb(c) for c in ("#6e5232", "#7f6338", "#5a4a30", "#5f7044", "#4d6038")])
            layer.set(x, y, c)
            layer.set(x + 1, y, lerp(c, earth[2], .4))
    blades(layer, rng, grass, HORIZON + 2, 226, 200, bare)
    blades(layer, rng, grass, 226, 268, 190, bare)
    blades(layer, rng, grass, 268, BOTTOM, 620, bare)
    layer.save("ground" + ("_snow" if snow else ""))


# What grows where: a cluster's middle column, its row, and its plants from back to front. Each cluster is a mix, no two
# are alike, and a plant isn't seen twice close together. "~" before a name turns it round.
FAR_CLUSTERS = [
    (126, 226, "sapling_2 bush ~nettles"), (-8, 232, "holly bracken"), (150, 219, "heather"),
    (-62, 226, "~bush foxglove_2 fern_2"), (-128, 234, "sapling moss_rock heather"), (-196, 230, "bramble ~hosta"), (-250, 232, "bush reeds"),
    (282, 236, "sapling ~bush hosta_2"), (338, 230, "holly_2 fern"), (398, 236, "moss_rock_2 nettles"), (462, 232, "~bramble thistle"),
]
BY_WALLS = [(20, 228, "hosta_2"), (43, 233, "~heather"), (66, 233, "~grass"), (127, 231, "heather"), (252, 238, "~bramble nettles_2")]
NEAR_CLUSTERS = [
    (30, 292, "~fern moss_rock_2 toadstools"), (66, 300, "stump grass"), (222, 290, "rock"), (236, 306, "bush foxglove"),
    (2, 322, "bracken hosta"), (232, 340, "~log_2 holly_2"), (18, 350, "bramble ~heather"), (60, 364, "thistle fern_2"),
    (206, 366, "~bracken hosta_2"), (120, 372, "~reeds"), (166, 304, "heather"),
    (12, 398, "~holly nettles"), (222, 404, "moss_rock ~fern"), (76, 410, "~hosta reeds_2"), (168, 416, "thistle_2 ~grass"), (118, 436, "log"),
    (30, 438, "foxglove_2 bush"), (226, 440, "~nettles heather"),
    (-52, 304, "~log heather"), (-112, 300, "nettles ~hosta_2 foxglove"), (-170, 306, "~bush thistle"), (-230, 300, "fern moss_rock_2"),
    (-66, 346, "~bush reeds"), (-128, 356, "holly_2 toadstools"), (-196, 350, "~bracken grass"), (-250, 360, "bramble"),
    (-40, 396, "~fern_2 thistle"), (-104, 410, "moss_rock ~nettles_2"), (-160, 398, "~bramble foxglove_2"), (-226, 412, "log_2 hosta"),
    (276, 300, "~thistle_2 fern_2"), (330, 306, "log ~foxglove_2"), (392, 298, "~nettles moss_rock"), (452, 304, "bush hosta"),
    (290, 350, "~sapling heather"), (346, 358, "~moss_rock_2 bracken"), (408, 348, "~bush reeds"), (470, 356, "holly nettles"),
    (280, 402, "~grass hosta"), (336, 412, "bramble ~thistle"), (396, 400, "~fern foxglove"), (456, 410, "stump reeds_2"),
]


def plant(layer, plants, clusters, snow):
    rng = random.Random(5)
    for cx, base, names in sorted(clusters, key=lambda c: c[1]):
        names = names.split()
        each = [plants[n.lstrip("~")] for n in names]
        x = cx - sum(i.width * .62 for i in each) / 2
        for k, (name, im) in enumerate(zip(names, each)):
            im = flip(im) if name[0] == "~" else im
            rooted(layer, rng, snowed(im, True) if snow else im, x - im.width * .19, base + k * 3 + rng.randrange(-1, 2), snow)
            x += im.width * .62


def great_trees(plants, trees, snow):
    """The trees behind the shop and the tent, and on beside them for a wide screen, furthest first, and the plants before them."""
    rng = random.Random(9)
    layer = Layer(FRONT_TOP, HORIZON + 40)
    dress = (lambda i: snowed(i, True)) if snow else (lambda i: i)
    for name, x, base in (("spruce", -168, 220), ("spruce_2", 286, 220), ("birch", -236, 222), ("oak_2", 316, 226),
                          ("oak", -116, 224), ("dead_oak", 168, 223), ("spruce_2", -286, 232), ("spruce", 452, 232)):
        rooted(layer, rng, dress(trees[name]), x, base, snow, ROOTS)
    plant(layer, plants, FAR_CLUSTERS, snow)
    layer.save("trees" + ("_snow" if snow else ""))


def hem(plants, snow):
    """What ties the shop and the tent to the ground: shadow along their walls, and grass over it but at the door and the tent's mouth."""
    rng = random.Random(12)
    layer = Layer(HORIZON - 5, HORIZON + 50)
    shade = SNOW_SHADE if snow else SHADE
    for im, (x, base), way in ((load("shop"), SHOP, (76, 116)), (tent(), TENT, (178, 204))):
        px = im.load()
        for i in range(im.width):
            low = next((j for j in range(im.height - 1, im.height - 22, -1) if px[i, j][3]), None)
            for k in range(6 if low is not None else 0):
                if dither(x + i, base - im.height + low + 1 + k, 1 - k / 6):
                    layer.set(x + i, base - im.height + low + 1 + k, shade)
        overgrown(layer, rng, im, x, base, snow, 18, lambda q, _: way[0] < q < way[1])
    for x, y, r in ((84, 229, 5), (97, 231, 6), (91, 236, 4), (104, 238, 5), (111, 234, 3), (113, 244, 4), (76, 233, 3)):  # Stepping stones.
        pool(layer, x, y + 1, r + 2, r * .4 + 1.5, shade)
        for j in range(-r, r + 1):
            for i in range(-r, r + 1):
                d = math.hypot(i / r, j / (r * .42)) + .1 * math.sin(i * 1.7 + x)
                if d < 1:
                    c = ("#c9d4e2", "#aebbd0", "#8492aa") if snow else ("#80827a", "#66695f", "#474a43")
                    layer.set(x + i, y + j, rgb(c[0 if j < 0 and d < .8 else 2 if j > 0 and d > .55 else 1]))
    plant(layer, plants, BY_WALLS, snow)
    layer.save("hem" + ("_snow" if snow else ""))


def tent():
    """The tent without the patch of ground it was drawn on."""
    im = load("tent")
    px = im.load()
    for y in range(im.height - 11, im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            wood = r > g + 22
            if a and y >= im.height - 6 and not wood or a and g >= r - 4 and g > b + 8:
                px[x, y] = (0, 0, 0, 0)
    return im


DOOR = (70, 72, 19, 39)  # The planks in the shop's picture: column, row, width and height.


LEAF = 13  # How wide the open door looks, seen at a slant.
BOARD = (60, 43, 37, 20)  # The shop's board: its picture's column, row, width and height in the shop's.
BOARD_END = 4  # The row its arched top comes down to at its ends.
TIMBER = [rgb(c) for c in ("#241510", "#38231a", "#4a2f22", "#5f3f2c", "#7a553a", "#977050")]  # The beams' colors, dark to light.
LETTERS = {"S": ".#####. ##...## ##..... ######. .###### .....## ##...## .#####.", "H": "##...## ##...## ##...## ####### ####### ##...## ##...## ##...##",
           "O": ".#####. ##...## ##...## ##...## ##...## ##...## ##...## .#####.", "P": "######. .##..## .##..## .##..## .#####. .##.... .##.... ####..."}
MOON = ".## ##. #.. ##. .##"


def planks():
    """The closed door's shape, in its own pixels."""
    _, _, w, h = DOOR
    return {(x, y) for y in range(h) for x in range(w) if math.hypot((x - 9) / 9.6, min(0, y - 9) / 9.6) <= 1}


def leaf():
    """The door swung out toward us on hinges at the right: {pixel from the doorway's corner: color}, squeezed by the slant and
    taller at its free edge, which is the nearer one."""
    _, _, w, h = DOOR
    shape = planks()
    wood = [rgb(c) for c in ("#5a3820", "#74492a", "#8c5c36")]
    iron, shine = rgb("#3c3f4a"), rgb("#7d8494")
    out = {}
    for d in range(LEAF):
        u = round((LEAF - 1 - d) * (w - 1) / (LEAF - 1))
        near = d / (LEAF - 1)
        rows = [y for x, y in shape if x == u]
        top, low = min(rows) - 2.5 * near, h - 1 + 4 * near
        for y in range(round(top), round(low) + 1):
            c = INK[:3] if d in (4, 8) else wood[(1, 2, 1)[min(d // 4, 2)]]  # Three planks.
            if (d * 7 + y * 3) % 11 == 0 and d not in (4, 8):
                c = wood[0]
            for band in (round(12 - 1.5 * near), round(30 + 2.5 * near)):  # Iron bands, spreading toward the near edge.
                if d < LEAF - 2 and band <= y < band + 3:
                    c = (shine, iron, INK[:3])[y - band]
            if d < 3:
                c = lerp(c, rgb("#e09a40"), .3 - .1 * d)  # Lamplight from the room.
            out[(w + d, y)] = c
    for x, y in ((x, y) for x in (w + LEAF - 4, w + LEAF - 3) for y in range(20, 25)):  # Its handle.
        out[(x, y)] = rgb("#e6c268") if y < 22 else rgb("#b08836") if y < 24 else INK[:3]
    edge = {(x + 1, y + j): rgb("#4a2d1a") for x, y in out if x == w + LEAF - 1 for j in (0,)}
    out.update(edge)  # The door's thickness.
    for x, y in list(out):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in out:
                out[q] = INK[:3]
    return out


def board():
    """The shop's board, from its corner: ({pixel: color}, {pixel of the letters and the moon: color}). A violet field in a gilt
    line and a frame of the house's timber, its top arched."""
    _, _, w, h = BOARD
    mid = (w - 1) / 2
    top = [BOARD_END - round(4 * math.cos((x - mid) / (mid + 1) * math.pi / 2) ** .8) for x in range(w)]
    low = [h - 2 + round(1.2 * math.cos((x - mid) / mid * math.pi / 2)) for x in range(w)]
    wood, name = {}, {}
    for x in range(w):
        for y in range(top[x], low[x] + 1):
            deep = min(y - top[x], low[x] - y, x, w - 1 - x)
            c = rgb("#372a47" if (x * 3 + y * 7 + x // 4) % 9 == 0 else "#2b2138")
            if deep < 2:
                c = TIMBER[(5, 4)[deep] if y == top[x] + deep else (2, 1)[deep] if y == low[x] - deep else (3, 2)[deep]]
            elif deep == 2:
                c = rgb("#a87c38" if (x + y) % 7 else "#6e4f28")  # The gilt has worn off here and there.
            wood[x, y] = c
    for n, letter in enumerate("SHOP"):
        for y, row in enumerate(LETTERS[letter].split()):
            for x, dot in enumerate(row):
                if dot == "#":
                    name[3 + n * 8 + x, 8 + y] = rgb("#ffe9a8" if y == 0 else "#f0cf7c" if y < 4 else "#d3a350" if y < 7 else "#a87432")
    for x, y in list(name):
        for q in ((x + 1, y + 1), (x, y + 1), (x + 1, y)):
            if q not in name:
                wood[q] = rgb("#120c1c")  # The letters stand out from the board.
    for y, row in enumerate(MOON.split()):
        for x, dot in enumerate(row):
            if dot == "#":
                name[17 + x, 2 + y] = rgb("#ffe9a8" if y < 2 else "#f0cf7c")
    return wood, name


def open_shop(shop, snow=False):
    """The shop with its door open and the board over it."""
    im = shop.copy()
    for (x, y), c in leaf().items():
        im.putpixel((x + DOOR[0], y + DOOR[1]), c + (255,))
    x0, y0, w, _ = BOARD
    wood, _ = board()
    for x, y in wood:  # Its shadow on the wall, then its outline.
        for k in (1, 2, 3):
            if (x, y + k) not in wood:
                r, g, b, a = im.getpixel((x0 + x, y0 + y + k))
                im.putpixel((x0 + x, y0 + y + k), lerp((r, g, b), INK[:3], .55 if k < 3 else .3) + (a,))
    for x, y in wood:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in wood:
                im.putpixel((x0 + q[0], y0 + q[1]), INK)
    for (x, y), c in wood.items():
        im.putpixel((x0 + x, y0 + y), c + (255,))
    if snow:
        for x in range(w):
            top = min(y for i, y in wood if i == x)
            for k in range(1 + (x * 5 // 7) % 3 // 2, -1, -1):
                im.putpixel((x0 + x, y0 + top - 1 + k), ((222, 231, 241), (206, 217, 232), (164, 180, 204))[k] + (255,))
    return im


ROOM = [rgb(c) for c in ("#4a2614", "#7a4018", "#b8702a", "#e6a848", "#ffdc86")]  # The room's light, from its corners to its lantern.
LANTERN_AT, SKULL_AT, VESPER_ROW, COUNTER_ROW = (2, 5), (2, 19), 8, 26
LANTERN = ["...K...", "..K.K..", ".KKKKK.", "KIIIIIK", ".KyYyK.", ".KYWYK.", ".KYWYK.", ".KoYoK.", "KIIIIIK", ".KKKKK."]
SKULL = [".KKKKK.", "KwwwwsK", "KwwwwsK", "KKKwKKK", "KKKwKKK", "KwwKwsK", ".KwswK.", ".KKKKK."]
SMALL = {k: rgb(c) for k, c in {"K": "#160e0e", "I": "#4a4550", "o": "#df9346", "y": "#fdbd68", "Y": "#fbf37a", "W": "#fffbe0",
                                "w": "#eadfc4", "s": "#b89c78"}.items()}
# Vesper at this size: her veil and circlet, black bob, pale face and the brooch, down to the counter.
VESPER = {k: rgb(c) for k, c in {"V": "#4c5a66", "K": "#0c0b0e", "C": "#dee2e1", "H": "#2c282a", "h": "#5d5356", "S": "#fee7dd", "s": "#e0a898",
                                 "E": "#5a95a8", "l": "#292f34", "m": "#d08a80", "D": "#26242a"}.items()}
VESPER_FRONT = ["....VVVVV....", "..VVKKKKKVV..", ".VVKCCCCCKVV.", ".VKHHhHhHHKV.", ".VKHhHHHhHKV.", ".VKHSHHHSHKV.", ".VKSESSSESKV.",
                ".VKSESSSESKV.", "VVKSSSSSSSKVV", "VVKHSSmSSHKVV", "VVKKHsssHKKVV", "VVKKKKsKKKKVV", "VKKKKKCKKKKKV", "VKDKKDKDKKDKV",
                "KDDKKKDKKKDDK", "KDDKKDKDKKDDK", "KDDKKKKKKKDDK", "KKDKKKKKKKDKK"]
VESPER_LEFT = ["....VVVVV....", "..VVKKKKKVV..", ".VKCCCCKKKVV.", ".VKhHhHHHKKV.", ".VHhHHhHHKKV.", ".VHSHHSHHHKV.", ".VSESSESHHKV.",
               ".VSESSESHHKV.", ".VSSSSSSHKKVV", ".VHSmSSHHKKVV", ".VKHsssHKKKVV", ".VKKKsKKKKKVV", ".VKKKCKKKKKKV", "..KDKDKKKDKKV",
               ".KDDKKKKKDDKV", ".KDDKDKKKDDKV", ".KDDKKKKKKDDK", ".KKDKKKKKKDKK"]

# What her outfits (shop.py) change at this size: "row: letters" laid over the front view and the side view ("." leaves it as it is),
# then colors, her own letters among them. The side view is the walking one, which her blink and steps are made from too.
SHAWL = {12: ".K1111C1111K.", 13: ".11111111111.", 14: "1112111112111", 15: "1121111111211", 16: "1111KKKKK1111", 17: "111KKKKKKK111"}
SHAWL_LEFT = {12: ".K111C11111K.", 13: ".11111111111.", 14: ".11211111211.", 15: ".12111111121.", 16: ".111KKKKK1111", 17: ".11KKKKKKK111"}
HAT = {0: "....33333....", 1: "...3333333...", 2: "...4444444...", 3: "3333333333333", 4: ".33333333333."}
WITCH = {0: "......3333...", 1: "....33333....", 2: "...4444444...", 3: "3333333333333", 4: ".33333333333."}
# Her head from row 5 down without the veil, front and side.
UNVEILED = ["..HHSHHHSHH..", "..HSESSSESH..", "..HSESSSESH..", "..HSSSSSSSH..", "..HHSSmSSHH..", "..HHHsssHHH..", "....KKsKK...."]
UNVEILED_LEFT = ["..HSHHSHHHH..", "..SESSESHHH..", "..SESSESHHH..", "..SSSSSSHHH..", "..HSmSSHHHH..", "...HsssHHH...", "....KsKKK...."]
VESPER_WEARS = {
    "new_year": ({**SHAWL, 2: "..5.......5..", 5: "5............", 8: "............5", 12: ".K111555111K."},
                 {**SHAWL_LEFT, 2: "..5.......5..", 7: "...........5.", 12: ".K1155511111K"}, {"1": "#1c2a66", "2": "#2f4596", "5": "#dee2e1"}),
    "valentine": ({**SHAWL, 2: ".........55..", 3: ".........56.."}, {**SHAWL_LEFT, 2: "........55...", 3: "........56..."},
                  {"1": "#6a1a2c", "2": "#8c2c40", "5": "#a02038", "6": "#5c1020"}),
    "easter": ({**SHAWL, 1: "..........5..", 2: ".........565.", 3: "..........5.."}, {**SHAWL_LEFT, 1: ".........5...", 2: "........565..", 3: ".........5..."},
               {"1": "#a89cb4", "2": "#d6cce0", "5": "#fbfaf2", "6": "#c8c860"}),
    "midsummer": ({**HAT, 13: "........55...", 14: "........55..."}, {**HAT, 13: "........55...", 14: "........55..."},
                  {"3": "#1c1a1e", "4": "#c09038", "5": "#e0a030"}),
    "halloween": ({**SHAWL, **WITCH}, {**SHAWL_LEFT, **WITCH}, {"1": "#5a2460", "2": "#7a3a80", "3": "#1c1a1e", "4": "#7a3a80"}),
    "thanksgiving": ({**SHAWL, 2: "..........5..", 3: ".........55.."}, {**SHAWL_LEFT, 2: ".........5...", 3: "........55..."},
                     {"1": "#96461c", "2": "#c06a30", "5": "#e0a030"}),
    "christmas": ({11: ".222KKsKK222.", 12: "2222KKCKK2222", 13: "K222KKKKK222K", 14: "KKKK2KKK256KK", 15: "KKKK2KKK2KKKK", 16: "KKKK2KKK2KKKK",
                   17: "KKKK2KKK2KKKK"},
                  {11: ".222KsKKK222.", 12: ".222KCKKK222.", 13: ".K22KKKKK22K.", 14: ".KKK2KKK256K.", 15: ".KKK2KKK2KKKK", 16: ".KKK2KKK2KKKK",
                   17: ".KKK2KKK2KKKK"}, {"2": "#e8e6ea", "5": "#3c8c46", "6": "#d02c30"}),
}
BARE = ("midsummer", "halloween")  # The outfits with a hat in place of the veil.


def dressed(rows, change, unveiled=None):
    """Her rows of letters with an outfit's laid over them. `unveiled`: her head for one with a hat in place of the veil."""
    out = [list(row) for row in rows]
    if unveiled:
        out = [["."] * len(rows[0]) for _ in range(5)] + [list(row) for row in unveiled] + \
            [["." if k == "V" else k for k in row] for row in out[12:]]
    for y, row in change.items():
        for x, k in enumerate(row):
            if k != ".":
                out[y][x] = k
    return ["".join(row) for row in out]


def vesper(front, left, colors):
    """Her 4 frames behind the counter: two of walking to the left, facing us, and a blink."""
    wide = len(front[0])
    her = Image.new("RGBA", (wide * 4, COUNTER_ROW - VESPER_ROW))
    blink = [row.replace("E", "l") if y == 7 else row.replace("E", "S") for y, row in enumerate(front)]
    for n, rows in enumerate((left, ["." * wide] + left[:-1], front, blink)):  # One step a pixel lower.
        for y, row in enumerate(rows):
            for x, k in enumerate(row):
                if k != ".":
                    her.putpixel((n * wide + x, y), colors[k] + (255,))
    return her


def doorway():
    """The room behind the open door, what its light falls on, the name on the board and the edge that says "tap"."""
    _, _, w, h = DOOR
    shape = planks()
    room, near = Image.new("RGBA", (w, h)), Image.new("RGBA", (w, h))

    def put(im, rows, x0, y0, colors=SMALL):
        """Draws a small thing from its rows of letters, but for what the doorway's arch would hide."""
        for y, row in enumerate(rows):
            for x, k in enumerate(row):
                if k != "." and (x0 + x, y0 + y) in shape:
                    im.putpixel((x0 + x, y0 + y), colors[k] + (255,))

    for x, y in shape:
        t = max(0, 1 - math.hypot((x - LANTERN_AT[0] - 4) * 1.1, (y - LANTERN_AT[1] - 7) * .8) / 26) * (len(ROOM) - 1)
        i = min(int(t), len(ROOM) - 2)
        room.putpixel((x, y), ROOM[i + 1 if dither(x, y, min(1, t - i)) else i] + (255,))
    glass = [(rgb(a), rgb(b)) for a, b in (("#7d2430", "#c04a50"), ("#2f6a4c", "#58a070"), ("#4a3a80", "#7a66c0"), ("#8a5a1e", "#c89040"))]
    for y, bottles in ((11, ((10, 0, 3), (13, 2, 4), (16, 1, 3))), (19, ((10, 1, 4), (13, 3, 3), (16, 0, 4)))):
        put(room, ["K" * 10], 9, y, {"K": rgb("#3a1d10")})
        for x, kind, tall in bottles:  # Its lit side faces the lantern.
            put(room, ["G"] + ["gG"] * (tall - 1), x, y - tall, {"g": glass[kind][1], "G": glass[kind][0]})
    for x, y in shape:
        k = y - COUNTER_ROW
        if k >= 0:  # The counter: its lit top, then panels.
            seam = (x - 1) % 6
            c = ("#ffd894", "#c88a48", "#2a160e")[k] if k < 3 else "#2a160e" if k > 10 else "#241209" if seam == 0 else "#2e180f" if k == 4 else \
                "#5e3520" if seam == 1 else "#472616"
            near.putpixel((x, y), rgb(c) + (255,))
    put(near, SKULL, *SKULL_AT)
    put(near, ["K"] * 3, LANTERN_AT[0] + 3, LANTERN_AT[1] - 3)
    put(near, LANTERN, *LANTERN_AT)
    for x, y in shape:  # The wall's thickness, in shadow at the left.
        if (x - 1, y) not in shape:
            near.putpixel((x, y), rgb("#2a1810") + (255,))
        elif (x - 2, y) not in shape:
            near.putpixel((x, y), lerp((near if near.getpixel((x, y))[3] else room).getpixel((x, y))[:3], (42, 24, 16), .5) + (255,))
    room.save(OUT / "doorway.png")
    near.save(OUT / "counter.png")
    vesper(VESPER_FRONT, VESPER_LEFT, VESPER).save(OUT / "vesper.png")
    for outfit, (front, left, colors) in VESPER_WEARS.items():
        colors = {**VESPER, **{k: rgb(c) for k, c in colors.items()}}
        heads = (UNVEILED, UNVEILED_LEFT) if outfit in BARE else (None, None)
        vesper(dressed(VESPER_FRONT, front, heads[0]), dressed(VESPER_LEFT, left, heads[1]), colors).save(OUT / ("vesper_%s.png" % outfit))
    name = Image.new("RGBA", BOARD[2:])
    for q, c in board()[1].items():
        name.putpixel(q, c + (255,))
    name.save(OUT / "shop_name.png")
    around = {(x, y) for y in range(-7, h) for x in range(-7, w + 7) if math.hypot((x - 9) / 14.9, min(0, y - 9) / 14.9) <= 1} | set(leaf())
    rim = Image.new("RGBA", (w + 9 + LEAF + 6, h + 9 + 8))
    for x, y in {(x + i, y + j) for x, y in around for i in (-1, 0, 1) for j in (-1, 0, 1)} - around:
        if y < h - 5 and not (x < 0 and 1 < y < 19):  # Behind the lantern; its foot is in the flowers.
            rim.putpixel((x + 9, y + 9), rgb("#ffd36a") + (255,))
    rim.save(OUT / "door_rim.png")
    spill = Image.new("RGBA", (70, 34))
    for y in range(34):
        for x in range(70):
            t = y / 33
            d = abs(x - (26 + t * 4)) / (10 + t * 18)
            if d < 1 and dither(x, y, min(1, (1 - d) * 1.9) * (1 - t) ** .8):
                spill.putpixel((x, y), rgb("#ffb84e") + (255,))
    spill.save(OUT / "spill.png")


STAND = (56, 72)  # A standing weapon's cell...
STAND_FOOT = (32, 64)  # ...and where in it the weapon meets the ground.
STAND_COLUMNS = 9
UPRIGHT = {17, 26, 30, 39}  # The Censer and the Dragonbreath, whose fire would be in the dirt, the Crozier and the Orbstaff stand on their foot; the rest head down.
RESTING = {1, 2, 5, 10, 22, 25, 33}  # The Hatchet, clubs, maces and hammers stand on their heads; blades and points are sunk in.
LEAN = 8  # Degrees off upright, away from the knight.


def standing(rank, snow):
    """A weapon of his as he leaves it by the fire: its own outline (weapon_shapes.py), stuck in the ground, with a shadow and grass at its foot."""
    lean = math.radians(LEAN)
    im = weapons.drawn(rank, (64, 64), -math.pi / 2 - lean if rank in UPRIGHT else math.pi / 2 - lean, 128)
    im = im.crop(im.getbbox())
    im = im.crop((0, 0, im.width, im.height - (1 if rank in RESTING else 3)))
    foot = [x for x in range(im.width) if any(im.getpixel((x, im.height - 1 - k))[3] for k in range(3))]
    mid, half = (foot[0] + foot[-1]) / 2, (foot[-1] - foot[0]) / 2
    layer = Layer(-STAND_FOOT[1], STAND[1] - STAND_FOOT[1], STAND[0], -STAND_FOOT[0])
    rng = random.Random(rank)
    pool(layer, 0, 0, half + 5, 2.5, SNOW_SHADE if snow else SHADE)
    layer.add(im, -round(mid), 1)
    overgrown(layer, rng, im, -round(mid), 1, snow, 3)
    return layer.im


def stand_weapons(snow):
    w, h = STAND
    sheet = Image.new("RGBA", (w * STAND_COLUMNS, h * -(-weapons.RANKS // STAND_COLUMNS)))
    for rank in range(weapons.RANKS):
        sheet.paste(standing(rank, snow), (rank % STAND_COLUMNS * w, rank // STAND_COLUMNS * h))
    sheet.save(OUT / ("weapons%s.png" % ("_snow" if snow else "")))


def front(plants, trees, snow):
    """What stands nearer than the fire: an old tree at the left, one far to the right, and the plants along the bottom."""
    rng = random.Random(15)
    layer = Layer(FRONT_TOP, BOTTOM)
    dress = (lambda i: snowed(i, True)) if snow else (lambda i: i)
    grass = SNOWY if snow else GRASS
    for name, x, base in (("dead_oak_2", -134, 290), ("dead_oak_3", 300, 288)):
        rooted(layer, rng, dress(trees[name]), x, base, snow, ROOTS)
    for y0, y1, count in ((284, 330, 130), (330, 380, 170), (380, BOTTOM, 190)):
        plant(layer, plants, [c for c in NEAR_CLUSTERS if y0 - 4 <= c[1] < y1 - 4 or y1 == BOTTOM and c[1] >= y1 - 4], snow)
        blades(layer, rng, grass, y0 + 6, y1 + 6, count, bare)
    layer.save("front" + ("_snow" if snow else ""))


def canopy(leaves):
    """The leaves across the top of the screen, hung from its edge whatever its height, higher over the gap in the trees."""
    layer = Layer(0, 84)
    rng = random.Random(3)
    for row, (low, step) in enumerate(((6, 34), (20, 40), (36, 52))):
        x = -SIDE - 40
        while x < WIDE - SIDE:
            leaf = rng.choice(leaves)
            leaf = flip(leaf) if rng.random() < .5 else leaf
            gap = max(0, 1 - abs(x + leaf.width / 2 - 140) / 70)
            dark = muted(leaf, 0, dark=(.55, .72, .9)[row])
            layer.add(dark, x, low + leaf.height * .55 + rng.randrange(-5, 7) - gap * (14 + 16 * row))
            x += round(step * rng.uniform(.75, 1.35))
    layer.save("canopy")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    whole = {"oak": 0, "oak_2": 2, "dead_oak": 7, "dead_oak_2": 0, "dead_oak_3": 4, "spruce": 9, "spruce_2": 20, "birch": 14}
    trees = {n: muted(load(n, cut), .5 if n.startswith("spruce") else .25, dark=.88) for n, cut in whole.items()}
    crown = muted(Image.open(RAW / "oak.png").convert("RGBA"), .25, dark=.8)
    leaves = [clump(crown, box, k) for k, box in enumerate(((72, 46, 152, 98), (8, 58, 80, 110), (150, 64, 215, 122), (70, 4, 146, 50), (16, 119, 74, 161)))]
    cuts = {"bracken": 7, "bramble": 7, "hosta": 7, "hosta_2": 5, "nettles": 8, "nettles_2": 5, "foxglove_2": 5, "heather": 5, "thistle": 3, "toadstools": 7,
            "log_2": 6, "sapling_2": 9, "moss_rock": 8, "moss_rock_2": 13, "reeds": 3, "fern_2": 10, "bush": 2, "grass": 6, "stump": 5}
    plain = ("holly", "holly_2", "foxglove", "thistle_2", "log", "sapling", "reeds_2", "fern", "rock")
    gentle = ("rock", "moss_rock", "moss_rock_2", "toadstools", "heather", "foxglove", "foxglove_2")
    plants = {n: muted(load(n, cuts.get(n, 0)), .25 if n in gentle else .5) for n in [*cuts, *plain]}
    skies()
    cathedral()
    library()
    woods(list(trees.values()))
    canopy(leaves)
    for snow in (False, True):
        ground(snow)
        great_trees(plants, trees, snow)
        hem(plants, snow)
        front(plants, trees, snow)
        stand_weapons(snow)
    for name, im, ledges in (("shop", open_shop(load("shop")), False), ("tent", tent(), False)):
        im.save(OUT / (name + ".png"))
        if name == "shop":
            im = open_shop(load("shop"), True)
        snowed(im, ledges).save(OUT / (name + "_snow.png"))
    shop = open_shop(load("shop"))
    lit = Image.new("RGBA", shop.size)
    for q in ((x, y) for y in range(shop.height) for x in range(shop.width)):
        r, g, b, a = shop.getpixel(q)
        if a and r > 200 and r - b > 90 and g > 110:
            lit.putpixel(q, (r, g, b, 255))
    lit.save(OUT / "shop_lit.png")
    doorway()
    frames = [Image.open(RAW / "flames" / ("%02d.png" % i)).convert("RGBA") for i in range(1, 9)]
    fire = Image.new("RGBA", (48 * 8, 48))
    for i, frame in enumerate(frames):
        fire.paste(frame, (i * 48, 0))
    fire.save(OUT / "fire.png")
    for name, cut in (("pumpkin", 0), ("fir", 7)):
        im = load(name, cut)
        layer = Layer(0, im.height + 8, im.width + 16, -8)
        rooted(layer, random.Random(2), im, 0, im.height, name == "fir")
        layer.save(name)
    for name, rx, ry in (("knight", 23, 4), ("cat", 11, 3)):
        layer = Layer(-ry - 1, ry + 2, rx * 2 + 3, -rx - 1)
        pool(layer, 0, 0, rx, ry, (24, 22, 18))
        layer.save("shade_" + name)
    print("wrote the camp to", OUT)


if __name__ == "__main__":
    main()
