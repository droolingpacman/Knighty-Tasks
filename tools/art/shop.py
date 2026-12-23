"""Builds the Shop's art from PixelLab's images (images.json, through pixellab.py).

Run from the project root:
    python3 tools/art/shop.py [--preview out.png] [--outfits out.png]

Writes to assets/sprites/shop/:
    vesper.png   the shopkeeper, 96x96 frames in two rows: idle (16: breathing, a blink, the lantern's
                 flame) and happy (8: she smiles, eyes closed; the last frames hold)
    vesper_<outfit>.png  the same sheet for each of her outfits in images.json (docs/VESPER.md)
    shelves.png  the shop's back wall, dimmed so she stands out in front of it; tiles sideways
    counter.png  the counter's edge along the bottom of the scene, drawn here; tiles sideways

--outfits draws a sheet to compare her outfits with the original, and prints how much her face changed.
"""

import colorsys
import json
import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, hex_rgba, sheet

HERE = Path(__file__).resolve().parent
RAW = HERE / "pixellab"
FACE = (38, 26, 59, 43)         # her eyes, nose and mouth in the portrait: the part no outfit may change
LANTERN = (36, 66, 64, 96)      # where her lantern is, whose light stays warm
AMBER = 30 / 360                # the hue of its flame
ROWS = {"idle": 16, "happy": 8}
NIGHT = hex_rgba("#0d0f14")     # what the wall fades toward (the palette's void)
DIM = 0.52                      # how far it fades
GREY = 0.35                     # how much of its color it loses
WOOD = {"w": "#4a2f22", "W": "#6e4a33", "v": "#2e1d17", "y": "#c9a24a", "Y": "#7d6430"}


def outfits():
    return list(json.loads((HERE / "images.json").read_text())["vesper"]["outfits"])


def cleaned(im, portrait):
    """An outfit's frame without the reds PixelLab strews as it animates: in the lantern's flame they turn back to amber, and a speck
    where her portrait has no red nearby (from a holly berry, say) loses its color."""
    px, still = im.load(), portrait.load()

    def is_red(c):
        h, s, v = colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)
        return c[3] and s > .6 and v > .5 and (h < .055 or h > .95)

    for y in range(im.height):
        for x in range(im.width):
            if not is_red(px[x, y]):
                continue
            h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in px[x, y][:3]))
            if LANTERN[0] <= x < LANTERN[2] and LANTERN[1] <= y < LANTERN[3]:
                h, s = AMBER, s * .85
            elif any(is_red(still[i, j]) for i in range(max(0, x - 3), min(im.width, x + 4)) for j in range(max(0, y - 3), min(im.height, y + 4))):
                continue
            else:
                s, v = s * .2, v * .6
            px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)) + (px[x, y][3],)
    return im


def vesper(folder=RAW / "vesper"):
    """One row per animation. PixelLab's frame 0 is the still portrait, so the loops start at 1."""
    portrait = Image.open(folder / "portrait.png").convert("RGBA")
    fix = (lambda im: cleaned(im, portrait)) if folder != RAW / "vesper" else lambda im: im
    rows = [sheet([fix(Image.open(folder / name / ("%02d.png" % i)).convert("RGBA"))
                   for i in range(1, count + 1)]) for name, count in ROWS.items()]
    out = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows)))
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height
    return out


def compare(path):
    """Her original portrait and each outfit's side by side at 4x, then their animations' last frames below."""
    folders = [RAW / "vesper"] + [RAW / "vesper" / "outfits" / o for o in outfits()]
    out = Image.new("RGBA", (384 * len(folders), 768), hex_rgba("#3c3746"))
    master = Image.open(folders[0] / "portrait.png").convert("RGBA").crop(FACE)
    for i, folder in enumerate(folders):
        for y, name in ((0, "portrait.png"), (384, "happy/%02d.png" % ROWS["happy"])):
            if (folder / name).exists():
                im = Image.open(folder / name).convert("RGBA").resize((384, 384), Image.NEAREST)
                out.alpha_composite(im, (384 * i, y))
        face = Image.open(folder / "portrait.png").convert("RGBA").crop(FACE)
        moved = sum(max(abs(a - b) for a, b in zip(face.getpixel((x, y)), master.getpixel((x, y)))) > 24
                    for x in range(face.width) for y in range(face.height))
        print("%s: %d of %d face pixels changed" % (folder.name, moved, face.width * face.height))
    out.save(path)


def shelves():
    im = Image.open(RAW / "shop" / "shelves.png").convert("RGB")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            grey = sum(c) / 3
            px[x, y] = tuple(round((v + (grey - v) * GREY) * (1 - DIM) + n * DIM) for v, n in zip(c, NIGHT))
    return im


def counter():
    """A worn plank edge with a brass strip, 32x5."""
    cv = Canvas(32, 5, WOOD)
    cv.rect(0, 0, 31, 0, "O")
    cv.rect(0, 1, 31, 1, "W")
    cv.rect(0, 2, 31, 3, "w")
    cv.rect(0, 4, 31, 4, "v")
    for x in (5, 6, 14, 22, 23, 24):
        cv.set(x, 2, "v")
    for x in (3, 19):
        cv.set(x, 3, "y")
        cv.set(x + 1, 3, "Y")
    return cv.image()


def main():
    if "--outfits" in sys.argv:
        return compare(sys.argv[sys.argv.index("--outfits") + 1])
    out = HERE.parents[1] / "assets" / "sprites" / "shop"
    out.mkdir(parents=True, exist_ok=True)
    images = {"vesper": vesper(), "shelves": shelves(), "counter": counter()}
    for outfit in outfits():
        folder = RAW / "vesper" / "outfits" / outfit
        if all((folder / anim).is_dir() for anim in ROWS):
            images["vesper_" + outfit] = vesper(folder)
        else:
            print("skipped outfit", outfit, "(not animated yet)")
    for name, im in images.items():
        im.save(out / f"{name}.png")
    print("wrote", ", ".join(images), "to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        scene = images["shelves"].convert("RGBA").crop((0, 0, 240, 96))
        scene.alpha_composite(images["vesper"].crop((0, 0, 96, 96)), (0, 0))
        for x in range(0, 240, 32):
            scene.alpha_composite(images["counter"], (min(x, 208), 91))
        scene.resize((720, 288), Image.NEAREST).save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
