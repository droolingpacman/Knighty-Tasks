"""The knight's weapons, one per grade and star. Each has one outline (weapon_shapes.py), used for both the weapon
in his hand and its icon, so the two always match.

Run from anywhere (no network, no cost):
    python3 tools/art/weapons.py [--sketch]

The held one is drawn at his scale in every frame, at the angle his hands hold it, so it stays sharp when it swings;
armor.py's "hand" layer goes over it, which closes his fingers around the grip. --sketch draws them at icon size into
pixellab/weapons/sketch*.png (SHEETS), which PixelLab shades without moving anything (images.json
"weapons"); gear_icons.py cuts the icons from that.

The first half takes the sword PixelLab animated the hero with off his frames, for armor.py.

assets/sprites/hero/held/weapon_<rank>.png  9x3 frames of 96x96 in full color, each reaching 16 pixels past the
                                            hero's 64x64 frame on every side, so long weapons fit. The first
                                            row's last five cells are the thrust, for the weapons in THRUSTS.
assets/sprites/hero/rig.json                Every animation's cells, where the weapon is in each, and the points
                                            particles come off the four star weapons (HeroSprite, WeaponMotes).
"""

import colorsys
import json
import math
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import partial

from PIL import Image

from weapon_shapes import HOLE, SHAPES

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "pixellab")
RANKS = len(SHAPES)
GRADES = RANKS // 4  # Four stars each.
# The pictures PixelLab shades (sketch<name>.png to shaded<name>.png): icons in a row, and the ranks in reading order.
# A picture is shaded whole, so a grade past the first nine has one of its own and leaves the others' icons as they are.
SHEETS = {"": (4, [r for r in range(36) if r % 4 == 0]), "_stars": (6, [r for r in range(36) if r % 4]),
	**{"_grade_%d" % g: (2, list(range(g * 4, g * 4 + 4))) for g in range(9, GRADES)}}
INK = (11, 12, 16, 255)
GLOVE = (98, 66, 46, 255)
# Attack frame -> fist and sword tip. The other animations hold the sword as start.png does.
SWINGS = {4: ((41, 31), (31, 14)), 6: ((36, 24), (14, 21)), 7: ((52, 39), (70, 43)), 8: ((52, 38), (69, 43))}
REST = -math.pi / 4  # The angle he holds a weapon at when he isn't swinging.
CELL, MARGIN = 96, 16  # A held frame, and how far it reaches past the hero's.
ICON = 32
# From the old sword's fist to where the blade starts in his gloves, by row, or by cell.
GRIP = {0: (3, -1), 1: (3, -1), 2: (0, 0)}
# The weapons he thrusts with instead of slashing (Pitchfork, Rapier, Partisan, Trident, Lance, Riftspear, Dragonbreath), and how far
# each slides back through his hands for it: the Rapier, Lance and Riftspear have no bare pole to slide.
THRUSTS = {3: 9, 9: 1, 11: 9, 21: 9, 27: 2, 34: 3, 39: 9}
# The thrust's frames, in the first row's free cells: the cell his body is taken from, how far he moves, and the
# weapon's angle and its slide (1 = all the way back). The third is the one that lands.
THRUST_COLUMN = 4
THRUST = [((0, 0), -1, -0.35, 0.5), ((0, 0), -3, -0.06, 1.0), ((2, 2), 6, -0.12, 0.0), ((2, 3), 5, -0.1, 0.1),
	((0, 0), 2, -0.4, 0.3)]
STREAKS = {2: 1.0, 3: 0.55}  # Thrust frame -> how strong the streak along the weapon is.
ARC_FRAMES = (7, 8)  # Frames whose blade color is the slash arc, which stays on the hero (tinted in game).


def around(q, diagonal=False):
	x, y = q
	near = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
	return near + [(x + 1, y + 1), (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1)] if diagonal else near


def inside(im, q):
	return 0 <= q[0] < im.width and 0 <= q[1] < im.height


def is_dark(p):
	return max(p[:3]) < 40


def is_blade(p):
	"""The cyan of the sword the hero was animated with, which nothing else on him has at this size."""
	h, s, v = colorsys.rgb_to_hsv(*[c / 255 for c in p[:3]])
	return p[3] > 0 and 160 <= h * 360 <= 200 and v > 0.8


def is_guard(p):
	h, s, v = colorsys.rgb_to_hsv(*[c / 255 for c in p[:3]])
	return p[3] > 0 and 30 <= h * 360 <= 48 and 0.3 < s < 0.62 and v > 0.5


def is_fist(p):
	h, s, v = colorsys.rgb_to_hsv(*[c / 255 for c in p[:3]])
	return h * 360 < 32 and 0.25 < s < 0.6 and v > 0.85


def blobs(im):
	"""Connected groups of blade pixels, largest first."""
	px = im.load()
	todo = {(x, y) for x in range(im.width) for y in range(im.height) if is_blade(px[x, y])}
	found = []
	while todo:
		stack = [todo.pop()]
		blob = set(stack)
		while stack:
			for q in around(stack.pop(), True):
				if q in todo:
					todo.remove(q)
					blob.add(q)
					stack.append(q)
		found.append(blob)
	return sorted(found, key=len, reverse=True)


def grip(im, index, swinging):
	"""Where the fist is in a frame."""
	if swinging:
		return SWINGS[index][0]
	blade = blobs(im)[0]
	return min(x for x, _ in blade) - 1, max(y for _, y in blade) + 1


def without_sword(im, index, swinging):
	"""The frame with the old sword gone: its guard becomes the glove, and the body keeps its outline."""
	im = im.copy()
	px = im.load()
	hand = grip(im, index, swinging)
	for x in range(hand[0] - 4, hand[0] + 5):
		for y in range(hand[1] - 5, hand[1] + 6):
			if inside(im, (x, y)) and is_guard(px[x, y]):
				px[x, y] = GLOVE
	if swinging and index in ARC_FRAMES:
		return im
	found = blobs(im)
	gone = set(found[0])
	for blob in found[1:]:  # A blade the animation broke in two, and loose bits of it.
		if swinging or min(x for x, _ in blob) >= hand[0] - 1:
			gone |= blob
	edge = {q for p in gone for q in around(p, True) if inside(im, q) and px[q][3] and is_dark(px[q])}
	for q in gone:
		px[q] = (0, 0, 0, 0)
	for q in edge:
		if any(inside(im, n) and not px[n][3] and n not in gone for n in around(q)):
			px[q] = (0, 0, 0, 0)
	redo = [q for q in gone | edge if not px[q][3]
		and any(inside(im, n) and px[n][3] and not is_dark(px[n]) for n in around(q))]
	for q in redo:
		px[q] = INK
	return im


def within(p, outline):
	x, y = p
	hit = False
	for (xi, yi), (xj, yj) in zip(outline, outline[-1:] + outline[:-1]):
		if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
			hit = not hit
	return hit


def drawn(rank, hand, angle, size, scale=1.0):
	"""A weapon with its ink outline. Each pixel takes the color most of its area lands on, so edges stay hard."""
	im = Image.new("RGBA", (size, size))
	px = im.load()
	ca, sa = math.cos(angle), math.sin(angle)
	n = 4
	parts = [(light, dark, outline, min(t for t, _ in outline), max(t for t, _ in outline), min(q for _, q in outline),
		max(q for _, q in outline)) for light, dark, outline in reversed(SHAPES[rank])]
	for x in range(size):
		for y in range(size):
			if math.hypot(x - hand[0], y - hand[1]) > 38 * scale:
				continue
			votes = {}
			for i in range(n * n):
				dx = (x + (i % n + 0.5) / n - hand[0] - 0.5) / scale
				dy = (y + (i // n + 0.5) / n - hand[1] - 0.5) / scale
				t, s = dx * ca + dy * sa, -dx * sa + dy * ca
				for light, dark, outline, t0, t1, s0, s1 in parts:
					if t0 <= t <= t1 and s0 <= s <= s1 and within((t, s), outline):
						c = light if s < 0 else dark
						if c != HOLE:
							votes[c] = votes.get(c, 0) + 1
						break
			if sum(votes.values()) >= 0.42 * n * n:
				px[x, y] = max(votes, key=votes.get) + (255,)
	solid = [(x, y) for x in range(size) for y in range(size) if px[x, y][3]]
	for q in solid:
		for near in around(q):
			if inside(im, near) and not px[near][3]:
				px[near] = INK
	return im


def icon(rank):
	"""The weapon filling an icon, grip at the bottom left."""
	r = math.sqrt(0.5)
	corners = [((t + s) * r, (s - t) * r) for _, _, outline in SHAPES[rank] for t, s in outline]
	xs, ys = [x for x, _ in corners], [y for _, y in corners]
	scale = min(1.45, (ICON - 2.5) / max(max(xs) - min(xs), max(ys) - min(ys)))
	mid = [(ICON - 1) / 2 - (max(v) + min(v)) / 2 * scale for v in (xs, ys)]
	return drawn(rank, mid, -math.pi / 4, ICON, scale)


def shaded(rank):
	"""PixelLab's shading of icon()."""
	name, (columns, ranks) = next(kv for kv in SHEETS.items() if rank in kv[1][1])
	x, y = ranks.index(rank) % columns * ICON, ranks.index(rank) // columns * ICON
	return Image.open(os.path.join(RAW, "weapons", "shaded%s.png" % name)).convert("RGBA").crop((x, y, x + ICON, y + ICON))


def holds():
	"""Where each frame's hand is in its 64x64 cell, and the weapon's angle: {(row, column): (hand, angle)}."""
	import characters

	out = {}
	for r, (anim, row) in enumerate(characters.hero_frames()):
		dx, dy = characters.placement([f for _, f in row], characters.HERO["anchor"])
		for c, (i, f) in enumerate(row):
			x, y = grip(f, i, anim == "attack")
			angle = REST
			if anim == "attack":
				tip = SWINGS[i][1]
				angle = math.atan2(tip[1] - y, tip[0] - x)
			out[(r, c)] = ((x + dx, y + dy), angle)
	return out


def gripped(frames):
	"""Where the weapon's own zero point is in each cell, and its angle, from holds()."""
	return {(r, c): (x + GRIP[r][0], y + GRIP[r][1], angle) for (r, c), ((x, y), angle) in frames.items()}


def thrust_grips(rank, grips):
	"""The same for the cells of a weapon's thrust."""
	out = {}
	for n, (body, _, angle, back) in enumerate(THRUST):
		x, y, _ = grips[body]
		slide = -THRUSTS[rank] * back
		out[(0, THRUST_COLUMN + n)] = (x + slide * math.cos(angle), y + slide * math.sin(angle), angle)
	return out


def glows():
	"""Each grade's weapon glow, from the game (HeroLook.BLADE_BY_GRADE)."""
	import characters

	text = open(os.path.join(characters.ROOT, "scripts", "systems", "hero_look.gd")).read()
	rows = re.findall(r'\["(#\w{6})", "(#\w{6})", "(#\w{6})"\]', text[text.index("const BLADE_BY_GRADE"):])[:RANKS // 4]
	return [[tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in row] for row in rows]


def streak(cell, grip, glow, strength):
	"""The thrust's answer to the slash arc: a long dart of light around the weapon, with lines of speed beside it."""
	x0, y0, angle = grip
	ca, sa = math.cos(angle), math.sin(angle)
	_, color, light = glow
	pale = tuple((a + b) // 2 for a, b in zip(color, light))
	px = cell.load()
	for x in range(CELL):
		for y in range(CELL):
			dx, dy = x - MARGIN - x0, y - MARGIN - y0
			t, s = dx * ca + dy * sa, abs(-dx * sa + dy * ca)
			k = (t + 6) / 43  # 0 at the back of the dart, 1 at its point.
			if not 0 <= k <= 1:
				continue
			half = 8.5 * strength * min((k / 0.58) ** 1.3, ((1 - k) / 0.42) ** 0.8)
			if s <= half:
				px[x, y] = (light if s < half * 0.45 else pale if s < half * 0.75 else color) + (255,)
			elif y - MARGIN > 58:
				continue
			elif strength == 1 and abs(s - 10.5) < 0.6 and 0.1 < k < 0.62 or abs(s - 7) < 0.6 and 0.0 < k < 0.4:
				px[x, y] = color + (255,)


def spark_points(rank):
	"""Points along a weapon's outline, clear of his hands, for the particles that come off it: [[along, across], ...]."""
	im = drawn(rank, (48, 48), 0.0, CELL)
	px = im.load()
	edge = [(x - 48, y - 48) for x in range(CELL) for y in range(CELL)
		if px[x, y][3] and px[x, y] != INK and any(px[q] == INK for q in around((x, y))) and x - 48 > 6]
	far = max(t for t, _ in edge)
	if rank != 23:  # All of the Twinfang is blade; the others only past the pole.
		wide = [t for t, s in edge if abs(s) > 1.5]
		edge = [q for q in edge if q[0] >= min(wide)] if wide else edge
	return [list(q) for q in edge[::max(1, len(edge) // 24)]] + [[far, 0]]


def write_held(out, frames, columns, rank):
	"""One weapon's sheet, in every frame of his."""
	sheet = Image.new("RGBA", (columns * CELL, 3 * CELL))
	done = {}
	grips = gripped(frames)
	if rank in THRUSTS:
		grips.update(thrust_grips(rank, grips))
	for (r, c), key in grips.items():
		if key not in done:
			done[key] = drawn(rank, (MARGIN + key[0], MARGIN + key[1]), key[2], CELL)
		cell = Image.new("RGBA", (CELL, CELL))
		if r == 0 and c - THRUST_COLUMN in STREAKS:
			streak(cell, key, glows()[rank // 4], STREAKS[c - THRUST_COLUMN])
		cell.alpha_composite(done[key])
		sheet.paste(cell, (c * CELL, r * CELL))
	sheet.save(os.path.join(out, "weapon_%d.png" % rank))


def write_rig(path, grips, columns):
	"""What the game needs to know about his sheets (scripts/battle/hero_rig.gd says what each part means)."""
	def cells(some):
		return {str(r * columns + c): [round(v, 3) for v in at] for (r, c), at in sorted(some.items())}
	def row(r, count):
		return [r * columns + c for c in range(count)]
	thrust = {"cells": [b[0] * columns + b[1] for b, _, _, _ in THRUST], "fps": 20.0, "loop": False, "hit": 2,
		"move": [m for _, m, _, _ in THRUST], "arc": [0] * len(THRUST)}  # The first cell has no slash in it.
	info = {
		"frame": 64, "cols": columns, "rows": 3, "anchor": 28, "face": [26, 24, 19, 19],
		"slots": ["cape", "body", "head", "gear", "arc", "weapon", "hand"],
		"weapon": {"cell": CELL, "cols": columns, "rows": 3},
		"anims": {
			"idle": {"cells": row(0, 4), "fps": 6.0, "loop": True},
			"run": {"cells": row(1, 8), "fps": 12.0, "loop": True},
			"attack": {"cells": row(2, 5), "fps": 20.0, "loop": False, "hit": 2},
			"thrust": thrust,  # With a sword, which keeps the pose's own grip.
			"stab": {**thrust, "held": [THRUST_COLUMN + n for n in range(len(THRUST))]},  # With a pointed weapon.
		},
		"grips": cells(grips),
		"stab_grips": {str(r): cells(thrust_grips(r, grips)) for r in THRUSTS},
		"sparks": {str(r): spark_points(r) for r in range(3, RANKS, 4)},
	}
	json.dump(info, open(path, "w"), indent=None, separators=(", ", ": "))


def main():
	import characters

	if "--sketch" in sys.argv:
		for name, (columns, ranks) in SHEETS.items():
			sketch = Image.new("RGBA", (columns * ICON, -(-len(ranks) // columns) * ICON))
			for n, rank in enumerate(ranks):
				sketch.paste(icon(rank), (n % columns * ICON, n // columns * ICON))
			sketch.save(os.path.join(RAW, "weapons", "sketch%s.png" % name))
		return
	out = os.path.join(characters.ROOT, "assets", "sprites", "hero", "held")
	os.makedirs(out, exist_ok=True)
	with ProcessPoolExecutor() as pool:
		frames = holds()
		list(pool.map(partial(write_held, out, frames, characters.HERO["cols"]), range(RANKS)))
	write_rig(os.path.join(os.path.dirname(out), "rig.json"), gripped(frames), characters.HERO["cols"])
	print("wrote", RANKS, "held weapon sheets to", out)


if __name__ == "__main__":
	main()
