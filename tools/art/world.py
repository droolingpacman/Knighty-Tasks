"""Draws the battle backgrounds as pixel art: one set of layers per biome.

Run from the project root:
    python3 tools/art/world.py [--preview out.png]

Writes to assets/sprites/world/<biome>/:
    sky.png     static sky (tiles horizontally)
    far.png     distant silhouettes   (parallax, slow)
    mid.png     closer scenery        (parallax, medium)
    fog.png     semi-transparent haze (parallax, fast)
    ground.png  road tile             (scrolls with the hero)

The first biome, the Ashen Keep, is drawn in this file; the others are in
biomes.py. All layers tile seamlessly left-to-right and the game draws them
at 3x. scripts/systems/biomes.gd says which chapters show which biome.
"""

import json
import math
import random
import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, dither, hex_rgba

SCENE_W = 320       # layer width in art pixels (tiles horizontally)
SKY_H = 137         # sky/parallax height; the ground starts at this row
GROUND_H = 37
GROUND_TILE_W = 64

PALETTE = {
    # sky, top to horizon
    "1": "#0b0d13",
    "2": "#141320",
    "3": "#22182a",
    "4": "#3a2030",
    "5": "#5a2b33",
    "6": "#7a3a38",
    "*": "#8a8aa0",  # star
    "m": "#d8d0bc",  # moon
    "M": "#b3aa96",  # moon shade
    "n": "#9a917f",  # moon crater
    "~": "#2a1a26",  # cloud streak
    # far layer (hazy, lighter so dark characters read against it)
    "f": "#3d2733",
    "F": "#4a2f3b",
    "w": "#a0573f",  # lit window
    # mid layer
    "d": "#1e161d",
    "D": "#33262e",  # moonlit rim
    "t": "#191217",  # dead tree
    # fog
    "g": "#6b4a55",
    # ground
    "s": "#3a322d",  # stone
    "S": "#4d4239",  # stone highlight
    "x": "#1a1614",  # gap
    "e": "#241f1c",  # dirt
    "E": "#1a1615",  # dirt dark
    "p": "#3a332e",  # pebble
    "r": "#3b3526",  # dead grass
}

SKY_BANDS = ["1", "2", "3", "4", "5", "6"]


def sky():
    cv = Canvas(SCENE_W, SKY_H, PALETTE)
    # Gradient with ordered dithering between bands.
    for y in range(SKY_H):
        t = (y / (SKY_H - 1)) ** 1.6 * (len(SKY_BANDS) - 1)
        i = min(int(t), len(SKY_BANDS) - 2)
        for x in range(SCENE_W):
            cv.set(x, y, SKY_BANDS[i + 1] if dither(x, y, t - i) else SKY_BANDS[i])
    rng = random.Random(3)
    for _ in range(40):
        x, y = rng.randrange(SCENE_W), rng.randrange(0, 55)
        cv.set(x, y, "*")
    # Moon with shading and craters.
    mx, my, r = 185, 34, 15
    cv.circle(mx, my, r, "m")
    for y in range(my - r - 1, my + r + 1):
        for x in range(mx - r - 1, mx + r + 1):
            if cv.get(x, y) == "m" and (x - mx + 6) ** 2 + (y - my - 4) ** 2 > (r + 3) ** 2:
                cv.set(x, y, "M")
    for cx, cy, cr in ((180, 29, 3), (191, 38, 2.2), (185, 42, 1.5), (193, 27, 1.4)):
        cv.circle(cx, cy, cr, "n")
    # Thin cloud streaks crossing the moon and sky.
    for (x0, y0, length) in ((150, 38, 70), (165, 44, 40), (20, 60, 90), (120, 30, 50), (150, 75, 110)):
        cv.line((x0, y0), (x0 + length, y0), "~", wrap=True)
        cv.line((x0 + 8, y0 + 1), (x0 + length - 12, y0 + 1), "~", wrap=True)
    return cv.image()


def tower(cv, x, w, h, color, rim=None, broken=False, rng=None, windows=None):
    """A tower standing on the bottom edge, with a pointed or broken roof."""
    base = cv.h
    top = base - h
    cv.rect(x, top, x + w - 1, base - 1, color, wrap=True)
    if broken:
        # Jagged, crumbled top.
        y = top
        for i in range(w):
            y = max(top - 3, min(top + 4, y + rng.choice((-1, 0, 1))))
            cv.line((x + i, y), (x + i, top), color, wrap=True)
    else:
        cv.polygon([(x - 2, top), (x + w / 2, top - w * 1.1), (x + w + 2, top)], color, wrap=True)
        cv.rect(x - 2, top, x + w + 1, top + 1, color, wrap=True)  # roof lip
    if rim:
        cv.line((x, top + 2), (x, base - 1), rim, wrap=True)
    if windows:
        for wy in range(top + 6, base - 8, 9):
            if rng.random() < 0.35:
                cv.rect(x + w // 2 - 1, wy, x + w // 2, wy + 2, windows, wrap=True)


def far():
    cv = Canvas(SCENE_W, SKY_H, PALETTE)
    rng = random.Random(11)
    # Low hills / castle wall base.
    for x in range(SCENE_W):
        h = 18 + 5 * math.sin(x / 23) + 3 * math.sin(x / 7 + 1)
        cv.line((x, SKY_H - h), (x, SKY_H - 1), "f")
    # A distant castle cluster and scattered towers.
    for x, w, h, broken in ((30, 10, 70, False), (44, 14, 52, True), (62, 8, 84, False), (74, 12, 46, False),
                            (140, 9, 58, True), (190, 12, 64, False), (206, 8, 40, True),
                            (262, 10, 50, False), (290, 7, 72, True)):
        tower(cv, x, w, h, "f", rim="F", broken=broken, rng=rng, windows="w")
    # Crenellated wall linking the main castle.
    cv.rect(28, SKY_H - 36, 90, SKY_H - 1, "f")
    for x in range(28, 90, 4):
        cv.rect(x, SKY_H - 39, x + 1, SKY_H - 36, "f")
    return cv.image()


def dead_tree(cv, x, rng, key="t", hmin=30, hmax=46):
    base = cv.h
    h = rng.randint(hmin, hmax)
    cv.line((x, base), (x, base - h), key, width=2, wrap=True)

    def branch(px, py, angle, length, depth):
        if depth == 0 or length < 3:
            return
        ex = px + math.cos(angle) * length
        ey = py - math.sin(angle) * length
        cv.line((px, py), (ex, ey), key, wrap=True)
        branch(ex, ey, angle + rng.uniform(0.3, 0.7), length * 0.65, depth - 1)
        branch(ex, ey, angle - rng.uniform(0.3, 0.7), length * 0.6, depth - 1)

    branch(x, base - h, math.pi / 2, 10, 4)
    branch(x, base - h * 0.6, math.pi / 2 + 0.8, 9, 3)
    branch(x, base - h * 0.7, math.pi / 2 - 0.9, 8, 3)


def arch(cv, x, w, h):
    base = cv.h
    pillar = 6
    for px in (x, x + w - pillar):
        cv.rect(px, base - h, px + pillar - 1, base - 1, "d", wrap=True)
        cv.line((px, base - h), (px, base - 1), "D", wrap=True)
    # Semicircular arch top with a chunk missing from the crown.
    cx, r = x + w / 2, w / 2
    for i in range(w):
        xx = x + i
        dy = math.sqrt(max(r * r - (xx + 0.5 - cx) ** 2, 0))
        y_in = base - h - dy * 0.6
        notch = 3 if w * 0.55 <= i < w * 0.7 else 0
        cv.line((xx, y_in - 5 + notch), (xx, y_in), "d", wrap=True)
        cv.set(xx, y_in - 5 + notch, "D", wrap=True)


def mid():
    cv = Canvas(SCENE_W, SKY_H, PALETTE)
    rng = random.Random(5)
    arch(cv, 20, 40, 34)
    tower(cv, 110, 9, 30, "d", rim="D", broken=True, rng=rng)
    tower(cv, 122, 6, 18, "d", rim="D", broken=True, rng=rng)
    arch(cv, 200, 34, 28)
    tower(cv, 275, 8, 40, "d", rim="D", broken=True, rng=rng)
    for x in (80, 160, 250, 310):
        dead_tree(cv, x, rng)
    # Rubble line along the bottom.
    for x in range(SCENE_W):
        h = 3 + int(2 * math.sin(x / 5) + 2 * math.sin(x / 13 + 2))
        cv.line((x, SKY_H - max(h, 1)), (x, SKY_H - 1), "d")
    return cv.image()


def fog(palette=PALETTE, alpha=70, density=0.8):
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


def ground():
    cv = Canvas(GROUND_TILE_W, GROUND_H, PALETTE)
    rng = random.Random(8)
    # Dirt with dithered darkening toward the bottom.
    for y in range(GROUND_H):
        for x in range(GROUND_TILE_W):
            cv.set(x, y, "E" if dither(x, y, y / GROUND_H * 0.9) else "e")
    # Cobblestone road edge (two rows of stones).
    x = 0
    while x < GROUND_TILE_W:
        w = rng.randint(6, 10)
        cv.rect(x, 0, x + w - 2, 4, "s", wrap=True)
        cv.rect(x, 0, x + w - 2, 0, "S", wrap=True)
        cv.rect(x + w - 1, 0, x + w - 1, 4, "x", wrap=True)
        x += w
    cv.rect(0, 5, GROUND_TILE_W - 1, 5, "x")
    x = 3
    while x < GROUND_TILE_W + 3:
        w = rng.randint(5, 9)
        cv.rect(x, 6, x + w - 2, 9, "s", wrap=True)
        cv.rect(x, 6, x + w - 2, 6, "S", wrap=True)
        cv.rect(x + w - 1, 6, x + w - 1, 9, "x", wrap=True)
        x += w
    cv.rect(0, 10, GROUND_TILE_W - 1, 10, "x")
    # Pebbles and dead grass.
    for _ in range(14):
        cv.set(rng.randrange(GROUND_TILE_W), rng.randrange(13, GROUND_H), "p")
    for gx in (9, 37, 52):
        for i, dx in enumerate((-1, 0, 1)):
            cv.line((gx + dx, 0), (gx + dx * 2, -2 - (i == 1)), "r")
    return cv.image()


def keep():
    """The Ashen Keep: ruined castle at dusk, the first biome."""
    return {"sky": sky(), "far": far(), "mid": mid(), "fog": fog(), "ground": ground()}


def periodic(x, k, phase=0.0):
    """sin with k whole waves across the scene, so layers tile seamlessly."""
    return math.sin(2 * math.pi * k * x / SCENE_W + phase)


def scene(layers, hero_x=40):
    """Composites a biome roughly as the game shows it (with the hero), 240 art px wide."""
    root = Path(__file__).resolve().parents[2]
    img = Image.new("RGBA", (240, SKY_H + GROUND_H), (0, 0, 0, 255))
    for name in ("sky", "far", "mid"):
        img.alpha_composite(layers[name].crop((0, 0, 240, SKY_H)), (0, 0))
    for x in range(0, 240, GROUND_TILE_W):
        img.alpha_composite(layers["ground"], (x, SKY_H))
    # The hero in the colors PixelLab drew him (the game recolors him by look).
    hero_dir = root / "assets" / "sprites" / "hero"
    slots = json.load(open(hero_dir / "hero_palette.json"))["slots"]
    hero = Image.open(hero_dir / "hero.png").convert("RGBA").crop((0, 0, 64, 64))
    px = hero.load()
    for y in range(64):
        for x in range(64):
            if px[x, y][3]:
                px[x, y] = tuple(int(slots[px[x, y][0] // 4 - 1][0][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    held = Image.open(hero_dir / "held" / "weapon_2.png").convert("RGBA").crop((0, 0, 64, 64))
    hero.alpha_composite(held)
    img.alpha_composite(hero, (hero_x, SKY_H - 60 + 2))
    ghoul = Image.open(root / "assets" / "sprites" / "enemies" / "ghoul_walk.png").convert("RGBA").crop((0, 0, 64, 64))
    img.alpha_composite(ghoul, (160, SKY_H - 60 + 2))
    img.alpha_composite(layers["fog"].crop((0, 0, 240, 30)), (0, SKY_H - 22))
    return img


def main():
    import biomes  # biomes.py uses the helpers above

    root = Path(__file__).resolve().parents[2]
    out_root = root / "assets" / "sprites" / "world"
    made = {"keep": keep()}
    for biome_id, make in biomes.BIOMES.items():
        made[biome_id] = make()
    for biome_id, layers in made.items():
        out = out_root / biome_id
        out.mkdir(parents=True, exist_ok=True)
        for name, img in layers.items():
            img.save(out / f"{name}.png")
    print("wrote", len(made), "biomes to", out_root)

    if "--preview" in sys.argv:
        # One scene per biome, stacked, at 2x.
        shots = [scene(layers) for layers in made.values()]
        w, h = shots[0].size
        sheet = Image.new("RGBA", (w * 2, h * ((len(shots) + 1) // 2)), (0, 0, 0, 255))
        for i, shot in enumerate(shots):
            sheet.alpha_composite(shot, ((i % 2) * w, (i // 2) * h))
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out_root / "preview.png"
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
