"""The knight's 36 weapons, one per grade and star. Each has one outline (weapon_shapes.py), used for both the weapon
in his hand and its icon, so the two always match.

Run from anywhere (no network, no cost):
    python3 tools/art/weapons.py [--sketch]

The held one is drawn at his scale in every frame, at the angle his hands hold it, so it stays sharp when it swings;
armor.py's "hand" layer goes over it, which closes his fingers around the grip. --sketch draws them at icon size into
pixellab/weapons/sketch.png and sketch_stars.png, which PixelLab shades without moving anything (images.json
"weapons"); gear_icons.py cuts the icons from that.

The first half takes the sword PixelLab animated the hero with off his frames, for armor.py.

assets/sprites/hero/held/weapon_<rank>.png  9x3 frames of 96x96 in full color, each reaching 16 pixels past the
                                            hero's 64x64 frame on every side, so long weapons fit.
"""

import colorsys
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import partial

from PIL import Image

from weapon_shapes import HOLE, SHAPES

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "pixellab")
RANKS = 36  # Nine grades of four stars.
# The pictures PixelLab shades (sketch<name>.png to shaded<name>.png): icons in a row, and the ranks in reading order.
SHEETS = {"": (4, [r for r in range(RANKS) if r % 4 == 0]), "_stars": (6, [r for r in range(RANKS) if r % 4])}
INK = (11, 12, 16, 255)
GLOVE = (98, 66, 46, 255)
# Attack frame -> fist and sword tip. The other animations hold the sword as start.png does.
SWINGS = {4: ((41, 31), (31, 14)), 6: ((36, 24), (14, 21)), 7: ((52, 39), (70, 43)), 8: ((52, 38), (69, 43))}
REST = -math.pi / 4  # The angle he holds a weapon at when he isn't swinging.
CELL, MARGIN = 96, 16  # A held frame, and how far it reaches past the hero's.
ICON = 32
# From the old sword's fist to where the blade starts in his gloves, by row, or by cell.
GRIP = {0: (3, -1), 1: (3, -1), 2: (0, 0)}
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


def write_held(out, frames, columns, rank):
	"""One weapon's sheet, in every frame of his."""
	sheet = Image.new("RGBA", (columns * CELL, 3 * CELL))
	done = {}
	for (r, c), ((x, y), angle) in frames.items():
		at = GRIP.get((r, c), GRIP[r])
		key = (x + at[0], y + at[1], angle)
		if key not in done:
			done[key] = drawn(rank, (MARGIN + key[0], MARGIN + key[1]), angle, CELL)
		sheet.paste(done[key], (c * CELL, r * CELL))
	sheet.save(os.path.join(out, "weapon_%d.png" % rank))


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
		list(pool.map(partial(write_held, out, holds(), characters.HERO["cols"]), range(RANKS)))
	print("wrote", RANKS, "held weapon sheets to", out)


if __name__ == "__main__":
	main()
