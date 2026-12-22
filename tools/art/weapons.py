"""The weapon in the knight's hand: one sheet per gear grade, drawn over the hero's sheet.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/weapons.py [--preview out.png]

PixelLab redrew the sword in the hero's start frame once per grade (images.json "held", edits of
hero/start.png), so each weapon has the knight's scale and shading, and matches its icon
(gear_icons.py). This cuts the weapon out of that picture and puts it in the hand in every frame,
turned to the old sword's angle in the attack. characters.py takes the old sword off the hero.

assets/sprites/hero/held/weapon_<grade>.png  9x3 frames of 64x64, lined up with hero.png, in full color.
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
PAD = 8  # start.png is the hero's base drawing with this margin (characters.json sword.pad).
HAND = (33, 36)  # The fist in start.png, and the sword's tip there.
TIP = (48, 20)
# Attack frame -> fist and sword tip. The other animations hold the sword as start.png does.
SWINGS = {4: ((41, 31), (31, 14)), 6: ((36, 24), (14, 21)), 7: ((52, 39), (70, 43)), 8: ((52, 38), (69, 43))}
LIFT = {7: (34, 48, 56)}  # Added to a grade's dark pixels: Eclipsed's black blade was lost against the night.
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


def cut_out(grade):
	"""The weapon's pixels, without its outline or the fist, keyed by their place from the hand."""
	held = Image.open(os.path.join(RAW, "held", "weapon_%d.png" % grade)).convert("RGBA")
	bare = Image.new("RGBA", held.size)
	bare.paste(Image.open(os.path.join(RAW, "hero", "Idle", "rotations", "east.png")).convert("RGBA"), (PAD, PAD))
	new = {}
	for x in range(HAND[0] - 1, held.width):
		for y in range(8, HAND[1] + 4):
			p, b = held.getpixel((x, y)), bare.getpixel((x, y))
			if p[3] < 128 or (b[3] > 128 and sum(abs(p[i] - b[i]) for i in range(3)) < 40):
				continue
			new[(x, y)] = p[:3] + (255,)
	stack = [max(new, key=lambda q: q[0] - q[1])]
	weapon = set(stack)
	while stack:
		for q in around(stack.pop(), True):
			if q in new and q not in weapon:
				weapon.add(q)
				stack.append(q)
	outline = {q for q in weapon if is_dark(new[q]) and any(n not in weapon for n in around(q))}
	out = {}
	for x, y in weapon - outline:
		dx, dy = x - HAND[0], y - HAND[1]
		if dx <= 1 and dy >= 0 and (dx < 0 or is_fist(new[(x, y)])):
			continue  # The fist: the hero's own glove shows instead.
		c = new[(x, y)]
		if grade in LIFT and max(c[:3]) < 70:
			c = tuple(a + b for a, b in zip(c, LIFT[grade])) + (255,)
		out[(dx, dy)] = c
	return out


def turned(weapon, degrees):
	"""The weapon turned about the hand. Each pixel takes the color most of its area lands on, so edges stay hard."""
	a = math.radians(degrees)
	ca, sa = math.cos(a), math.sin(a)
	out = {}
	for tx in range(-34, 35):
		for ty in range(-34, 35):
			votes = {}
			for i in range(4):
				for j in range(4):
					x, y = tx + (i - 1.5) / 4, ty + (j - 1.5) / 4
					c = weapon.get((round(x * ca + y * sa), round(-x * sa + y * ca)))
					if c:
						votes[c] = votes.get(c, 0) + 1
			if sum(votes.values()) >= 8:
				out[(tx, ty)] = max(votes, key=votes.get)
	return out


def held_frame(weapon, im, index, swinging):
	"""The weapon alone, on the canvas of the hero frame `im` (still holding the old sword), inked where it
	meets empty space."""
	hand = grip(im, index, swinging)
	if swinging:
		tip = SWINGS[index][1]
		weapon = turned(weapon, math.degrees(math.atan2(tip[1] - hand[1], tip[0] - hand[0])
			- math.atan2(TIP[1] - HAND[1], TIP[0] - HAND[0])))
	body = without_sword(im, index, swinging)
	out = Image.new("RGBA", im.size)
	placed = {(hand[0] + x, hand[1] + y): c for (x, y), c in weapon.items()}
	for q in placed:
		for n in around(q):
			if n not in placed and inside(out, n) and not body.getpixel(n)[3]:
				out.putpixel(n, INK)
	for q, c in placed.items():
		if inside(out, q):
			out.putpixel(q, c)
	return out


def main():
	import characters

	rows = characters.hero_frames()
	out = os.path.join(characters.ROOT, "assets", "sprites", "hero", "held")
	os.makedirs(out, exist_ok=True)
	hero = characters.build_sheet([[f for _, f in row] for _, row in rows], characters.HERO["anchor"], characters.HERO["cols"])
	previews = []
	for grade in range(GRADES):
		weapon = cut_out(grade)
		frames = [[held_frame(weapon, f, i, anim == "attack") for i, f in row] for anim, row in rows]
		sheet = characters.build_sheet(frames, characters.HERO["anchor"], characters.HERO["cols"],
			[[f for _, f in row] for _, row in rows])
		sheet.save(os.path.join(out, "weapon_%d.png" % grade))
		bare = characters.build_sheet([[without_sword(f, i, anim == "attack") for i, f in row] for anim, row in rows],
			characters.HERO["anchor"], characters.HERO["cols"]) if not previews else bare
		previews.append(Image.alpha_composite(bare, sheet))
	print("wrote", GRADES, "held weapon sheets to", out)
	if "--preview" in sys.argv:
		all_ = Image.new("RGBA", (hero.width, hero.height * GRADES), (70, 66, 78, 255))
		for i, p in enumerate(previews):
			all_.alpha_composite(p, (0, i * hero.height))
		all_.resize((all_.width * 3, all_.height * 3), Image.NEAREST).save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
	main()
