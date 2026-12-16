"""Draws an icon for every gear slot x grade (32x32).

Run from the project root:
    python3 tools/art/gear_icons.py [--preview out.png]

Writes assets/sprites/icons/gear/<slot>_<grade>.png for slot in
weapon/armor/ring/amulet and grade 0 (Common) .. 5 (Mythic).

Weapons reuse the exact blade painters from hero.py, so the icon matches
the sword the knight swings. Colors per grade mirror HeroLook in
scripts/systems/hero_look.gd; keep the two in sync.
"""

import sys
from pathlib import Path

from PIL import Image

import hero
from pixel import Canvas, preview

SIZE = 32

# Mirrors HeroLook.BLADE_BY_GRADE: blade core, glow, glint.
BLADE = [
    ("#8a7a6a", "#6a5a4a", "#b0a090"),
    ("#a3adba", "#c8d0da", "#ffffff"),
    ("#b4bdc9", "#4f9fe0", "#c8e8ff"),
    ("#c0b8d8", "#a95fe0", "#efd8ff"),
    ("#e8d8b0", "#f0a040", "#fff0c0"),
    ("#2a1830", "#e03a3a", "#ffc0c0"),
    ("#f4efe0", "#f0dc8c", "#ffffff"),
    ("#1a2228", "#2fd6b0", "#c8fff0"),
    ("#fff0fa", "#ff5ad2", "#ffffff"),
]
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
# Ring/amulet metal (base, light, dark) and gem (base, light) per grade.
METAL = [
    ("#9a6a40", "#c8946a", "#6a4424"),  # copper
    ("#a8b0b8", "#e0e6ec", "#6a7078"),  # silver
    ("#8a98b0", "#c8d4e8", "#556078"),  # steel
    ("#4a4458", "#7a7090", "#2a2636"),  # blackened iron
    ("#d0a040", "#ffe080", "#8a6420"),  # gold
    ("#2a1a24", "#5a3048", "#140a10"),  # void
    ("#e8e0c8", "#ffffff", "#a89a70"),  # white gold
    ("#1e2a30", "#3a6a68", "#0e1418"),  # eclipse iron
    ("#6a2a60", "#e070c8", "#3a1034"),  # primordial
]
GEM = [
    None,
    ("#4aa84a", "#a0f0a0"),
    ("#3a7ae0", "#a8d0ff"),
    ("#9a40d0", "#e0a8ff"),
    ("#f08a20", "#ffe0a0"),
    ("#e02a3a", "#ffb0b8"),
    ("#f0dc8c", "#fff8d8"),
    ("#2fd6b0", "#c8fff0"),
    ("#ff5ad2", "#ffd0f4"),
]


def weapon_icon(grade):
    """Paints the hero's blade for `grade` pointing up-right, then fits it in 32x32."""
    cv = Canvas(64, 64, dict(hero.PALETTE))
    core, glow, glint = BLADE[grade]
    cv.palette.update({"M": core, "c": glow, "C": glint})
    # A fake pose that puts the hand at (8, 52) with the blade at 45 degrees.
    pose = {"bob": 0, "lean": 0, "elbow": (-24, 21), "hand": (0, 0), "angle": 45}
    hero.paint_weapon(hero.WEAPONS[grade])(cv, pose)
    cv.outline(skip=("c", "C"))
    img = cv.image()
    box = img.getbbox()
    crop = img.crop(box)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.alpha_composite(crop, ((SIZE - crop.width) // 2, (SIZE - crop.height) // 2))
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


def ring_icon(grade):
    base, light, dark = METAL[grade]
    cv = Canvas(SIZE, SIZE, {"m": base, "n": light, "d": dark,
                             "g": GEM[grade][0] if GEM[grade] else base,
                             "G": GEM[grade][1] if GEM[grade] else light})
    for y in range(SIZE):
        for x in range(SIZE):
            r = ((x + 0.5 - 16) ** 2 + ((y + 0.5 - 19) * 1.15) ** 2) ** 0.5
            if 7.5 <= r <= 11:
                cv.set(x, y, "n" if x + y < 30 else ("d" if x + y > 38 else "m"))
    if GEM[grade]:
        cv.polygon([(12, 9), (16, 4), (20, 9), (16, 13)], "g")  # gem setting on top
        cv.line((14, 8), (16, 6), "G")
    else:
        cv.rect(13, 7, 19, 9, "m")
        cv.line((13, 7), (18, 7), "n")
    cv.outline()
    return cv.image()


def amulet_icon(grade):
    base, light, dark = METAL[grade]
    cv = Canvas(SIZE, SIZE, {"m": base, "n": light, "d": dark, "c": "#6a6a70",
                             "g": GEM[grade][0] if GEM[grade] else "#d8d0b8",
                             "G": GEM[grade][1] if GEM[grade] else "#f4eedc"})
    for i in range(0, 13, 2):                                   # chain
        cv.set(6 + i, 4 + i, "c")
        cv.set(26 - i, 4 + i, "c")
    if grade == 0:                                              # bone charm
        cv.polygon([(13, 16), (19, 16), (18, 27), (14, 27)], "g")
        cv.line((14, 17), (14, 25), "G")
        cv.rect(12, 15, 20, 16, "c")
    else:
        cv.polygon([(16, 14), (24, 21), (16, 30), (8, 21)], "m")   # setting
        cv.line((9, 21), (16, 14), "n")
        cv.line((16, 30), (24, 21), "d")
        cv.polygon([(16, 17), (21, 21), (16, 26), (11, 21)], "g")  # gem
        cv.line((13, 20), (16, 18), "G")
    cv.outline()
    return cv.image()


PAINTERS = {"weapon": weapon_icon, "armor": armor_icon, "ring": ring_icon, "amulet": amulet_icon}


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "gear"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for slot, painter in PAINTERS.items():
        row = []
        for grade in range(len(BLADE)):
            img = painter(grade)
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
