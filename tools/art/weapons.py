"""The knight's nine weapons: one shape per gear grade, used for both the weapon in his hand and its icon, so
the two always match.

Run from anywhere (no network, no cost):
    python3 tools/art/weapons.py [--sketch]

SHAPES holds each weapon as flat colored parts. The held one is drawn from them at his scale in every frame, at the
angle his hands hold it, so it stays sharp when it swings; armor.py's "hand" layer goes over it, which closes his
fingers around the grip. --sketch draws them at icon size into pixellab/weapons/sketch.png, which PixelLab
shades without moving anything (images.json "weapons"); gear_icons.py cuts the icons from that.

The first half takes the sword PixelLab animated the hero with off his frames, for armor.py.

assets/sprites/hero/held/weapon_<grade>.png  9x3 frames of 96x96 in full color, each reaching 16 pixels past the
                                             hero's 64x64 frame on every side, so long blades fit.
"""

import colorsys
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "pixellab")
GRADES = 9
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


def part(light, dark, outline):
	"""A flat piece of a weapon: its outline as (along the blade, across it) from his hand, in his pixels. The side the
	cutting edge is on (across > 0, which leads the swing) takes the dark color, the other the light."""
	return light, dark or light, outline


def bar(start, end, half):
	return [(start, -half), (end, -half), (end, half), (start, half)]


def mirrored(half):
	return half + [(t, -s) for t, s in reversed(half)]


def curve(middle, halves):
	"""A band along a bent line, `halves` wide to each side at each point."""
	upper, lower = [], []
	for i, (t, s) in enumerate(middle):
		a, b = middle[max(0, i - 1)], middle[min(len(middle) - 1, i + 1)]
		length = math.hypot(b[0] - a[0], b[1] - a[1])
		nx, ny = -(b[1] - a[1]) / length, (b[0] - a[0]) / length
		upper.append((t + nx * halves[i], s + ny * halves[i]))
		lower.append((t - nx * halves[i], s - ny * halves[i]))
	return upper + lower[::-1]


SHAPES = [
	[  # Rusted Shortsword: chipped, its tip broken off
		part((112, 76, 48), (80, 52, 36), bar(-4, 1, 0.8)), part((120, 84, 58), (86, 56, 40), bar(1, 2.6, 2.8)),
		part((176, 168, 156), (128, 116, 106), [(2.6, -1.7), (6, -1.7), (6.8, -0.9), (7.6, -1.7), (13.4, -1.7), (14.2, -0.2), (15.6, -0.9), (16.8, 1.7), (11.8, 1.7), (11, 0.8), (10, 1.7), (2.6, 1.7)]),
		part((176, 96, 48), (140, 70, 36), [(3, 0.2), (6, -0.6), (7, 1.7), (4, 1.7)]), part((176, 96, 48), (140, 70, 36), [(10.5, -1.7), (12.5, -1.7), (12.6, 0.4), (11.4, 0.2)])
	],
	[  # Iron Arming Sword
		part((84, 58, 44), (62, 42, 34), bar(-4.5, 1, 0.8)), part((150, 156, 166), (104, 110, 122), bar(-6, -4.5, 1.2)), part((150, 156, 166), (104, 110, 122), bar(1, 2.4, 4)),
		part((214, 220, 228), (140, 148, 160), mirrored([(2.4, -1.5), (18, -1.5), (21.5, 0)])), part((112, 118, 130), None, [(3, -0.45), (15, -0.45), (15, 0.45), (3, 0.45)])
	],
	[  # Steel Longsword: slim, wide guard, blue edge
		part((60, 78, 140), (40, 50, 98), bar(-6.5, 1, 0.8)), part((206, 214, 228), (140, 150, 172), bar(-8, -6.5, 1.3)),
		part((206, 214, 228), (140, 150, 172), mirrored([(1, -1), (1.2, -4), (3.6, -6.2), (4.6, -5.4), (2.8, -1.4)])),
		part((240, 246, 252), (176, 190, 210), mirrored([(2.6, -1.7), (20, -1.4), (27, 0)])), part((72, 164, 250), (40, 110, 220), [(3.5, 0.75), (19, 0.7), (24, 0.35), (20, 1.5), (3.5, 1.8)]),
		part((90, 190, 255), (40, 110, 220), mirrored([(-0.2, 0), (1.4, -1.5), (3, 0)]))
	],
	[  # Moonsteel Katana
		part((122, 76, 176), (84, 48, 130), bar(-8.5, 1.2, 0.85)), part((206, 190, 236), None, bar(-5.8, -5, 0.5)), part((206, 190, 236), None, bar(-2.6, -1.8, 0.5)), part((226, 206, 140), (176, 150, 90), bar(1.2, 2.4, 2.2)),
		part((212, 196, 246), None, curve([(2.4, 0), (9, 0.6), (15, 0.4), (21, -1), (26, -3.7), (29, -6)], [1.3, 1.35, 1.3, 1.2, 0.95, 0.1])), part((255, 255, 255), None, curve([(3, 0.9), (9, 1.5), (15, 1.3), (21, -0.1), (26, -3), (28, -5)], [0.42]*6))
	],
	[  # Ashen Runeblade: hooks at the base, glowing runes
		part((96, 66, 50), (68, 46, 38), bar(-5.5, 1, 0.85)), part((236, 184, 76), (178, 124, 44), bar(-7, -5.5, 1.3)), part((236, 184, 76), (178, 124, 44), mirrored([(1, -1), (1, -4.6), (3.2, -5.2), (3, -2)])),
		part((158, 162, 172), (100, 104, 116), mirrored([(3, -2.2), (5, -2), (6.4, -4.6), (8.6, -2.3), (20, -2.7), (26, 0)])),
		part((255, 158, 40), (250, 120, 24), bar(4, 22, 0.5)), part((255, 158, 40), None, [(9.5, -1.7), (10.6, -1.7), (11.6, 0), (10.5, 0)]), part((255, 158, 40), None, [(13.6, 0), (14.7, 0), (13.6, 1.8), (12.5, 1.8)]), part((255, 158, 40), None, [(17.3, -1.7), (18.4, -1.7), (19.4, 0), (18.3, 0)])
	],
	[  # Abyssal Voidglass Edge: shards
		part((86, 50, 62), (58, 34, 44), bar(-5.5, 1, 0.8)), part((150, 30, 42), (100, 18, 32), mirrored([(1.2, 0), (1, -2.2), (4.8, -5), (2.8, -1.6)])),
		part((255, 52, 52), (214, 24, 36), [(2.2, -1.9), (7, -1.7), (8.4, -4.4), (10.8, -1.9), (14, -1.9), (15.6, -4), (17.8, -1.5), (28, 0.8), (19.6, 2), (17.6, 4.2), (15.6, 2.1), (12, 2.2), (10, 4.8), (8, 2), (2.2, 1.9)]),
		part((74, 62, 88), (46, 38, 58), [(2.4, -0.9), (7.8, -0.8), (8.8, -2.8), (10.4, -0.9), (15, -0.8), (15.9, -2.4), (17.2, -0.6), (25, 0.7), (19, 1.1), (17.4, 2.6), (16, 1.2), (11.4, 1.2), (10, 3.2), (8.8, 1), (2.4, 0.9)])
	],
	[  # Hallowed Greatsword: winged guard
		part((176, 124, 60), (128, 86, 42), bar(-7.5, 1, 0.9)), part((255, 220, 110), (206, 156, 60), bar(-9.4, -7.5, 1.5)),
		part((255, 220, 110), (206, 156, 60), mirrored([(1.2, 0), (1, -3.8), (3, -5.4), (6.4, -6.4), (5, -4.2), (3.8, -3), (3.8, 0)])),
		part((255, 252, 240), (222, 208, 176), mirrored([(3.4, -2.7), (23, -2.7), (29, 0)])), part((250, 204, 92), None, bar(4, 22, 0.5)), part((250, 204, 92), None, mirrored([(6, 0), (7.4, -1.6), (8.8, 0)]))
	],
	[  # Eclipsed Reaver: a hook
		part((74, 78, 96), (50, 52, 68), bar(-7, 1, 0.85)), part((40, 232, 220), (22, 160, 160), bar(-8.4, -7, 1.1)), part((98, 104, 126), (64, 68, 86), mirrored([(1, -1.2), (1.6, -3.4), (3, -1.2)])),
		part((40, 240, 226), (28, 200, 194), curve([(2.6, 0), (9, 0), (15, -1.4), (20, -1.8), (24.4, 0.6), (26.6, 5.6), (25.4, 11)], [1.6, 1.9, 2.6, 3, 2.8, 2, 0.1])),
		part((84, 90, 112), (52, 56, 74), curve([(2.6, -0.5), (9, -0.6), (15, -2.1), (20, -2.6), (25, 0), (27, 5), (25.8, 9)], [1.1, 1.3, 1.9, 2.1, 1.9, 1.1, 0.1])),
		part((40, 240, 226), (28, 200, 194), [(10.5, 1.2), (14, 1.2), (11, 5)])
	],
	[  # Primordial Worldcleaver: coming apart
		part((150, 48, 122), (104, 26, 86), bar(-8, 1, 1)), part((255, 120, 206), (200, 50, 150), bar(-10, -8, 1.6)),
		part((176, 48, 140), (120, 28, 98), mirrored([(1.4, 0), (1.2, -3.6), (4.6, -6.2), (4, -2.6)])),
		part((255, 84, 186), (222, 36, 146), [(3.4, -2.4), (8, -2.6), (10, -4.4), (12, -2.8), (22, -3.4), (24, -5.2), (26, -3), (32, -0.4), (27, 2.6), (25, 4.6), (22.6, 3.2), (13, 2.8), (11, 4.8), (9, 2.6), (3.4, 2.4)]),
		part((255, 250, 255), (255, 214, 242), mirrored([(4, -0.9), (22, -1.5), (28, 0)])),
		part((255, 120, 206), (222, 36, 146), [(29.6, -5), (32.6, -4.4), (30.4, -2.8)]), part((255, 120, 206), (222, 36, 146), [(28.8, 4.2), (31.6, 3.4), (30.6, 5.8)])
	],
]


def within(p, outline):
	x, y = p
	hit = False
	for (xi, yi), (xj, yj) in zip(outline, outline[-1:] + outline[:-1]):
		if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
			hit = not hit
	return hit


def drawn(grade, hand, angle, size, scale=1.0):
	"""A weapon with its ink outline. Each pixel takes the color most of its area lands on, so edges stay hard."""
	im = Image.new("RGBA", (size, size))
	px = im.load()
	ca, sa = math.cos(angle), math.sin(angle)
	n = 4
	for x in range(size):
		for y in range(size):
			if math.hypot(x - hand[0], y - hand[1]) > 38 * scale:
				continue
			votes = {}
			for i in range(n * n):
				dx = (x + (i % n + 0.5) / n - hand[0] - 0.5) / scale
				dy = (y + (i // n + 0.5) / n - hand[1] - 0.5) / scale
				t, s = dx * ca + dy * sa, -dx * sa + dy * ca
				for light, dark, outline in reversed(SHAPES[grade]):
					if within((t, s), outline):
						c = light if s < 0 else dark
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


def icon(grade):
	"""The weapon filling an icon, grip at the bottom left."""
	r = math.sqrt(0.5)
	corners = [((t + s) * r, (s - t) * r) for _, _, outline in SHAPES[grade] for t, s in outline]
	xs, ys = [x for x, _ in corners], [y for _, y in corners]
	scale = min(1.45, (ICON - 2.5) / max(max(xs) - min(xs), max(ys) - min(ys)))
	mid = [(ICON - 1) / 2 - (max(v) + min(v)) / 2 * scale for v in (xs, ys)]
	return drawn(grade, mid, -math.pi / 4, ICON, scale)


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


def main():
	import characters

	if "--sketch" in sys.argv:
		sketch = Image.new("RGBA", (4 * ICON, 3 * ICON))
		for grade in range(GRADES):
			sketch.paste(icon(grade), (grade % 4 * ICON, grade // 4 * ICON))
		os.makedirs(os.path.join(RAW, "weapons"), exist_ok=True)
		sketch.save(os.path.join(RAW, "weapons", "sketch.png"))
		return
	out = os.path.join(characters.ROOT, "assets", "sprites", "hero", "held")
	os.makedirs(out, exist_ok=True)
	frames = holds()
	for grade in range(GRADES):
		sheet = Image.new("RGBA", (characters.HERO["cols"] * CELL, 3 * CELL))
		done = {}
		for (r, c), ((x, y), angle) in frames.items():
			at = GRIP.get((r, c), GRIP[r])
			key = (x + at[0], y + at[1], angle)
			if key not in done:
				done[key] = drawn(grade, (MARGIN + key[0], MARGIN + key[1]), angle, CELL)
			sheet.paste(done[key], (c * CELL, r * CELL))
		sheet.save(os.path.join(out, "weapon_%d.png" % grade))
	print("wrote", GRADES, "held weapon sheets to", out)


if __name__ == "__main__":
	main()
