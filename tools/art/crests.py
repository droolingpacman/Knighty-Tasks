"""Puts the 18 rank crests the forge drew (forge_crests.py) into the game.

Run from the project root:
    python3 tools/art/crests.py

Copies forged/crest_<rank>.png to assets/sprites/icons/crests/<rank>.png, 56x56 each with its halo. A crest's name is its
rank's in Promotion.RANKS. Those that open up at their promotion (RISING) also get crests/rising/<rank>.png, their frames in a row.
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
    (out / "rising").mkdir(exist_ok=True)
    for name, frames in RISING.items():
        sheet = Image.new("RGBA", (56 * len(frames), 56))
        for i, frame in enumerate(frames):
            sheet.paste(frame, (i * 56, 0))
        sheet.save(out / "rising" / f"{name}.png")
    print("wrote", ", ".join(CRESTS), "to", out)


if __name__ == "__main__":
    main()
