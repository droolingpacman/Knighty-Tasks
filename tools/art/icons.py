"""Builds the resource icons (32x32) earned from each task category.

Run from the project root:
    python3 tools/art/icons.py [--preview out.png]

Writes to assets/sprites/icons/:
    heart.png    Care      (pets, family)
    ingot.png    Chores (iron ingots, used to enhance gear)
    coin.png     Gold coins dropped by enemies
    exp.png      EXP orbs dropped by enemies (a violet glow, like the EXP bar)
    scroll.png   Work / productivity
    crystal.png  Health
    star.png     Personal

All are PixelLab's drawings (images.json "resources"), centered and with hard edges.
"""

import sys
from pathlib import Path

from PIL import Image

from gear_icons import RAW, centered
from pixel import preview

NAMES = ("heart", "ingot", "scroll", "crystal", "star", "coin", "exp")


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons"
    out.mkdir(parents=True, exist_ok=True)
    icons = [centered(Image.open(RAW / "resources" / f"{name}.png").convert("RGBA")) for name in NAMES]
    for name, img in zip(NAMES, icons):
        img.save(out / f"{name}.png")
    print("wrote", ", ".join(NAMES), "to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([icons], path, scale=8)
        print("wrote", path)


if __name__ == "__main__":
    main()
