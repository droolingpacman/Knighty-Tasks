"""Builds the 18 rank crests from PixelLab's images (images.json, through pixellab.py).

Run from the project root:
    python3 tools/art/crests.py [--preview out.png]

Writes assets/sprites/icons/crests/<rank>.png, 32x32 each, centered on their frame so they line up
in the top bar and down the Promotion page. File order follows Promotion.RANKS.
"""

import json
import sys
from pathlib import Path

from PIL import Image

from pixel import preview

HERE = Path(__file__).resolve().parent
RAW = HERE / "pixellab"
SIZE = 32


def centered(folder, name):
    im = Image.open(RAW / folder / f"{name}.png").convert("RGBA")
    # Hard edges only: a pixel is there or it isn't.
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    drawn = im.crop(im.getbbox())
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(drawn, ((SIZE - drawn.width) // 2, (SIZE - drawn.height) // 2))
    return out


def main():
    names = json.load(open(HERE / "images.json"))["crests"]["images"]
    out = HERE.parents[1] / "assets" / "sprites" / "icons" / "crests"
    out.mkdir(parents=True, exist_ok=True)
    images = [centered("crests", n) for n in names]
    for n, im in zip(names, images):
        im.save(out / f"{n}.png")
    print("wrote", ", ".join(names), "to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([images[:9], images[9:]], path, scale=4)
        print("wrote", path)


if __name__ == "__main__":
    main()
