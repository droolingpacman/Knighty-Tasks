"""The camp in the woods by Vesper's shop, in layers the game stacks and lights (scripts/ui/camp_scene.gd).

Run from the project root (no network, no cost), after pixellab.py:
    python3 tools/art/camp.py

PixelLab drew the pieces (images.json "camp"); this trims them, brings their greens together, scallops the edges where a
tree was cut off by its picture, and plants the undergrowth. Everything is drawn in plain daylight: the game's shader
darkens it for dusk and night and adds the fire's light.

Coordinates: the camp is laid out on 240 pixels, a phone's width at 3x, with the horizon at row 205. The wide layers go on
for SIDE pixels at each side, for a screen opened up, and below and above for a tall one.

assets/sprites/camp/
    sky_day.png, sky_dusk.png   the camp's own skies, down to the horizon (at night it's the land's)
    stars.png                   for the night sky above the land's own
    far_cathedral.png           the Hollow Cathedral from outside: that land's own layers are its inside
    woods_0..2.png, mist.png    the wood behind in three depths and the mist between, in greys the game tints
    ground.png, front.png, canopy.png   the clearing; the near tree and plants; the leaves across the top
    shop.png, tree.png, tent.png        standing pieces
    <piece>_snow.png            the same under snow, for each of the last two rows but the canopy
    shop_lit.png                the shop's lit window and lamp, which the night doesn't darken
    fire.png                    the campfire, 8 frames; and pumpkin.png and fir.png for the holidays
"""

import json
import math
import random
from collections import deque
from pathlib import Path

from PIL import Image

from pixel import dither

ROOT = Path(__file__).resolve().parents[2]
RAW = Path(__file__).resolve().parent / "pixellab" / "camp"
OUT = ROOT / "assets" / "sprites" / "camp"
WIDE, SIDE = 560, 160
HORIZON = 205
BOTTOM = 440        # The ground's last row.
GROUND_TOP = 180    # Row of the ground layer's top edge...
FRONT_TOP = -100    # ...and of the front one's.
WOODS_TOP = -60
FIRE = (158, 254)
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


def ragged(im, seed, low=0.7, bottom=False):
    """Bites leafy scallops out of the edges a drawing was cut off at, down to `low` of its height."""
    im = im.copy()
    px, rng = im.load(), random.Random(seed)
    w, h = im.size
    bites = []
    for x in (0, w - 1):
        y = 0
        while y < h * low:
            r = rng.randrange(5, 13)
            bites.append((x, y, r))
            y += int(r * 1.3)
    for y in (0, h - 1) if bottom else (0,):
        x = 0
        while x < w:
            r = rng.randrange(5, 13)
            bites.append((x, y, r))
            x += int(r * 1.3)
    gone = set()
    for bx, by, r in bites:
        for y in range(max(0, by - r), min(h, by + r + 1)):
            for x in range(max(0, bx - r), min(w, bx + r + 1)):
                if (x - bx) ** 2 + (y - by) ** 2 < r * r + 3 * ((x * 7 + y * 5) % 5) - 6:
                    gone.add((x, y))
    for q in gone:
        px[q] = (0, 0, 0, 0)
    for x, y in gone:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= q[0] < w and 0 <= q[1] < h and q not in gone and px[q][3]:
                px[q] = INK
    return im


def rounded(im, seed, low=1.0):
    """Cuts a crown whose picture ended in straight sides to a lumpy round, over the top `low` of the drawing."""
    im = im.copy()
    px, rng = im.load(), random.Random(seed)
    w, h = im.width, im.height * low
    waves = [(n, rng.uniform(0, 6.3), .16 / n ** .5) for n in (3, 5, 8, 13)]
    inside = set()
    for y in range(im.height):
        for x in range(im.width):
            dx, dy = (x + .5 - w / 2) / (w / 2), (y + .5 - h / 2) / (h / 2)
            angle = math.atan2(dy, dx)
            edge = .98 + sum(a * math.sin(n * angle + p) for n, p, a in waves) * .6
            if low < 1 and dy > 0:  # Below the crown's middle only its sides are cut, and less and less.
                dy *= .5
            if y >= h or (abs(dx) ** 2.6 + abs(dy) ** 2.6) ** (1 / 2.6) < edge:
                inside.add((x, y))
    for y in range(im.height):
        for x in range(im.width):
            if (x, y) not in inside:
                px[x, y] = (0, 0, 0, 0)
    for x, y in inside:
        near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
        if px[x, y][3] and any(0 <= q[0] < im.width and 0 <= q[1] < im.height and q not in inside for q in near):
            px[x, y] = INK
    return im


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
    """A wide layer whose pixel (0, 0) is at column -SIDE and row `top` of the camp."""

    def __init__(self, top, bottom, width=WIDE):
        self.top = top
        self.im = Image.new("RGBA", (width, bottom - top))
        self.px = self.im.load()

    def set(self, x, y, c):
        x, y = x + SIDE, y - self.top
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.px[x, y] = tuple(c[:3]) + (255,)

    def add(self, im, x, base):
        self.im.paste(im, (int(x) + SIDE, int(base) - im.height - self.top), im)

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


def bare(x, y):
    """Whether feet have worn this spot bare: round the fire, and from there to the shop's door."""
    near = math.hypot((x - (FIRE[0] - 16)) / 70, (y - FIRE[1]) / 22) < 1
    return near or 222 < y < 250 and 92 + (y - 222) < x < 114 + (y - 222)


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
    """The Hollow Cathedral on the horizon, 320 wide to tile like the lands' own far layers."""
    w, h = 320, 137
    im = Image.new("RGBA", (w, h))
    px = im.load()
    stone, rim, light = rgb("#3b3350") + (255,), rgb("#4d4468") + (255,), rgb("#9a7fd0") + (255,)

    def box(x0, x1, top):
        for x in range(x0, x1 + 1):
            for y in range(top, h):
                px[x % w, y] = rim if x == x0 else stone

    def spire(x0, x1, top, height):
        mid, half = (x0 + x1) / 2, (x1 - x0) / 2 + 1
        for j in range(height):
            for x in range(math.ceil(mid - half * j / height), math.floor(mid + half * j / height) + 1):
                px[x % w, top - height + j] = stone

    for x in range(w):
        for y in range(h - 14 - int(5 * math.sin(x / 26) + 2 * math.sin(x / 9)), h):
            px[x, y] = stone
    for x0, top, height in ((128, 58, 30), (170, 58, 30)):
        box(x0, x0 + 13, top)
        spire(x0, x0 + 13, top, height)
        for y in range(top + 8, top + 22):
            for x in (x0 + 5, x0 + 6, x0 + 8, x0 + 9):
                px[x, y] = light
    box(142, 169, 76)
    for j in range(16):  # The gable between the towers.
        for x in range(156 - j, 157 + j):
            if 142 <= x <= 169:
                px[x, 60 + j] = stone
    for x in range(148, 165):  # The rose window.
        for y in range(76, 93):
            d = math.hypot(x - 156, y - 84)
            if d < 7.5 and not (abs(d - 4) < .6 or x == 156 or y == 84):
                px[x, y] = light
    box(184, 246, 96)
    for x in range(190, 246, 9):  # The nave: windows and buttresses.
        for y in range(103, 118):
            px[x, y] = px[x + 1, y] = light
        box(x + 4, x + 5, 92)
    box(214, 221, 82)
    spire(214, 221, 82, 26)
    for x0, top in ((30, 104), (54, 112), (290, 108)):  # Broken towers further off.
        box(x0, x0 + 8, top)
        spire(x0, x0 + 8, top, 12)
    im.save(OUT / "far_cathedral.png")


def woods(trees):
    """Three rows of trunks and crowns, thin where the land shows (columns 118 to 190)."""
    depths = (((-20, 14, 40, 66, 200, 214, 230), .62), ((-34, 4, 52, 200, 228), .82), ((-44, 30, 214), 1.05))
    rng = random.Random(8)
    for depth, (columns, size) in enumerate(depths):
        layer = Layer(WOODS_TOP, HORIZON + 12)
        far = [x for x in range(-SIDE - 20, -40, (26, 40, 62)[depth])] + [x for x in range(252, WIDE - SIDE + 20, (26, 40, 62)[depth])]
        for n, x in enumerate(list(columns) + far):
            tree = trees[(n + depth) % len(trees)]
            k = size * (.92 + .16 * rng.random()) * (1.0 if tree is trees[0] else .72)
            tree = sized(tree, k)
            if rng.random() < .5:
                tree = flip(tree)
            grey = tree.copy()
            px = grey.load()
            for q in ((i, j) for j in range(grey.height) for i in range(grey.width)):
                if px[q][3]:
                    v = 200 + round((max(px[q][:3]) - 60) * .16)
                    px[q] = (v, v, v, 255)
            layer.add(grey, x - (tree.width - 60) // 2, HORIZON + 2 + depth * 3)
        layer.save("woods_%d" % depth)
    mist = Layer(HORIZON - 46, HORIZON + 6)
    for y in range(HORIZON - 46, HORIZON + 6):
        for x in range(-SIDE, WIDE - SIDE):
            # Whole waves across the layer, so that it tiles as it drifts.
            if dither(x, y, (y - (HORIZON - 46)) / 50 * .42 * (.6 + .4 * math.sin((x + SIDE) * 2 * math.pi * 4 / WIDE))):
                mist.set(x, y, (255, 255, 255))
    mist.save("mist")


def ground(plants, snow):
    rng = random.Random(8)
    layer = Layer(GROUND_TOP, BOTTOM)
    earth = [rgb(c) for c in (("#aab6c8", "#c3cedd", "#8b99b0") if snow else ("#3f4230", "#4c5038", "#2f3226"))]
    grass = [rgb(c) for c in (("#dfe7f0", "#b8c4d6", "#8d9c86") if snow else ("#6b7a45", "#566638", "#435030", "#7d8450"))]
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
            speck = rng.random() < .2
            if dither(x, y, max(0, min(1, worn * 1.4))):
                c = lerp(dirt, c, .25 + .25 * speck)
            layer.set(x, y, c)
    dress = (lambda i: snowed(i, True)) if snow else (lambda i: i)
    bush, fern = sized(plants["bush"], .75), sized(plants["fern"], .75)
    for x, plant in ((118, bush), (-6, bush), (222, bush), (136, fern), (-50, fern), (-84, bush), (-130, bush), (258, fern), (290, bush), (340, bush)):
        layer.add(dress(plant), x, HORIZON + 10)
    blades(layer, rng, grass, HORIZON + 2, 226, 140, bare)
    for x, plant, base in ((118, sized(plants["fern_2"], .67), 232), (2, sized(plants["grass"], .67), 234), (-70, plants["fern"], 238), (270, plants["fern_2"], 240)):
        layer.add(dress(plant), x, base)
    blades(layer, rng, grass, 226, 268, 130, bare)
    blades(layer, rng, grass, 268, BOTTOM, 520, bare)
    layer.save("ground" + ("_snow" if snow else ""))


def front(plants, trees, leaves, snow):
    """What stands nearer than the fire: a great tree at the left and the plants along the bottom."""
    rng = random.Random(15)
    layer = Layer(FRONT_TOP, BOTTOM)
    dress = (lambda i: snowed(i, True)) if snow else (lambda i: i)
    grass = [rgb(c) for c in (("#dfe7f0", "#b8c4d6", "#8d9c86") if snow else ("#6b7a45", "#566638", "#435030", "#7d8450"))]
    # Crowns above the great trees, which a tall screen shows.
    for row, base in enumerate((-58, -30, 0, 30)):
        for n, x in enumerate([*range(-196 + row * 13, -56, 62), *range(166 + row * 9, WIDE - SIDE, 62)]):
            leaf = leaves[(n + row) % 2]
            layer.add(dress(flip(leaf) if n % 3 else leaf), x, base + (n * 7) % 12)
    for x, i, base in ((-196, 1, 290), (300, 0, 292)):
        layer.add(dress(trees[i]), x, base)
    layer.add(dress(trees[0]), -66, 284)
    for name, x, base in (("rock", 18, 292), ("stump", 44, 306), ("fern", -8, 304), ("fern_2", 196, 318), ("bush", 214, 304),
                          ("rock", 168, 300), ("grass", 84, 300), ("bush", -60, 306), ("fern", -100, 300), ("rock", 260, 296), ("fern_2", 292, 312)):
        layer.add(dress(plants[name]), x, base)
    blades(layer, rng, grass, 290, 352, 120, bare)
    for name, x, base in (("fern_2", -10, 338), ("fern", 38, 360), ("grass", 86, 346), ("bush", 196, 350), ("grass", 8, 366), ("grass", 136, 356),
                          ("fern", 166, 368), ("fern", -60, 350), ("bush", -120, 346), ("fern_2", 250, 352), ("bush", 310, 350), ("grass", 350, 340),
                          ("fern_2", 100, 396), ("bush", -8, 402), ("fern", 60, 412), ("grass", 150, 398), ("fern_2", 206, 408), ("bush", 262, 400),
                          ("fern", -70, 404), ("bush", 120, 430), ("fern", 6, 438), ("grass", 180, 434)):
        layer.add(dress(plants[name]), x, base)
    layer.save("front" + ("_snow" if snow else ""))


def canopy(leaves):
    """The leaves across the top of the screen, hung from its edge whatever its height."""
    layer = Layer(0, 56)
    for n, x in enumerate(range(-SIDE - 30, WIDE - SIDE, 58)):
        leaf = leaves[n % 2] if n % 3 else flip(leaves[n % 2])
        layer.add(leaf, x + 6 * (n % 3), (44, 28, 36)[n % 3])
    layer.save("canopy")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    trees = [rounded(ragged(muted(load("tree"), .3, dark=.8), 1, .45), 1, .5), rounded(ragged(muted(load("tree_2"), .3, dark=.85), 2, .6), 2, .5)]
    pine = ragged(load("pine", 17), 3, .35)
    leaves = [rounded(ragged(muted(load("tree").crop((0, 0, 128, 52)), .3, dark=.62), 5, 1, True), 5),
              rounded(ragged(muted(load("tree_2").crop((0, 0, 128, 46)), .3, dark=.62), 9, 1, True), 9)]
    plants = {"fern": muted(load("fern"), .6), "fern_2": muted(load("fern_2", 12), .6), "bush": muted(load("bush", 6), .45),
              "grass": muted(load("grass", 4), .7, (86, 98, 60)), "rock": muted(load("rock"), .2), "stump": muted(load("stump", 4), .45)}
    skies()
    cathedral()
    woods([pine, trees[1], trees[0]])
    canopy(leaves)
    for snow in (False, True):
        ground(plants, snow)
        front(plants, trees, leaves, snow)
    for name, im, ledges in (("shop", load("shop"), False), ("tent", load("tent"), False), ("tree", flip(trees[1]), True)):
        im.save(OUT / (name + ".png"))
        snowed(im, ledges).save(OUT / (name + "_snow.png"))
    shop = load("shop")
    lit = Image.new("RGBA", shop.size)
    for q in ((x, y) for y in range(shop.height) for x in range(shop.width)):
        r, g, b, a = shop.getpixel(q)
        if a and r > 200 and r - b > 90 and g > 110:
            lit.putpixel(q, (r, g, b, 255))
    lit.save(OUT / "shop_lit.png")
    frames = [Image.open(RAW / "flames" / ("%02d.png" % i)).convert("RGBA") for i in range(1, 9)]
    fire = Image.new("RGBA", (48 * 8, 48))
    for i, frame in enumerate(frames):
        fire.paste(frame, (i * 48, 0))
    fire.save(OUT / "fire.png")
    for name, cut in (("pumpkin", 0), ("fir", 7)):
        load(name, cut).save(OUT / (name + ".png"))
    print("wrote the camp to", OUT)


if __name__ == "__main__":
    main()
