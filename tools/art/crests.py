"""Puts the 18 rank crests the forge drew (forge_crests.py) into the game.

Run from the project root:
    python3 tools/art/crests.py

Copies forged/crest_<rank>.png to assets/sprites/icons/crests/<rank>.png, 56x56 each with its halo. A crest's name is its
rank's in Promotion.RANKS. Each but the first also gets crests/parts/<rank>.png for the promotion screen: a row for its halo and one for each of
its parts, back to front, and a column for each frame it opens up in (RISING; the last is the crest itself).
"""

import shutil
from pathlib import Path

from PIL import Image

from forge_crests import CRESTS, RISING

HERE = Path(__file__).resolve().parent


def main():
    out = HERE.parents[1] / "assets" / "sprites" / "icons" / "crests"
    out.mkdir(parents=True, exist_ok=True)
    for name in CRESTS:
        shutil.copyfile(HERE / "forged" / f"crest_{name}.png", out / f"{name}.png")
    (out / "parts").mkdir(exist_ok=True)
    for name, draw in list(CRESTS.items())[1:]:
        frames = [draw(**how).info["layers"] for how in RISING.get(name, [{}])]
        sheet = Image.new("RGBA", (56 * len(frames), 56 * len(frames[0])))
        for x, layers in enumerate(frames):
            for y, layer in enumerate(layers):
                sheet.paste(layer, (x * 56, y * 56))
        sheet.save(out / "parts" / f"{name}.png")
    print("wrote", ", ".join(CRESTS), "to", out)


if __name__ == "__main__":
    main()
