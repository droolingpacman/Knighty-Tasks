"""The knight's weapons, one per grade and star. Each has one outline (weapon_shapes.py), used for both the weapon
in his hand and its icon, so the two always match.

Run from anywhere (no network, no cost):
    python3 tools/art/weapons.py --sketch

That draws them at icon size into pixellab/weapons/sketch*.png (SHEETS), which PixelLab shades without moving anything (images.json
"weapons"); gear_icons.py cuts the icons from that. The ones in his hand are drawn by player.py with drawn() below, at his scale and at every
angle he holds them, so they stay sharp when they swing.
"""

import math
import os
import sys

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
ICON = 32
# The weapons he thrusts with instead of slashing: Pitchfork, Rapier, Partisan, Trident, Lance, Riftspear, Dragonbreath.
THRUSTS = (3, 9, 11, 21, 27, 34, 39)


def around(q):
	x, y = q
	return [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]


def inside(im, q):
	return 0 <= q[0] < im.width and 0 <= q[1] < im.height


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


def spark_points(rank):
	"""Points along a weapon's outline, clear of his hands, for the particles that come off it: [[along, across], ...]."""
	size, mid = 96, 48
	im = drawn(rank, (mid, mid), 0.0, size)
	px = im.load()
	edge = [(x - mid, y - mid) for x in range(size) for y in range(size)
		if px[x, y][3] and px[x, y] != INK and any(px[q] == INK for q in around((x, y))) and x - mid > 6]
	far = max(t for t, _ in edge)
	if rank != 23:  # All of the Twinfang is blade; the others only past the pole.
		wide = [t for t, s in edge if abs(s) > 1.5]
		edge = [q for q in edge if q[0] >= min(wide)] if wide else edge
	return [list(q) for q in edge[::max(1, len(edge) // 24)]] + [[far, 0]]


def main():
	if "--sketch" not in sys.argv:
		sys.exit("Nothing to do without --sketch: player.py draws the weapons in his hands.")
	for name, (columns, ranks) in SHEETS.items():
		sketch = Image.new("RGBA", (columns * ICON, -(-len(ranks) // columns) * ICON))
		for n, rank in enumerate(ranks):
			sketch.paste(icon(rank), (n % columns * ICON, n // columns * ICON))
		sketch.save(os.path.join(RAW, "weapons", "sketch%s.png" % name))


if __name__ == "__main__":
	main()
