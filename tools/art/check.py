"""Checks that the art in the game, the app's icons included, is what its scripts make, so that anything can be drawn again.

    python3 tools/art/check.py      (no network, no cost, about a minute and a half)

Rebuilds everything in a copy of the project, and also the forge's pieces and the pictures PixelLab's edits start from, then lists what
differs. A difference means art was edited by hand, or a script was changed without running build_all.sh.
"""

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
STARTS = (("mannequin.py", "--master"), ("weapons.py", "--sketch"), ("forge.py",))


def same(a, b):
	if a.suffix != ".png":
		return a.read_bytes() == b.read_bytes()
	x, y = Image.open(a).convert("RGBA"), Image.open(b).convert("RGBA")
	return x.size == y.size and x.tobytes() == y.tobytes()


def main():
	with tempfile.TemporaryDirectory() as folder:
		copy = Path(folder)
		for part in ("tools/art", "assets", "scripts", "native"):
			shutil.copytree(ROOT / part, copy / part, ignore=shutil.ignore_patterns("*.import", "__pycache__", "audio", "archive"))
		for script, *options in STARTS:
			subprocess.run([sys.executable, copy / "tools/art" / script, *options], check=True, stdout=subprocess.DEVNULL)
		subprocess.run(["bash", copy / "tools/art/build_all.sh"], check=True, stdout=subprocess.DEVNULL)
		differ = [str(f.relative_to(copy)) for part in ("assets", "tools/art/pixellab", "tools/art/forged", "native") for f in sorted((copy / part).rglob("*"))
			if f.suffix in (".png", ".json", ".xml") and not ((ROOT / f.relative_to(copy)).exists() and same(f, ROOT / f.relative_to(copy)))]
	print("\n".join(differ) if differ else "All the art matches its scripts.")
	sys.exit(1 if differ else 0)


if __name__ == "__main__":
	main()
