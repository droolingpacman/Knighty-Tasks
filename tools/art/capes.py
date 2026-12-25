"""The scarf and the cape each grade's armor comes with on the redrawn knight ("Armor's own" on the Look page). Nothing is
drawn by hand or by PixelLab: player.py finds the cloth in every pose, and cape() cuts and colors it.

A cape is measured from its hem and from the shoulder it hangs on, never in pixels of the frame, so its cut and its
pattern move with it and can't flicker.
"""

import math

SIDES = ((-1, 0), (1, 0), (0, -1), (0, 1))
HEM_SIDES = ((-1, 0), (0, 1))  # It hangs behind him, on the left.

# By grade:
#   cape    four tones, from the deep folds to where light falls; none: the grade has a scarf only
#   hem     the color of its edge
#   long    how long it is, 1 being his plain cape
#   cut     its edge: "torn" or "scallop" (points, like a wing's)
#   ribs    lines from the shoulder to those points
#   glow    colors inward from the hem, for one that burns or fades
#   patch   a patch sewn on
#   scarf   three tones; the cape's own when left out
#   trim    the edge of the scarf; the hem's when left out
#   bands   stripes across the scarf
#   collar  the color of what else on him matches; the scarf's middle tone when left out
OWN = {
	0: {"cape": ((92, 78, 34), (124, 106, 48), (162, 140, 66), (196, 174, 96)), "hem": (92, 78, 34), "long": 0.9, "cut": "torn", "patch": (168, 84, 44)},
	1: {"scarf": ((34, 54, 48), (56, 86, 74), (86, 122, 104)), "trim": (56, 86, 74), "bands": (206, 204, 186)},
	2: {"cape": ((18, 32, 92), (28, 50, 136), (42, 76, 186), (84, 126, 226)), "hem": (206, 218, 232)},
	3: {"cape": ((40, 18, 74), (64, 32, 112), (96, 52, 156), (136, 88, 196)), "hem": (196, 184, 216), "collar": (78, 29, 128)},
	4: {"cape": ((52, 48, 52), (76, 71, 75), (104, 98, 101), (136, 129, 130)), "hem": (250, 132, 28), "cut": "torn", "glow": ((132, 56, 32),),
		"trim": (240, 110, 22)},
	5: {"cape": ((18, 14, 20), (30, 24, 32), (46, 38, 48), (70, 58, 70)), "hem": (150, 26, 32), "collar": (28, 29, 36)},
	6: {"cape": ((150, 142, 132), (190, 182, 168), (228, 221, 204), (252, 248, 234)), "hem": (240, 178, 56), "long": 1.25},
	7: {"cape": ((16, 22, 30), (22, 34, 44), (30, 50, 60), (44, 74, 84)), "hem": (64, 240, 226), "long": 1.25, "glow": ((24, 150, 148), (22, 98, 104), (22, 62, 72)),
		"scarf": ((14, 66, 72), (20, 104, 108), (36, 156, 154))},
	8: {"cape": ((52, 8, 40), (84, 12, 60), (128, 20, 88), (184, 40, 124)), "hem": (244, 70, 160), "collar": (124, 18, 82)},
	9: {"cape": ((26, 52, 28), (38, 76, 34), (56, 108, 42), (84, 146, 54)), "hem": (180, 255, 40), "long": 1.35, "cut": "scallop", "ribs": (222, 208, 164)},
}
TORN = (0, 0, 2, 0, 0, 1, 2, 0, 0)  # How much is missing from each stretch of a torn hem.
GAP = 9  # How far from his back a longer one may be drawn before it's filled in, in pixels.
POINTS = 2  # How many points a scalloped one has.


def by(q, d):
	return q[0] + d[0], q[1] + d[1]


def around_shoulder(cloth):
	"""Where along the hem a pixel hangs, 0 to 1, by its direction from the shoulder."""
	sx, sy = max(x for x, _ in cloth) + 1, min(y for _, y in cloth) - 1
	angle = {(x, y): math.atan2(y - sy, sx - x) for x, y in cloth}
	low, high = min(angle.values()), max(angle.values())
	return {q: (a - low) / max(0.01, high - low) for q, a in angle.items()}


def from_hem(cloth, body):
	"""How many steps each pixel is from the hem: the edge that hangs free, not the one against his body."""
	edge = [q for q in cloth if any(by(q, d) not in cloth and by(q, d) not in body and by(by(q, d), d) not in body for d in HEM_SIDES)]
	steps, todo = dict.fromkeys(edge, 0), edge
	while todo:
		todo = [n for q in todo for n in {by(q, d) for d in SIDES} if n in cloth and n not in steps and not steps.update({n: steps[q] + 1})]
	return steps


def resized(cloth, long, floor, body):
	"""The cape longer or shorter, away from the shoulder; none of it below `floor`, and no gap between it and his back."""
	sx, sy = max(x for x, _ in cloth), min(y for _, y in cloth)
	left, low = min(x for x, _ in cloth), max(y for _, y in cloth)
	out = {}
	for x in range(round(sx - (sx - left) * long) - 1, sx + 1):
		for y in range(sy, min(floor, round(sy + (low - sy) * long) + 1) + 1):
			at = (round(sx - (sx - x) / long), round(sy + (y - sy) / long))
			if at in cloth:
				out[(x, y)] = cloth[at]
	touches = max((y for x, y in cloth if any((x + i, y) in body for i in (1, 2))), default=0)  # Its tips hang free below this.
	for y in {y for _, y in out if y <= touches}:
		edge = max(x for x, yy in out if yy == y)
		back = next((x for x in range(edge + 1, edge + 2 + GAP) if (x, y) in body), edge)
		out.update({(x, y): min(1, out[(edge, y)]) for x in range(edge + 1, back)})
	return out


def whole(cloth):
	"""The cloth without the shreds a cut left hanging in the air."""
	left, best = set(cloth), set()
	while left:
		todo = [left.pop()]
		piece = set(todo)
		while todo:
			q = todo.pop()
			for n in ((q[0] + i, q[1] + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
				if n in left:
					left.remove(n)
					piece.add(n)
					todo.append(n)
		if len(piece) > len(best) * 0.25:
			best = best | piece if len(best) > len(piece) * 0.25 else piece
	return {q: k for q, k in cloth.items() if q in best}


def cape(grade, cloth, body, floor):
	"""{pixel: color} of a grade's cape. `cloth`: {pixel: how light it is, 0 to 3}; `body`: what of him hides it;
	`floor`: the lowest row it may reach."""
	own = OWN[grade]
	if not cloth or "cape" not in own:
		return {}
	if own.get("long", 1) != 1:
		cloth = resized(cloth, own["long"], floor, body)
	place = around_shoulder(cloth)
	if "cut" in own:
		steps = from_hem(cloth, body)
		gone = lambda k: TORN[min(len(TORN) - 1, int(k * len(TORN)))] if own["cut"] == "torn" else round(2 * abs(math.sin(math.pi * k * POINTS)))
		cloth = whole({q: k for q, k in cloth.items() if steps.get(q, 99) >= gone(place[q])})
	steps = from_hem(cloth, body)
	out = {q: own["cape"][k] for q, k in cloth.items()}
	if "patch" in own:
		out.update({q: own["patch"] for q in cloth if 0.1 < place[q] < 0.5 and 1 <= steps.get(q, 99) <= 3})
	if "ribs" in own:
		out.update({q: own["ribs"] for q in cloth if min(abs(place[q] - i / POINTS) for i in range(POINTS + 1)) < 0.045})
	for n, color in enumerate((own["hem"],) + own.get("glow", ())):
		out.update({q: color for q in cloth if steps.get(q) == n})
	return out


def scarf(grade):
	"""Its three tones, its edge and its stripes (or None)."""
	own = OWN[grade]
	tones = own.get("scarf") or (own["cape"][0], own["cape"][2], own["cape"][3])
	return tones, own.get("trim", own.get("hem")), own.get("bands")


def collar(grade):
	"""The color of his collar and of the red cloth on his armor. The game has the same list: HeroLook.OWN_COLLARS."""
	return OWN[grade].get("collar", scarf(grade)[0][1])
