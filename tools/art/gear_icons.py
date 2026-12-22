"""Builds an icon for every gear slot x grade (32x32).

Run from the project root:
    python3 tools/art/gear_icons.py [--preview out.png]

Writes assets/sprites/icons/gear/<slot>_<grade>.png for slot in
weapon/armor/ring/amulet and grade 0 (Rusted) .. 8 (Primordial).

Weapons, rings and amulets are PixelLab's images (images.json "gear", through
pixellab.py). Armor is still drawn here, until each grade's armor is drawn on
the knight; its colors mirror HeroLook.ARMOR_BY_GRADE in
scripts/systems/hero_look.gd, so keep the two in sync.
"""

import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, preview

SIZE = 32
RAW = Path(__file__).resolve().parent / "pixellab" / "gear"

# Mirrors HeroLook.ARMOR_BY_GRADE: base, highlight, shadow.
ARMOR = [
    ("#5a4a3a", "#7a6a5a", "#3a3028"),
    ("#6b7480", "#a3adba", "#454b55"),
    ("#7a8aa0", "#b8c8e0", "#4a5870"),
    ("#6a5a8a", "#a898c8", "#433660"),
    ("#a07a3a", "#e0c070", "#6a4e20"),
    ("#3a2030", "#8a3040", "#200e18"),
    ("#c8b880", "#f4ecc8", "#8a7a48"),
    ("#1e2a30", "#3a8a80", "#0e1418"),
    ("#6a2a60", "#e070c8", "#3a1034"),
]


def drawn_icon(slot, grade):
    """PixelLab's icon with hard edges, centered on its frame."""
    im = Image.open(RAW / f"{slot}_{grade}.png").convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    drawn = im.crop(im.getbbox())
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(drawn, ((SIZE - drawn.width) // 2, (SIZE - drawn.height) // 2))
    return out


def armor_icon(grade):
    base, light, dark = ARMOR[grade]
    cv = Canvas(SIZE, SIZE, {"k": "#1c1d24", "K": "#2f3240", "j": "#141519", "g": "#7a1717",
                             "m": base, "n": light, "d": dark, "b": "#4a3222", "y": "#a08040"})
    # Long coat seen from the front: shoulders, flared skirt, open front.
    cv.polygon([(9, 7), (23, 7), (25, 18), (27, 29), (5, 29), (7, 18)], "k")
    cv.line((16, 9), (16, 29), "j")                     # front opening
    cv.polygon([(13, 5), (19, 5), (17, 10), (15, 10)], "K")  # collar
    cv.rect(8, 17, 24, 18, "b")                         # belt
    cv.set(16, 17, "y"); cv.set(16, 18, "y")
    for x in range(5, 28):                              # lining at the hem
        cv.set(x, 29, "g")
    for side in (0, 1):                                 # shoulder plates
        x = 4 if side == 0 else 21
        if grade >= 3:
            cv.polygon([(x, 9), (x + 3, 5), (x + 7, 6), (x + 7, 11), (x, 12)], "m")
            cv.line((x + 1, 8), (x + 4, 6), "n")
            cv.line((x, 12), (x + 7, 11), "d")
            cv.set(x + 3 + side, 4, "n")
        else:
            cv.rect(x, 7, x + 6, 10, "m")
            cv.line((x + 1, 7), (x + 5, 7), "n")
            cv.line((x, 10), (x + 6, 10), "d")
    if grade >= 1:                                      # trim gets fancier with grade
        cv.line((15, 11), (15, 16), "m")
        cv.line((17, 11), (17, 16), "m")
    if grade >= 4:
        cv.line((6, 27), (26, 27), "n")
    if grade >= 6:                                      # crested late-game plate
        for x in (7, 24):
            cv.line((x, 6), (x, 1), "n")
        cv.polygon([(13, 11), (19, 11), (16, 16)], "m")  # chest emblem
        cv.set(16, 12, "n")
    cv.outline()
    return cv.image()


SLOTS = ("weapon", "armor", "ring", "amulet")
GRADES = len(ARMOR)


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "gear"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for slot in SLOTS:
        row = []
        for grade in range(GRADES):
            img = armor_icon(grade) if slot == "armor" else drawn_icon(slot, grade)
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
