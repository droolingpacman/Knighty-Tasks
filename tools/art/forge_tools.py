"""What forge.py runs: drawing the pieces, boards of them beside the library, and the measuring. Usage in forge.py."""

from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw

from forge import HERE, MATERIALS, OUT, ROOT, Piece, ball, box
from forge_pieces import DRAWN, FRAMES, PIECES
from pixel import sheet

# The art each kind of piece has to stand beside: what's in the game, or its drawing where the game's is in layers.
LIBRARY = {
    "icons": ["assets/sprites/icons/*.png", "assets/sprites/icons/nav/*.png", "assets/sprites/icons/crests/*.png",
        "assets/sprites/icons/gear/a*.png", "assets/sprites/icons/gear/ring*.png"],
    "props": ["tools/art/pixellab/camp/*.png", "tools/art/pixellab/chest/*.png"],
    "creatures": ["tools/art/pixellab/enemies/*.png", "tools/art/pixellab/trials/*.png"],
    "crests": ["assets/sprites/icons/crests/*.png"],
    "lands": [],  # Whole scenes: nothing to measure them by, so they're held beside docs/screenshots/biomes.png by eye.
}
SMALLEST = {"icons": 32, "crests": 32, "props": 32, "creatures": 48}  # Smaller pictures are another kind of drawing.
BACK = (42, 37, 48, 255)
# What docs/FORGE.md shows: the pieces of each row, and where they stand.
SHOWN = (
    (("sharpen", "iron_hide", "plunder", "keen_eye", "focus", "butcher"), 42),
    (("quick_mind", "tenacity", "mastery", "arcana", "fortune", "rhythm"), 82),
    (("anvil", "chop", "crates", "cozy_tent"), 154),
    (("rack", "sign", "spit", "dummy"), 234),
    (("stove", "cauldron", "gravestone", "gravestone_pale", "lantern"), 306),
    (("well", "map_table", "cat_bed", "banner"), 378),
    (("antlered", "rimeguard", "chain_hook", "frost_nova", "thunder_maul"), 418),
    (("coast",), 600),
)
FINISHED = {"sign": HERE / "pixellab/candidates/forged/sign_101.png"}  # Shown there as PixelLab finished it, the user's pick.


def drawn(job):
    name, frame = job
    piece = PIECES[name](frame) if name in FRAMES else PIECES[name]()
    return (name, DRAWN[name], piece) if name in DRAWN else (name, piece.kind, piece.draw())


def draw_all(names):
    """name -> its kind and its frames, one if it doesn't move."""
    out = {}
    with ProcessPoolExecutor() as pool:
        for name, kind, im in pool.map(drawn, [(n, i) for n in names for i in range(FRAMES.get(n, 1))]):
            out.setdefault(name, (kind, []))[1].append(im)
    return out


@lru_cache
def library(kind):
    found = []
    for pattern in LIBRARY[kind]:
        for f in sorted(ROOT.glob(pattern)):
            im = Image.open(f).convert("RGBA")
            if min(im.size) >= SMALLEST[kind] and im.width < im.height * 3 and im.getchannel("A").getextrema()[0] == 0:
                found.append((f.stem, im))
    return found


# --- Measuring ------------------------------------------------------------------------------------------------------

# name -> what it says when a piece is below, and above, what nearly all of the library keeps to.
MEASURES = {
    "outline": ("the outline isn't dark all the way round", ""),
    "darks": ("too few deep shades: it will look washed out", "mostly black: its shape will drown"),
    "middle": ("dark overall", "pale overall: darken the materials (tone=-0.1)"),
    "lights": ("no bright spot: give one part a glossier or lighter material", "too much of it is at full brightness"),
    "contrast": ("flat: the shades are too close together", "harsh: the shades are too far apart"),
    "busy": ("plain: big bare areas, add a seam, a rivet, a crack", "noisy: too many small bits of color, simplify"),
    "lone": ("", "stray single pixels"),
    "color": ("grey", "gaudy"),
    "fills": ("small in its frame", ""),
}


def measure(im):
    a = np.array(im).astype(float)
    solid = a[..., 3] > 200  # A crest's halo isn't part of it.
    rgb = a[..., :3]
    light = rgb @ [0.299, 0.587, 0.114]
    pad = np.pad(solid, 1)
    inner = solid & pad[2:, 1:-1] & pad[:-2, 1:-1] & pad[1:-1, 2:] & pad[1:-1, :-2]
    rim = solid & ~inner
    lit = light[inner]
    across = [(np.abs(rgb - np.roll(rgb, 1, axis)).sum(2) > 48)[inner & np.roll(inner, 1, axis)] for axis in (0, 1)]
    unlike = np.min([np.abs(rgb - np.roll(rgb, s, axis)).sum(2) for axis in (0, 1) for s in (1, -1)], 0)
    ys, xs = np.nonzero(solid)
    return {
        "outline": (light[rim] < 45).mean(),
        "darks": (lit < 40).mean(),
        "middle": np.median(lit),
        "lights": (lit > 190).mean(),
        "contrast": lit.std(),
        "busy": np.concatenate(across).mean(),
        "lone": (unlike[inner] > 90).mean(),
        "color": (rgb.max(2) - rgb.min(2))[inner].mean(),
        "fills": max(np.ptp(xs) + 1, np.ptp(ys) + 1) / max(solid.shape),
    }


@lru_cache
def ranges(kind):
    """What nine in ten of the library's pieces keep to."""
    rows = [measure(im) for _, im in library(kind)]
    return {k: np.percentile([r[k] for r in rows], [5, 95]) for k in MEASURES}


def verdicts(im, kind):
    limits, got = ranges(kind), measure(im)
    out = []
    for name, (low, high) in MEASURES.items():
        lo, hi = limits[name]
        said = low if got[name] < lo - 1e-9 else high if got[name] > hi + 1e-9 else ""
        if said:
            out.append(f"{name} {got[name]:.2f}, the library {lo:.2f} to {hi:.2f}: {said}")
    return out


def check(names):
    """One fault is common in the library itself (two in three have at most one); three or more is rare."""
    names = names or list(PIECES)
    ours = draw_all([n for n in names if n in PIECES])
    for name in names:
        kind, frames = ours[name] if name in ours else ("icons", [Image.open(name).convert("RGBA")])
        if not LIBRARY[kind]:
            print(f"{name}: judge it by eye, there's nothing to measure it by")
            continue
        said = verdicts(frames[0], kind)
        print(f"{name}: " + ("fits" if len(said) < 2 else "off" if len(said) > 2 else "look again") + "".join(f"\n    {s}" for s in said))


# --- Boards ---------------------------------------------------------------------------------------------------------

def grid(images, columns, cell):
    w, h = cell
    out = Image.new("RGBA", (columns * (w + 2), -(-len(images) // columns) * (h + 2)), BACK)
    for i, im in enumerate(images):
        out.alpha_composite(im, (i % columns * (w + 2) + (w + 2 - im.width) // 2, i // columns * (h + 2) + h + 1 - im.height))
    return out


def show(path, names):
    rows = {}  # Those that stand still by kind, and each that moves on its own.
    for name, (kind, frames) in draw_all(names or list(PIECES)).items():
        rows.setdefault(name if len(frames) > 1 else kind, []).extend(frames)
    sheets = []
    for images in rows.values():
        cell = [max(im.size[i] for im in images) for i in (0, 1)]
        sheets.append(grid(images, min(len(images), max(1, 264 // cell[0])), cell))
    out = Image.new("RGBA", (max(s.width for s in sheets), sum(s.height for s in sheets)), BACK)
    y = 0
    for s in sheets:
        out.paste(s, (0, y))
        y += s.height
    out.resize((out.width * 5, out.height * 5), Image.NEAREST).save(path)


def board(path, names, seed=1):
    """The pieces shuffled in with as many of the library's again and more, so an odd one out shows. Prints which are whose."""
    ours = draw_all(names or list(PIECES))
    kinds = [kind for kind, _ in ours.values()]
    kind = max(set(kinds), key=kinds.count)
    chance = np.random.default_rng(seed)
    most = 1.5 * max(max(frames[0].size) for _, frames in ours.values())
    theirs = [t for t in library(kind) if max(t[1].size) <= most]  # A great oak would dwarf the rest.
    some = chance.choice(len(theirs), min(len(theirs), max(12, len(ours))), replace=False)
    mixed = [(name, frames[0]) for name, (_, frames) in ours.items()] + [theirs[i] for i in some]
    mixed = [mixed[i] for i in chance.permutation(len(mixed))]
    cell = [max(im.size[i] for _, im in mixed) for i in (0, 1)]
    columns = max(1, min(len(mixed), 280 // cell[0]))
    sheet = grid([im for _, im in mixed], columns, cell)
    big, small = 5, 2
    out = Image.new("RGBA", (sheet.width * big, sheet.height * (big + small) + 8), BACK)
    out.paste(sheet.resize((sheet.width * big, sheet.height * big), Image.NEAREST))
    out.paste(sheet.resize((sheet.width * small, sheet.height * small), Image.NEAREST), (0, sheet.height * big + 8))
    out.save(path)
    print("forged, counting along the rows from 1:", ", ".join(f"{i + 1} {name}" for i, (name, _) in enumerate(mixed) if name in ours))


def changed(names):
    """(name, as it was last kept in forged/, as the code draws it now) for each piece that no longer looks the same."""
    kept = {n: Image.open(OUT / f"{n}.png").convert("RGBA") for n in names or PIECES if n not in FRAMES and (OUT / f"{n}.png").exists()}
    now = {n: frames[0] for n, (_, frames) in draw_all(list(kept)).items()}
    return [(n, kept[n], now[n]) for n in kept if not np.array_equal(np.array(now[n]), np.array(kept[n]))]


def before(path, names):
    """Each changed piece as it was last kept, and under it what the code draws now."""
    found = changed(names)
    if not found:
        print("nothing has changed")
        return
    cell = [max(im.size[i] for _, *both in found for im in both) for i in (0, 1)]
    out = grid([was for _, was, _ in found] + [now for _, _, now in found], len(found), cell)
    out.resize((out.width * 6, out.height * 6), Image.NEAREST).save(path)
    print("before above, now below:", ", ".join(name for name, *_ in found))


def screenshot():
    """The picture in docs/FORGE.md: some of the best, four times their size."""
    rows = {}
    for names, foot in SHOWN:
        for i, name in enumerate(names):
            rows[name] = ((i + 0.5) * 350 / len(names), foot)
    out = Image.new("RGBA", (350, SHOWN[-1][1] + 8), BACK)
    for name, (_, frames) in draw_all(list(rows)).items():
        im = Image.open(FINISHED[name]).convert("RGBA") if name in FINISHED else frames[0]
        im = im.crop(im.getbbox())
        out.alpha_composite(im, (int(rows[name][0]) - im.width // 2, rows[name][1] - im.height))
    out.resize((out.width * 4, out.height * 4), Image.NEAREST).convert("RGB").save(ROOT / "docs/screenshots/forge.png", optimize=True)


def pairs(path, names, seed=1):
    """Each changed piece as it was last kept beside what the code draws now, left or right by chance. Prints which is the new one."""
    chance, images, key = np.random.default_rng(seed), [], []
    for name, was, now in changed(names):
        new = int(chance.integers(2))
        images += [now, was] if new == 0 else [was, now]
        key.append(f"{len(key) + 1} {name}: {'AB'[new]}")
    if not images:
        print("nothing has changed")
        return
    cell = [max(im.size[i] for im in images) for i in (0, 1)]
    sheet = grid(images, 2 * max(1, min(len(key), 150 // cell[0])), cell)
    sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save(path)
    print("pairs A B along the rows; the new one is:", ", ".join(key))


def choice(path, seed, rows):
    """Versions of one thing side by side, lettered and shuffled, a row for each "NAME,NAME,..." and each also at 2x. Prints the key.
    Another seed shuffles the versions and the rows again, for a second reviewer."""
    chance = np.random.default_rng(seed)
    rows = [rows[i].split(",") for i in chance.permutation(len(rows))]
    ours = {name: frames[0] for name, (_, frames) in draw_all([n for row in rows for n in row]).items()}
    side = max(max(im.size) for im in ours.values())
    w, h = side * 7 + 12, side * 5 + 36
    out = Image.new("RGBA", (w * max(map(len, rows)), h * len(rows)), BACK)
    pen = ImageDraw.Draw(out)
    for j, row in enumerate(rows):
        row = [row[i] for i in chance.permutation(len(row))]
        for i, name in enumerate(row):
            im = ours[name]
            for scale, x in ((5, 0), (2, side * 5)):
                out.alpha_composite(im.resize((im.width * scale, im.height * scale), Image.NEAREST), (i * w + x, j * h + (side * 5 - im.height * scale)))
            pen.text((i * w + side * 5 // 2, h * (j + 1) - 18), f"{j + 1}{'ABCDEFGH'[i]}", "white", anchor="mm", font_size=22)
        print(f"row {j + 1}:", ", ".join(f"{'ABCDEFGH'[i]} {name}" for i, name in enumerate(row)))
    out.save(path)


def materials(path):
    tiles = []
    for name in MATERIALS:
        p = Piece((48, 24), fit=46, yaw=-25, pitch=18)
        p.add(ball(6).at(-9, 0, 0), name).add(box(11, 11, 11, 0.5).at(7, 0, 6), name)
        tiles.append(p.draw())
    sheet = grid(tiles, 5, (48, 24))
    sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save(path)
    names = list(MATERIALS)
    print("\n".join("  ".join(names[i:i + 5]) for i in range(0, len(names), 5)))


def main(args):
    if args[:1] == ["--show"]:
        show(args[1], args[2:])
    elif args[:1] == ["--board"]:
        board(args[1], args[2:])
    elif args[:1] == ["--pairs"]:
        pairs(args[1], args[2:])
    elif args[:1] == ["--choice"]:
        choice(args[1], int(args[2]), args[3:])
    elif args[:1] == ["--before"]:
        before(args[1], args[2:])
    elif args[:1] == ["--screenshot"]:
        screenshot()
    elif args[:1] == ["--check"]:
        check(args[1:])
    elif args[:1] == ["--materials"]:
        materials(args[1])
    else:
        OUT.mkdir(exist_ok=True)
        for name, (_, frames) in draw_all(args or list(PIECES)).items():
            sheet(frames).save(OUT / f"{name}.png")
            print("drew", (OUT / f"{name}.png").relative_to(ROOT))
