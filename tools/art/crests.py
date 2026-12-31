"""Puts the 18 rank crests the forge drew (forge_crests.py) into the game.

Run from the project root:
    python3 tools/art/crests.py

Copies forged/crest_<rank>.png to assets/sprites/icons/crests/<rank>.png, 56x56 each with its halo. A crest's name is its
rank's in Promotion.RANKS.
"""

import shutil
from pathlib import Path

from forge_crests import CRESTS

HERE = Path(__file__).resolve().parent


def main():
    out = HERE.parents[1] / "assets" / "sprites" / "icons" / "crests"
    out.mkdir(parents=True, exist_ok=True)
    for name in CRESTS:
        shutil.copyfile(HERE / "forged" / f"crest_{name}.png", out / f"{name}.png")
    print("wrote", ", ".join(CRESTS), "to", out)


if __name__ == "__main__":
    main()
