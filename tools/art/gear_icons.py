"""Builds an icon for every gear slot x grade (32x32).

Run from the project root:
    python3 tools/art/gear_icons.py [--preview out.png]

Writes assets/sprites/icons/gear/<slot>_<grade>.png for slot in
weapon/armor/ring/amulet and grade 0 (Rusted) .. 8 (Primordial).

All are PixelLab's images (images.json, through pixellab.py). The weapons are the shapes he holds, drawn
big and shaded (weapons.py); the armor on him is a drawing of its own (armor.py) that must match its icon.
"""

import sys
from pathlib import Path

from PIL import Image

from pixel import preview

SIZE = 32
RAW = Path(__file__).resolve().parent / "pixellab"

GRADES = 9


def drawn_icon(slot, grade):
    """PixelLab's icon with hard edges, centered on its frame."""
    if slot == "weapon":
        x, y = grade % 4 * SIZE, grade // 4 * SIZE
        im = Image.open(RAW / "weapons" / "shaded.png").convert("RGBA").crop((x, y, x + SIZE, y + SIZE))
    else:
        im = Image.open(RAW / "gear" / f"{slot}_{grade}.png").convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    drawn = im.crop(im.getbbox())
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(drawn, ((SIZE - drawn.width) // 2, (SIZE - drawn.height) // 2))
    return out


SLOTS = ("weapon", "armor", "ring", "amulet")


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "gear"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for slot in SLOTS:
        row = []
        for grade in range(GRADES):
            img = drawn_icon(slot, grade)
            img.save(out / f"{slot}_{grade}.png")
            row.append(img)
        rows.append(row)
    print("wrote", sum(len(r) for r in rows), "gear icons to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview(rows, path, scale=6)
        print("wrote", path)


if __name__ == "__main__":
    main()
