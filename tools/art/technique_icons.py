"""Builds the icons of the Training drills, the Techniques and their Forms from PixelLab's images (images.json, through
pixellab.py).

Run from the project root:
    python3 tools/art/technique_icons.py [--preview out.png]

Writes assets/sprites/icons/training/<drill>.png and techniques/<id>.png, 32x32 each, centered on their frame. File names
follow Training.DRILLS, Techniques.LIST and Forms.LIST. The game frames them itself, in their path's color.
"""

import json
import sys

from crests import HERE, centered
from pixel import preview

FOLDERS = ("training", "techniques")


def main():
    spec = json.load(open(HERE / "images.json"))
    rows = []
    for folder in FOLDERS:
        out = HERE.parents[1] / "assets" / "sprites" / "icons" / folder
        out.mkdir(parents=True, exist_ok=True)
        names = list(spec[folder]["images"])
        images = [centered(folder, n) for n in names]
        for n, im in zip(names, images):
            im.save(out / f"{n}.png")
        rows += [images[i:i + 12] for i in range(0, len(images), 12)]
        print("wrote", len(names), "icons to", out)
    if "--preview" in sys.argv:
        path = sys.argv[sys.argv.index("--preview") + 1]
        preview(rows, path, scale=4)
        print("wrote", path)


if __name__ == "__main__":
    main()
