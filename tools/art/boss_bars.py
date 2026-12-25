"""Draws the frame round each Trial monster's health bar, in the monster's own hide, horns and claws.

Run from the project root:
    python3 tools/art/boss_bars.py [--preview out.png]

Writes assets/sprites/ui/boss_bars/<kind>.png, 168x30 each: two rails along the bar and an ornament at either end, the right
one the left one's mirror. The bar itself shows through the hole at (24, 12), 120x6 (BossBar.HOLE).
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, preview

OUT = Path(__file__).resolve().parents[2] / "assets/sprites/ui/boss_bars"
W, H = 168, 30
HOLE = (24, 12, 143, 17)  # the bar's first and last column and row
RAIL = 3
CAP = 28  # the width an ornament may take, over the rail's first pixels

# Each palette: 1 light, 2 middle, 3 dark of the hide (the rails); 4 5 6 the same of the horn, bone or feathers; 7 an accent and 8 its glint.
KINDS = {
	"dire_badger": ["#a39a8c", "#6c655c", "#3d3934", "#f0e6cc", "#c8b894", "#86765a", "#b5342c", "#f08060"],
	"dire_bear": ["#8a6250", "#5c4038", "#362624", "#d8c8a8", "#9c8464", "#5c4a38", "#6c9040", "#a8cc68"],
	"ogre": ["#a8683c", "#75452a", "#45281c", "#c8ccd4", "#848a96", "#4c505c", "#d8a848", "#ffe090"],
	"burrow_wyrm": ["#c89070", "#94604a", "#5c3a30", "#f4e8cc", "#ccb48c", "#88704c", "#7c2c28", "#b84c3c"],
	"griffon": ["#d8a058", "#9c6838", "#5e3c24", "#f8f0dc", "#d0bc98", "#8c7450", "#e8b040", "#fff0a0"],
	"basilisk": ["#5c9098", "#38626e", "#203c48", "#e0c878", "#a88c44", "#685428", "#e0d040", "#fffcb0"],
	"elder_treant": ["#a88458", "#74563a", "#443224", "#94704a", "#664a32", "#3c2c20", "#b82c2c", "#f06048"],
	"hydra": ["#48886c", "#285c4c", "#163830", "#ece0b0", "#b8a870", "#706438", "#d84038", "#ff9080"],
	"frozen_mammoth": ["#8c6c58", "#5e4840", "#382c2c", "#fcf4e0", "#d4c4a4", "#8c7c64", "#70b8e8", "#e0f8ff"],
	"chimera": ["#d8a048", "#a06c2c", "#603c1c", "#8c8074", "#5c5250", "#342e32", "#8c2838", "#d05050"],
	"bone_dragon": ["#f0e8c8", "#c4b488", "#7c7050", "#f0e8c8", "#c4b488", "#7c7050", "#30d880", "#b0ffd0"],
	"storm_cyclops": ["#a8b0c0", "#6c7488", "#3c4254", "#d8a058", "#9c6c34", "#5c3c20", "#a0d0ff", "#ffffff"],
	"ash_dragon": ["#70707c", "#44444e", "#282830", "#a85c3c", "#743c2c", "#44241e", "#ff7820", "#ffd860"],
	"leviathan": ["#549088", "#30605c", "#1c3c3e", "#e0c890", "#ac9058", "#6c5834", "#78d0c0", "#e0fff4"],
	"fallen_seraph": ["#ffd868", "#c89030", "#785018", "#70707c", "#40404c", "#24242e", "#ff6820", "#ffe080"],
	"void_titan": ["#98a4a8", "#58646a", "#30383e", "#e0c8b0", "#a88c78", "#685448", "#28d8d8", "#d0ffff"],
	"world_eater": ["#6c4c88", "#442e5c", "#281a3a", "#fcf0cc", "#d0bc88", "#887450", "#ffb820", "#fff8b0"],
}


def curve(cv, pts, thick, thin, keys="456"):
	"""A horn, claw, feather or neck: a bend through three points that tapers, lit from above, with an outline of its own."""
	part = Canvas(cv.w, cv.h, cv.palette)
	(x0, y0), (x1, y1), (x2, y2) = pts
	for i in range(61):
		t = i / 60
		x = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2
		y = (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2
		r = thick + (thin - thick) * t
		if r <= 0.7:
			part.set(math.floor(x), math.floor(y), keys[1])
		else:
			part.circle(x, y, r, keys[1])
	light = [(x, y) for y in range(cv.h) for x in range(cv.w) if part.get(x, y) and not part.get(x, y - 1)]
	dark = [(x, y) for y in range(cv.h) for x in range(cv.w) if part.get(x, y) and not part.get(x, y + 1) and part.get(x, y - 1)]
	for p in light:
		part.set(*p, keys[0])
	for p in dark:
		part.set(*p, keys[2])
	stamp(cv, part)


def stamp(cv, part):
	part.outline()
	for y in range(cv.h):
		for x in range(cv.w):
			cv.set(x, y, part.get(x, y))


def ball(cv, x, y, r, keys="123"):
	curve(cv, [(x, y)] * 3, r, r, keys)


def block(cv, x0, y0, x1, y1, keys="123"):
	"""A plate at the end of the rails."""
	part = Canvas(cv.w, cv.h, cv.palette)
	part.rect(x0, y0, x1, y1, keys[1])
	part.rect(x0, y0, x1, y0, keys[0])
	part.rect(x0, y1, x1, y1, keys[2])
	stamp(cv, part)


def dots(cv, places, key):
	for p in places:
		cv.set(*p, key)


def grain(kind, x, row, top):
	"""The key of a rail's pixel `x` along, in row 0 (outer) to 2 (inner), or None for the plain light-to-dark hide."""
	if kind in ("dire_badger", "dire_bear"):  # fur, with moss in the bear's
		if kind == "dire_bear" and (x * 7 + row * 3) % 23 < 3:
			return "7"
		return "3" if (x + row * 2) % 5 == 0 else None
	if kind == "ogre":  # planks and nails
		return "O" if x % 20 == 0 else "4" if x % 20 in (3, 17) and row == 1 else "3" if row == 1 and x % 7 < 3 else None
	if kind == "burrow_wyrm":  # rings
		return "O" if x % 7 == 0 else "3" if x % 7 == 6 else None
	if kind in ("griffon", "fallen_seraph"):  # beaten gold, and a bead now and then
		return "8" if x % 12 == 5 and row == 1 else "3" if x % 12 in (4, 6) else None
	if kind in ("basilisk", "hydra", "leviathan"):  # scales
		return "3" if (x + (row % 2) * 2) % 4 == 0 else "7" if kind != "hydra" and x % 16 == 6 and row == 1 else None
	if kind == "elder_treant":  # bark
		return "3" if row == 1 and x % 9 < 5 or (x * 5 + row) % 17 == 0 else None
	if kind == "frozen_mammoth":  # frost over the fur
		return "8" if row == 0 and x % 6 < 4 and top else "7" if row == 0 or (row == 1 and x % 6 in (1, 2)) and top else "3" if x % 5 == 0 else None
	if kind == "chimera":  # gold fur, the mane's red in it
		return "7" if (x + row) % 11 < 2 else "3" if (x + row * 2) % 6 == 0 else None
	if kind == "bone_dragon":  # vertebrae, ghost fire between them
		return "O" if x % 8 == 0 else "7" if x % 8 in (1, 7) and row == 1 else None
	if kind == "storm_cyclops":  # iron, a spark running along it
		return "7" if row == [0, 1, 2, 1, 0, 1][x % 6] and x % 36 < 12 else None
	if kind == "ash_dragon":  # embers in the cracks
		return "7" if row == [1, 1, 0, 0, 1, 2, 2, 1][x % 8] and x % 24 < 14 else "8" if x % 24 == 14 and row == 1 else None
	if kind == "void_titan":  # plates, and a light in every seam
		return "O" if x % 15 == 0 else "7" if x % 15 in (1, 14) and row == 1 else None
	if kind == "world_eater":  # stone split by fire
		return "7" if row == [0, 1, 1, 2, 1, 0][x % 6] and x % 18 < 11 else "8" if x % 18 == 5 and row == 0 else None
	return None


def ornament(cv, kind):
	"""The left end, drawn over the rail's first pixels. The bar's middle is at 15."""
	if kind == "dire_badger":  # a paw's claws
		block(cv, 16, 9, 23, 20)
		for y in (7, 14, 21):
			curve(cv, [(19, y), (11, y - 2), (5, y + 3)], 2.2, 0.5)
	elif kind == "dire_bear":  # thorns
		block(cv, 17, 8, 23, 21)
		for a, b in (((20, 9), (15, 1)), ((18, 12), (7, 7)), ((18, 15), (3, 15)), ((18, 18), (7, 23)), ((20, 21), (15, 28))):
			curve(cv, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 2.0, 0.5)
		dots(cv, [(18, 10), (21, 13), (19, 17), (22, 19), (20, 11)], "7")
	elif kind == "ogre":  # the club's head, banded and studded with iron
		block(cv, 6, 6, 23, 23)
		block(cv, 9, 5, 11, 24, "456")
		block(cv, 18, 5, 20, 24, "456")
		for y in (10, 15, 20):
			curve(cv, [(6, y), (4, y), (2, y)], 1.6, 0.6)
		dots(cv, [(14, 9), (15, 20), (14, 15)], "8")
	elif kind == "burrow_wyrm":  # its round mouth
		ball(cv, 14, 15, 11)
		ball(cv, 14, 15, 7.5, "787")
		ball(cv, 14, 15, 4.5, "OOO")
		for i in range(8):
			a = math.tau * i / 8
			curve(cv, [(14 + math.cos(a) * 8, 15 + math.sin(a) * 8), (14 + math.cos(a) * 6, 15 + math.sin(a) * 6), (14 + math.cos(a) * 4, 15 + math.sin(a) * 4)], 1.3, 0.5)
	elif kind == "griffon":  # a spread wing
		for a, b, c in (((20, 20), (12, 24), (6, 26)), ((20, 18), (9, 21), (2, 21)), ((20, 15), (8, 16), (1, 14)), ((20, 12), (10, 10), (3, 7)), ((21, 10), (14, 5), (9, 1))):
			curve(cv, [a, b, c], 2.6, 1.0)
		ball(cv, 20, 15, 4.5)
		dots(cv, [(19, 14), (20, 14), (19, 15), (20, 15)], "8")
	elif kind == "basilisk":  # its eye, that turns to stone, in a crest of spines
		for b in ((15, 1), (6, 4), (1, 11), (1, 19), (6, 26), (15, 28)):
			curve(cv, [(14, 15), ((14 + b[0]) / 2, (15 + b[1]) / 2), b], 2.4, 0.5)
		ball(cv, 14, 15, 7.5)
		ball(cv, 14, 15, 4.5, "878")
		cv.rect(13, 11, 14, 18, "O")
	elif kind == "elder_treant":  # branches with the last red leaves
		curve(cv, [(22, 15), (12, 14), (4, 4)], 3.2, 0.7)
		curve(cv, [(20, 17), (12, 19), (5, 26)], 2.6, 0.6)
		curve(cv, [(16, 12), (15, 7), (17, 2)], 1.5, 0.5)
		curve(cv, [(13, 18), (6, 17), (1, 18)], 1.4, 0.5)
		for x, y in ((3, 3), (17, 2), (8, 10), (1, 18), (5, 25), (12, 23)):
			ball(cv, x, y + 0.5, 1.6, "877")
	elif kind == "hydra":  # two of its heads
		for tip, bend in ((5, 1), (24, 29)):
			curve(cv, [(22, 15), (15, bend), (9, tip)], 3.2, 2.4, "123")
			curve(cv, [(10, tip), (6, tip), (2, tip + 1)], 3.0, 1.6, "123")
			dots(cv, [(8, tip - 1), (9, tip - 1)], "7")
			dots(cv, [(2, tip + 3), (5, tip + 3)], "4")
	elif kind == "frozen_mammoth":  # a curling tusk under spikes of ice
		for a, b in (((21, 9), (19, 0)), ((17, 10), (12, 2)), ((14, 12), (5, 6))):
			curve(cv, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 2.0, 0.5, "877")
		block(cv, 16, 9, 23, 20)
		curve(cv, [(19, 17), (7, 32), (2, 15)], 2.8, 0.6)
	elif kind == "chimera":  # a goat's horn and a lion's mane
		for b in ((9, 26), (3, 21), (2, 14), (15, 28)):
			curve(cv, [(18, 16), ((18 + b[0]) / 2, (16 + b[1]) / 2 + 1), b], 2.8, 0.6, "877")
		ball(cv, 18, 15, 5.0)
		curve(cv, [(18, 11), (13, -4), (3, 8)], 2.8, 0.6)
	elif kind == "bone_dragon":  # crossed bones with ghost fire behind
		for x, y in ((8, 3), (3, 13), (7, 23)):
			curve(cv, [(14, 15), (x + 3, y + 4), (x, y)], 2.6, 0.5, "877")
		for a, b in (((22, 8), (6, 22)), ((22, 22), (6, 8))):
			curve(cv, [a, (14, 15), b], 1.6, 1.6)
			ball(cv, b[0] - 1, b[1] - 1.5, 1.8)
			ball(cv, b[0] - 1, b[1] + 1.5, 1.8)
	elif kind == "storm_cyclops":  # his hammer, lightning round it
		block(cv, 7, 4, 17, 25)
		block(cv, 5, 7, 19, 9, "456")
		block(cv, 5, 20, 19, 22, "456")
		for path in (((2, 2), (5, 6), (2, 9), (6, 14), (3, 18), (5, 21), (1, 27)), ((14, 5), (11, 10), (14, 14), (10, 18), (13, 24))):
			for a, b in zip(path, path[1:]):
				cv.line(a, b, "7")
			dots(cv, path[1::2], "8")
	elif kind == "ash_dragon":  # a wing's fingers, embers along the edge
		cv.polygon([(22, 9), (4, 1), (7, 9), (1, 13), (6, 18), (3, 26), (13, 21), (22, 21)], "5")
		for b in ((3, 1), (1, 13), (3, 27)):
			curve(cv, [(21, 15), ((21 + b[0]) / 2 + 1, (15 + b[1]) / 2 - 1), b], 1.7, 0.5, "123")
		ball(cv, 21, 15, 4.0)
		dots(cv, [(7, 9), (6, 18), (12, 21), (9, 7), (20, 14), (21, 15), (22, 16)], "7")
		dots(cv, [(21, 14), (13, 20)], "8")
	elif kind == "leviathan":  # a fin over a curling wave
		for b in ((14, 0), (6, 3), (1, 10)):
			curve(cv, [(20, 13), ((20 + b[0]) / 2, (13 + b[1]) / 2), b], 2.6, 0.6)
		curve(cv, [(22, 15), (16, 11), (8, 14)], 3.6, 2.0, "123")
		curve(cv, [(23, 22), (6, 31), (3, 19)], 3.0, 1.0, "877")
		curve(cv, [(3, 19), (5, 15), (9, 19)], 1.2, 0.8, "877")
	elif kind == "fallen_seraph":  # a black wing, a burning halo at its root
		for a, b, c in (((21, 21), (14, 26), (9, 29)), ((21, 19), (10, 24), (4, 25)), ((21, 16), (9, 19), (1, 19)), ((21, 13), (9, 13), (1, 11)), ((21, 11), (12, 6), (5, 3)), ((22, 9), (17, 4), (13, 0))):
			curve(cv, [a, b, c], 2.5, 0.8)
		ball(cv, 20, 15, 5.2, "877")
		ball(cv, 20, 15, 3.0)
	elif kind == "void_titan":  # the star in his chest, set in iron
		ball(cv, 14, 14, 10)
		ball(cv, 14, 14, 6.5, "777")
		for a in range(0, 360, 45):
			r = 6 if a % 90 == 0 else 3
			cv.line((13.5, 13.5), (13.5 + math.cos(math.radians(a)) * r, 13.5 + math.sin(math.radians(a)) * r), "8")
	else:  # the World-Eater's jaws round a black sun
		for i in range(12):
			a = math.tau * i / 12
			curve(cv, [(13, 15), (13 + math.cos(a) * 5, 15 + math.sin(a) * 5), (13 + math.cos(a) * 9.5, 15 + math.sin(a) * 9.5)], 1.8, 0.5, "877")
		ball(cv, 13, 15, 6.2, "878")
		ball(cv, 13, 15, 4.6, "OOO")
		curve(cv, [(23, 7), (13, -3), (2, 6)], 3.0, 0.6)
		curve(cv, [(23, 23), (13, 33), (2, 24)], 3.0, 0.6)
		curve(cv, [(19, 4), (17, 7), (16, 10)], 1.6, 0.5)
		curve(cv, [(19, 26), (17, 23), (16, 20)], 1.6, 0.5)


def frame(kind):
	pal = {str(i + 1): c for i, c in enumerate(KINDS[kind])}
	cv = Canvas(W, H, pal)
	x0, y0, x1, y1 = HOLE
	for x in range(x0 - 2, W // 2):
		for row in range(RAIL):
			for y, top in ((y0 - 1 - RAIL + row, True), (y1 + 1 + RAIL - row, False)):
				cv.set(x, y, grain(kind, x - x0, row, top) or ("2" if row == 1 else "1" if (row == 0) == top else "3"))
	for x in range(x0 - 2, W // 2):  # dark lines round the hole and outside the rails
		for y in (y0 - 1, y1 + 1, y0 - 2 - RAIL, y1 + 2 + RAIL):
			cv.set(x, y, "O")
	cap = Canvas(CAP, H, pal)
	ornament(cap, kind)
	for y in range(H):
		for x in range(CAP):
			if not (x >= x0 and y0 <= y <= y1):  # never over the bar
				cv.set(x, y, cap.get(x, y))
	for y in range(y0 - 1, y1 + 2):
		cv.set(x0 - 1, y, "O")
	for y in range(H):
		for x in range(W // 2):
			cv.set(W - 1 - x, y, cv.get(x, y))
	return cv.image()


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	made = {kind: frame(kind) for kind in KINDS}
	for kind, image in made.items():
		image.save(OUT / f"{kind}.png")
	if "--preview" in sys.argv:
		preview([[image] for image in made.values()], sys.argv[sys.argv.index("--preview") + 1], 3)


if __name__ == "__main__":
	main()
