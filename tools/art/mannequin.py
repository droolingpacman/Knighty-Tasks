"""The player character's body, read from a color-coded mannequin: which part of him every pixel of every frame is.

PixelLab animates a mannequin whose shirt, sleeves, gloves, trousers, boots and cape each have a color of their own
(pixellab/player/<animation>/). The colors survive, so they say where each part is, in front of what, and how it's
turned. player.py lays clothes on that: a piece is drawn once, on the standing body, and follows him everywhere.

A new animation is one more entry in ANIMS (docs/KNIGHT.md has the recipe). Nothing in the wardrobe is drawn again.

    python3 tools/art/mannequin.py --master      writes pixellab/player/colored.png, his body in its colors, and
                                                 mannequin.png, which the animations start from: that body over the bald
                                                 head and the cape PixelLab drew on it
    python3 tools/art/mannequin.py --parts out.png   every cell as the script reads it, with joints and angles, to check by eye
"""

import colorsys
import functools
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "pixellab", "player")
FRAME = 64
INK = (11, 12, 16)
AT = (7, 14)  # Where the 48x48 drawings lie in a frame: their feet on row 59.
HUES = {"glove_near": 0, "boot_near": 28, "arm_near": 52, "boot_far": 90, "torso": 140, "arm_far": 180, "leg_near": 215,
	"leg_far": 265, "glove_far": 315}
# Farthest to nearest. What sticks out of a part (a skirt, a cuff) goes over the parts before it only.
ORDER = ["arm_far", "glove_far", "leg_far", "boot_far", "leg_near", "boot_near", "torso", "arm_near", "glove_near"]
# A part's axis goes from the point where it meets the first to the middle of the second (or of itself).
JOINTS = {"arm_near": ("torso", "glove_near"), "arm_far": ("torso", "glove_far"), "leg_near": ("torso", "boot_near"),
	"leg_far": ("torso", "boot_far"), "glove_near": ("arm_near", None), "glove_far": ("arm_far", None),
	"boot_near": ("leg_near", None), "boot_far": ("leg_far", None), "torso": ("head", None)}


CARRY = (-140, (-8, 4), -7, True)  # A heavy weapon between blows: over his shoulder, both hands near the end of the shaft ("carried").


def drawn(name, frames, *angles, arms=None):
	"""Cells as PixelLab drew them, or with his arms' "swing" toned down (SWING). A cell is (what shows, the weapon's angle in degrees: 0 forward, -90 up), and what shows is
	(PixelLab's animation, its frame, how his arms are moved, or None). The last angle given goes on."""
	return [((name, n, arms), angles[min(i, len(angles) - 1)]) for i, n in enumerate(frames)]


def both(name, frames, *holds):
	"""The same with both hands on the shaft (hold): each of `holds` is (the weapon's angle, how far his front hand is moved, how far
	behind it his other hand grips, and True if his front fist is before his body)."""
	out = []
	for i, n in enumerate(frames):
		angle, move, *grip = holds[min(i, len(holds) - 1)]
		out.append(((name, n, (move, angle, *grip)), angle))
	return out


# An animation of the game is a list of cells; what shows twice is one cell of his sheets. "idle/two_hands" is the idle of the
# stance "two_hands" (STANCES in player.py), and an animation that a stance doesn't have is the usual one.
ANIMS = {
	"idle": {"cells": drawn("idle", range(1, 9), -58), "fps": 5.0, "loop": True},
	"run": {"cells": drawn("run", range(1, 8), -50, arms="swing"), "fps": 10.0, "loop": True},
	"attack": {"cells": drawn("slash", (3, 4, 7, 8, 8), -80, -118, 8, 16, -16), "fps": 20.0, "loop": False, "hit": 2},
	"thrust": {"cells": drawn("thrust", (1, 2, 4, 5, 7), -14, -6, 0, 0, -14), "fps": 20.0, "loop": False, "hit": 2},
	"attack_rise": {"cells": drawn("rise", (2, 3, 6, 7, 8), 40, 70, -38, -50, -58), "fps": 20.0, "loop": False, "hit": 2},
	"attack_sweep": {"cells": drawn("sweep", (1, 2, 5, 6, 7), -150, -160, 0, 8, -14), "fps": 20.0, "loop": False, "hit": 2},
	"stab_high": {"cells": drawn("stab_high", (1, 2, 4, 5, 7), 0, 12, 20, 20, -4), "fps": 20.0, "loop": False, "hit": 2},
	"stab_low": {"cells": drawn("stab_low", (1, 2, 3, 4, 7), -6, 0, 0, 0, -14), "fps": 20.0, "loop": False, "hit": 2},
	"raise": {"cells": drawn("slash", (2, 3, 4), -70, -80, -100), "fps": 16.0, "loop": False},
	"ram": {"cells": drawn("charge", (2, 3, 4), -32), "fps": 14.0, "loop": False},
	"hit": {"cells": drawn("hit", (3, 4, 5), -70, -64, -58), "fps": 14.0, "loop": False},
	"death": {"cells": drawn("hit", (3,), -70) + drawn("death", (1, 2, 4, 5), -14, 0), "fps": 9.0, "loop": False, "stay": True},
	"cast": {"cells": drawn("cast", (1, 2, 3, 4, 5, 7), -58), "fps": 12.0, "loop": False},
	"sit": {"cells": drawn("sitting", (0,), -58), "fps": 1.0, "loop": True},
	"idle/two_hands": {"cells": both("idle", range(1, 9), (-32, (-3, 1), 11)), "fps": 5.0, "loop": True},
	"run/two_hands": {"cells": both("run", range(1, 8), (-32, (-3, 1), 11)), "fps": 10.0, "loop": True},
	"attack/two_hands": {"cells": both("slash", (2, 2, 7, 8, 8), (-62, (-4, 2), 11), (-76, (-5, 0), 11), (6, (0, -2), 11), (12, (0, -1), 11),
		(-14, (-2, 0), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"thrust/two_hands": {"cells": both("thrust", (1, 2, 4, 5, 7), (-10, (0, 4), 10), (-4, (0, 4), 10), (0, (-2, 2), 11), (0, (-2, 2), 11),
		(-12, (-3, 2), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"attack_rise/two_hands": {"cells": both("rise", (2, 3, 6, 7, 8), (28, (-3, -1), 11), (40, (-3, -1), 11), (-38, (4, 10), 11), (-50, (3, 9), 11),
		(-44, (2, 7), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"attack_sweep/two_hands": {"cells": both("sweep", (1, 2, 5, 6, 7), (170, (1, 2), -9), (178, (4, 4), -9), (0, (-4, 4), 11), (8, (-4, 4), 11),
		(-14, (-2, 2), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"stab_high/two_hands": {"cells": both("stab_high", (1, 2, 4, 5, 7), (0, (2, 6), 10), (12, (1, 6), 10), (20, (-1, 1), 11), (20, (-1, 1), 11),
		(-4, (-2, 1), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"stab_low/two_hands": {"cells": both("stab_low", (1, 2, 3, 4, 7), (-6, (0, 3), 10), (0, (0, 3), 10), (0, (-3, 3), 11), (0, (-3, 3), 11),
		(-14, (-4, 3), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"raise/two_hands": {"cells": both("slash", (2,), (-62, (-4, 2), 11)) + both("slash", (2,), (-76, (-5, 0), 11)), "fps": 12.0, "loop": False},
	"ram/two_hands": {"cells": both("charge", (2, 3, 4), (-20, (-1, 0), 11)), "fps": 14.0, "loop": False},
	"hit/two_hands": {"cells": both("hit", (3, 4, 5), (-44, (-1, 1), 11), (-38, (-1, 1), 11), (-32, (-3, 1), 11)), "fps": 14.0, "loop": False},
	"idle/heavy": {"cells": both("idle", range(1, 9), CARRY), "fps": 5.0, "loop": True, "carried": True},
	"run/heavy": {"cells": both("run", range(1, 8), CARRY), "fps": 10.0, "loop": True, "carried": True},
	"attack/heavy": {"cells": drawn("smash", (1, 2, 5, 6, 7, 7, 8, 1), -118, -140, 20, 28, 28, 28, 6, -118), "fps": 20.0, "loop": False, "hit": 2},
	"attack_rise/heavy": {"cells": drawn("heave", (1, 2, 5, 6, 7, 8), 28, 12, -38, -70, -80, -118, arms="fist"), "fps": 20.0, "loop": False, "hit": 2},
	"attack_sweep/heavy": {"cells": drawn("side_swing", (2, 3, 6, 7, 8), 178, 178, 0, 8, -10) + drawn("smash", (1,), -118), "fps": 20.0, "loop": False, "hit": 2},
	"raise/heavy": {"cells": drawn("smash", (1, 2), -118, -140), "fps": 12.0, "loop": False},
	"thrust/heavy": {"cells": both("thrust", (1, 2, 4, 5, 7), (-10, (0, 4), 10), (-4, (0, 4), 10), (0, (-2, 2), 11), (0, (-2, 2), 11),
		(-12, (-3, 2), 11)), "fps": 20.0, "loop": False, "hit": 2},
	"ram/heavy": {"cells": both("charge", (2, 3, 4), CARRY), "fps": 14.0, "loop": False, "carried": True},
	"hit/heavy": {"cells": both("hit", (3, 4, 5), CARRY), "fps": 14.0, "loop": False, "carried": True},
	"idle/empty_hands": {"cells": drawn("walk", (3,), -58, arms="swing"), "fps": 1.0, "loop": True},
	"run/empty_hands": {"cells": drawn("walk", range(2, 9), -58, arms="swing"), "fps": 13.0, "loop": True},  # The camp plays it slower.
}
# Blows that take turns: the next swing or stab shows the next of these, each as the stance has it.
COMBOS = {"attack": ("attack", "attack_rise", "attack_sweep"), "stab": ("stab", "stab_high", "stab_low")}
CELLS = list(dict.fromkeys(shows for anim in ANIMS.values() for shows, _ in anim["cells"]))

SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))
AROUND = SIDES + ((1, 1), (1, -1), (-1, 1), (-1, -1))


def by(q, d):
	return q[0] + d[0], q[1] + d[1]


def pixels(im, at=(0, 0)):
	im = im.convert("RGBA")
	px = im.load()
	return {(x + at[0], y + at[1]): px[x, y][:3] for x in range(im.width) for y in range(im.height) if px[x, y][3] >= 128}


LOWER = {("run", 2): 1, ("run", 3): 2, ("run", 4): 2}  # Pixels a frame is moved down: he jogs, he doesn't hop.


UNTIDY = ("rise", "sweep", "stab_high", "smash", "side_swing", "heave")  # PixelLab left lines of speed and scraps of cape in these.


def picture_of(cell):
	"""The colors of a cell. Frame 0 is a picture by itself."""
	name, n, arms = cell
	colors = picture("%s/%02d" % (name, n) if n else name, (0, LOWER.get((name, n), 0)))
	if name == "sitting":  # PixelLab gave some of his far leg other colors, and laid a ball beside him.
		colors = {q: c for q, c in colors.items() if q[0] < 49 or q[1] < 49}
		for q, c in colors.items():
			if q[0] >= 43 and q[1] >= 44 and not is_ink(c):
				colors[q] = (118, 216, 24) if part_of(c) == "boot_near" else (112, 30, 214)
			elif q[1] >= 50 and part_of(c) in ("torso", "arm_far"):
				colors[q] = (32, 120, 240)
	if name in UNTIDY:
		x, y = middle(limb(colors, "torso"))
		loose = {q for blob in groups(limb(colors, "cape"))[1:] for q in blob if len(blob) < 6 or name != "side_swing" and q[0] > x or q[1] < y - 12}
		colors = {q: c for q, c in colors.items() if q not in loose}
		colors = {q: c for q, c in colors.items() if not is_ink(c) or any(by(q, d) in colors and not is_ink(colors[by(q, d)]) for d in AROUND)}
		# His near arm is shaded orange in places, as his boot is.
		colors.update({q: NEAR for blob in groups(limb(colors, "boot_near"))[1:] for q in blob if q[1] < y + 8})
	if arms == "fist":  # His far fist came out mostly black.
		hand = middle(limb(colors, "glove_far"))
		lay(colors, {q: (240, 38, 190) for q in stroke([hand, hand], [2.3, 2.3])}, lambda q: part_of(colors.get(q, INK)) not in ("glove_near", "arm_near", "head"))
		return colors
	return swing(colors, name) if arms == "swing" else hold(colors, *arms) if arms else colors


CHEST, NEAR, FIST = (24, 236, 92), (250, 217, 37), (240, 34, 34)


def limb(colors, *names):
	return {q for q, c in colors.items() if part_of(c) in names}


def rim(colors, shape):
	"""The lines round a shape."""
	return {by(q, d) for q in shape for d in AROUND if by(q, d) in colors and part_of(colors[by(q, d)]) == "ink"}


def near_arm(colors):
	"""Where his near arm is drawn: (its pixels, its shoulder, the middle of its fist)."""
	near = groups(limb(colors, "arm_near", "glove_near"))[0]
	top = min(y for _, y in near)
	return near, (middle(q for q in near if q[1] < top + 5)[0], top + 3.5), middle(q for q in near if part_of(colors[q]) == "glove_near")


def with_near(colors, arm):
	"""The picture with another near arm, {pixel: color}, and his body or his cape where the old one was. Everything he wears follows,
	as it follows any arm."""
	near, _, _ = near_arm(colors)
	out = dict(colors)
	low = {q: colors[q] for q in limb(colors, "leg_near", "leg_far", "boot_near", "boot_far", "torso")}
	hip = min(y for x, y in low if part_of(low[(x, y)]).startswith("leg"))
	cape = limb(colors, "cape")
	for q in near | {q for q in rim(colors, near) if all(by(q, d) in colors for d in SIDES)}:
		behind = cape and q[0] < min((x for x, y in arm if y == q[1]), default=0)
		out[q] = colors[nearest(cape, q)] if behind else CHEST if q[1] < hip else low[nearest(low, q)]
	head, scarf = limb(colors, "head"), limb(colors, "scarf")
	lay(out, arm, lambda q: q not in head and (q not in scarf or arm.get(q) == FIST))
	return out


def reaching(shoulder, hand):
	"""A near arm drawn from its shoulder to its fist."""
	long = math.dist(shoulder, hand)
	bend = max(0.0, 13 - long) * 0.6 + 1  # The elbow hangs below the straight line.
	elbow = ((shoulder[0] + hand[0]) / 2 - bend * (hand[1] - shoulder[1]) / long * 0.6, (shoulder[1] + hand[1]) / 2 + bend)
	sleeve = stroke([shoulder, elbow, hand], [3.8, 2.9, 2.0])
	under = tuple(round(c * 0.62) for c in NEAR)  # Its lower side lies in shadow.
	return {**{q: NEAR if (q[0], q[1] + 2) in sleeve else under for q in sleeve}, **{q: FIST for q in stroke([hand, hand], [2.3, 2.3])}}


def without_far(colors):
	"""The picture without his far arm, and that arm's pixels."""
	far = limb(colors, "arm_far", "glove_far")
	solid = limb(colors, "torso", "scarf", "head", "cape", "leg_far", "leg_near")
	return {q: c for q, c in colors.items() if q not in far and (q not in rim(colors, far) or any(by(q, d) in solid for d in SIDES))}, far


def hold(colors, move, angle, behind, before=False):
	"""Both his hands on a shaft: the front fist moved a little, and the near one `behind` pixels further down the shaft."""
	out, far = without_far(colors)
	arm, fist = limb(colors, "arm_far"), limb(colors, "glove_far")
	front = {by(q, move): colors[q] for q in fist}
	to = middle(front)
	reach = {q: colors[nearest(arm, q)] for q in stroke([(min(x for x, _ in far) + 1, middle(arm)[1]), to], [2.2, 2.0])} if arm else {}
	lay(out, {**reach, **front}, lambda q: q not in out or q in far)
	if before:
		lay(out, front, lambda q: True)
	a = math.radians(angle)
	return with_near(out, reaching(near_arm(colors)[1], (to[0] - behind * math.cos(a), to[1] - behind * math.sin(a))))


# How far his arms swing in an animation, as a part of how far PixelLab swung them.
SWING = {"run": 0.7, "walk": 0.7}


@functools.cache
def rest(name):
	"""The middle of a swing, over all the frames used: (his shoulder's column, his fist from his shoulder, his far fist's column)."""
	frames = [picture_of((name, n, None)) for shows, n, _ in CELLS if shows == name and _ == "swing"]
	near = [near_arm(f)[1:] for f in frames]
	far = [middle(limb(f, "glove_far"))[0] for f in frames if limb(f, "glove_far")]
	return middle(s for s, _ in near)[0], middle((h[0] - s[0], h[1] - s[1]) for s, h in near), sum(far) / len(far)


def swing(colors, name):
	"""His arms nearer to the middle of their swing (SWING)."""
	part = SWING[name]
	near, (x, y), hand = near_arm(colors)
	near |= {q for q in rim(colors, near) if sum(by(q, d) in near for d in AROUND) > 4}  # With the lines inside it.
	near = {q: colors[q] for q in near}
	column, (rx, ry), far_column = rest(name)
	if name == "walk":  # Running, his far hand holds the weapon.
		out, far = without_far(colors)
		if limb(colors, "glove_far"):
			top, low = min(y for _, y in far), middle(limb(colors, "glove_far"))
			moved = lambda y: round((far_column - low[0]) * (1 - part) * min(1, (y - top) / max(1, low[1] - top)))
			lay(out, {(x + moved(y), y): colors[(x, y)] for x, y in far}, lambda q: q not in out or q in far)
			colors = out
	step = (column - x) * (1 - part)
	fist = (rx - (hand[0] - x)) * (1 - part), (ry - (hand[1] - y)) * (1 - part)
	arm = {}
	for u in range(min(u for u, _ in near) - 4, max(u for u, _ in near) + 5):
		for v in range(min(v for _, v in near) - 3, max(v for _, v in near) + 4):
			k = min(1.0, max(0.0, (v - y) / (hand[1] - y)))  # The nearer to his fist, the further it's moved.
			q = (u - round(step + fist[0] * k), v - round(fist[1] * k))
			if q in near:
				arm[(u, v)] = near[q]
	return with_near(colors, arm)


def stroke(points, wide):
	"""The pixels of a thick line through `points`, `wide` to each side at each of them."""
	out = set()
	for (p, r), (q, s) in zip(list(zip(points, wide)), list(zip(points, wide))[1:]):
		steps = max(1, round(math.dist(p, q) * 3))
		for i in range(steps + 1):
			k = i / steps
			x, y, reach = p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k, r + (s - r) * k
			out |= {(u, v) for u in range(math.floor(x - reach), math.ceil(x + reach) + 1) for v in range(math.floor(y - reach), math.ceil(y + reach) + 1)
				if math.dist((u, v), (x, y)) <= reach}
	return out


def lay(out, shape, may):
	"""Puts a limb over a picture with a line round it, on the pixels it `may` cover."""
	shape = {q: c for q, c in shape.items() if may(q)}
	for q in shape:
		for d in SIDES:
			if by(q, d) not in shape and may(by(q, d)):
				out[by(q, d)] = INK
	out.update(shape)


def picture(name, at=(0, 0)):
	return pixels(Image.open(os.path.join(RAW, name + ".png")), at)


def hsv(c):
	h, s, v = colorsys.rgb_to_hsv(*[k / 255 for k in c])
	return h * 360, s, v


def is_ink(c):
	return max(c) < 36


def groups(todo):
	"""Connected groups (corners count), largest first."""
	todo, found = set(todo), []
	while todo:
		stack = [todo.pop()]
		blob = set(stack)
		while stack:
			q = stack.pop()
			for d in AROUND:
				n = by(q, d)
				if n in todo:
					todo.remove(n)
					blob.add(n)
					stack.append(n)
		found.append(blob)
	return sorted(found, key=lambda b: (-len(b), min(b)))


def middle(points):
	points = list(points)
	return sum(x for x, _ in points) / len(points), sum(y for _, y in points) / len(points)


def apart(p, q):
	return (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2


def nearest(points, to):
	return min(points, key=lambda p: (apart(p, to), p))


@functools.cache
def part_of(c):
	"""The part a mannequin's color stands for."""
	if max(c) < 48:
		return "ink"
	h, s, _ = hsv(c)
	if s < 0.13:
		return "head"
	if s < 0.5 and (h > 330 or h < 20):
		return "cape"
	if s < 0.6 and 190 < h < 232:
		return "scarf"
	return min(HUES, key=lambda n: min(abs(HUES[n] - h), 360 - abs(HUES[n] - h)))


class Pose:
	"""One frame taken apart. `part`: {pixel: part}; `shade`: {pixel: 0 to 1}; `bones`: {part: (joint, end, angle, length)}."""

	def __init__(self, colors):
		whole = groups(colors)[0]  # Bits of light and speed lines that PixelLab added lie apart from him.
		colors = {q: c for q, c in colors.items() if q in whole}
		self.part = {q: part_of(c) for q, c in colors.items()}
		self.shade = {q: sum(c) / 765 for q, c in colors.items()}
		self._settle_specks()
		self._trim_cape()
		self._close_gaps()
		self.of = {}
		for q, p in self.part.items():
			self.of.setdefault(p, set()).add(q)
		self.bones = {}
		for p, (start, end) in JOINTS.items():
			if p in self.of:
				self.bones[p] = self._bone(p, start, end)

	def _settle_specks(self):
		"""A few pixels of a part's color away from it are noise: they become what's around them."""
		for p in sorted(set(self.part.values()) - {"ink"}):
			for blob in groups(q for q, k in self.part.items() if k == p)[1:]:
				if len(blob) < (12 if p == "head" else 4):
					for q in sorted(blob):
						near = [self.part[by(q, d)] for d in AROUND if self.part.get(by(q, d), "ink") not in ("ink", p)]
						self.part[q] = max(sorted(set(near)), key=near.count) if near else "ink"

	def _trim_cape(self):
		"""The cape ends in cloth, not in a thread one pixel high."""
		cape = {q for q, p in self.part.items() if p == "cape"}
		for x in sorted({x for x, _ in cape}):
			thread = [q for q in cape if q[0] == x]
			if len(thread) > 1:
				break
			for q in thread:
				self.part[q] = "ink"

	def _close_gaps(self):
		"""Straps of the cape across his shoulders: his body goes on beneath them."""
		body = {q for q, p in self.part.items() if p in ("torso", "arm_near", "arm_far")}
		solid = body | {q for q, p in self.part.items() if p == "head"}
		self.under = {}
		for q in [q for q, p in self.part.items() if p == "cape"]:
			for a, b in (((1, 0), (-1, 0)), ((0, 1), (0, -1))):
				if all(any((q[0] + d[0] * i, q[1] + d[1] * i) in solid for i in range(1, 4)) for d in (a, b)):
					self.under[q] = self.part[nearest(body, q)]
		self.part.update(self.under)

	def uncover(self, still):
		"""Where the cape swings in front of him: his body as it stands, turned the way it is here."""
		for part in ("torso", "leg_near"):
			if part in self.bones:
				for q in [q for q, p in self.part.items() if p == "cape"]:
					x, y = back(self, still, part, q)
					if (round(x), round(y)) in still.of[part]:
						self.part[q] = self.under[q] = part

	def _bone(self, p, start, end):
		mine = self.of[p]
		if start == "torso" and "torso" in self.of:
			torso = self.of["torso"]
			head = middle(self.of["head"])
			far = sorted(torso, key=lambda q: (apart(q, head), q))
			third = max(1, len(far) // 3)
			to = middle(far[:third] if p.startswith("arm") else far[-third:])
		else:
			to = middle(self.of.get(start, mine))
		joint = middle(sorted(mine, key=lambda q: (apart(q, to), q))[:max(2, len(mine) // 6)])
		tip = middle(self.of[end]) if end in self.of else middle(mine)
		if apart(joint, tip) < 1:
			tip = (joint[0], joint[1] + 1)
		return joint, tip, math.atan2(tip[1] - joint[1], tip[0] - joint[0]), math.dist(joint, tip)


def carries(cell):
	"""Whether he has a weapon over his shoulder in a cell (CARRY)."""
	return isinstance(cell[2], tuple) and cell[2][1:] == (CARRY[0], *CARRY[2:])


def standing():
	return Pose(picture("mannequin"))


def poses():
	"""{what shows: Pose} for all of CELLS."""
	still = standing()
	out = {}
	for cell in CELLS:
		out[cell] = Pose(picture_of(cell))
		if carries(cell):  # Folded on his chest, his arm is too short to measure: from its top to his fist.
			arm, hand = out[cell].of["arm_near"], middle(out[cell].of["glove_near"])
			top = min(y for _, y in arm)
			joint = middle(q for q in arm if q[1] < top + 5)
			out[cell].bones["arm_near"] = joint, hand, math.atan2(hand[1] - joint[1], hand[0] - joint[0]), math.dist(joint, hand)
		out[cell].uncover(still)
	return out


def back(pose, still, part, q):
	"""Where a pixel of a part is on the standing body: turned back, and for a limb shortened to its length there."""
	joint, _, angle, length = pose.bones[part]
	joint0, _, angle0, length0 = still.bones[part]
	x, y = q[0] - joint[0], q[1] - joint[1]
	along = x * math.cos(angle) + y * math.sin(angle)
	across = -x * math.sin(angle) + y * math.cos(angle)
	if JOINTS[part][1]:
		along *= length0 / length
	return (joint0[0] + along * math.cos(angle0) - across * math.sin(angle0),
		joint0[1] + along * math.sin(angle0) + across * math.cos(angle0))


def region(x, y, c):
	"""The part a pixel of his standing body (base.png, 48x48) belongs to: read off that one drawing by eye."""
	h, s, _ = hsv(c)
	red = (h >= 325 or h < 8) and s > 0.55
	if red and (y <= 24 and x <= 24 or 20 <= y <= 27 and x >= 23):
		return "scarf"
	if red and x <= 24 and y >= 25:
		return "cape"
	if y <= 21 or y == 22 and 28 <= x <= 33:
		return "head"
	if x >= 39 and 25 <= y <= 31:
		return "glove_far"
	if x >= 34 and 25 <= y <= 30:
		return "arm_far"
	if 22 <= x <= 26 and 30 <= y <= 33:
		return "glove_near"
	if x <= 24 and y <= 33:
		return "arm_near"
	if y <= 33:
		return "torso"
	if y >= 41 and x <= 23:
		return "boot_near"
	if y >= 40 and x >= 27:
		return "boot_far"
	return "leg_near" if x <= 23 or x == 24 and y < 37 else "leg_far"


def write_colored():
	"""His body with every part in its color, as bright as it's drawn. PixelLab gives this one a bald head."""
	out = Image.new("RGBA", (FRAME, FRAME))
	for (x, y), c in picture("base").items():
		part, k = region(x, y, c), max(c) / 255
		if max(c) < 30:
			new = INK
		elif part == "head":
			new = (int(120 + 100 * k),) * 3
		elif part == "cape":
			new = (252, 192, 204) if k > 0.55 else (228, 144, 156)
		elif part == "scarf":
			new = (176, 214, 250) if k > 0.5 else (130, 170, 214)
		else:
			new = tuple(round(255 * t) for t in colorsys.hsv_to_rgb(HUES[part] / 360, 0.85, min(1, 0.68 + 0.4 * k)))
		out.putpixel((x + AT[0], y + AT[1]), new + (255,))
	out.save(os.path.join(RAW, "colored.png"))


# Small parts are filled in whole, so that PixelLab keeps them: (left, top, right, bottom) on the 48x48 drawing.
SOLID = (((40, 27, 42, 30), (240, 38, 190)), ((29, 41, 34, 42), (118, 216, 24)), ((24, 37, 29, 38), (112, 30, 214)))


def write_master():
	"""The bald head of one drawing on the body of the other, with fewer lines inside each part."""
	drawn, bald = picture("colored"), picture("bald")
	out = {q: c for q, c in drawn.items() if part_of(c) not in ("head", "ink") or q[1] >= AT[1] + 24}
	out.update({q: INK if is_ink(c) else c for q, c in bald.items() if q not in out and part_of(c) in ("ink", "head")})
	for (left, top, right, bottom), c in SOLID:
		out.update({(x + AT[0], y + AT[1]): c for x in range(left, right + 1) for y in range(top, bottom + 1)})
	for _ in range(2):
		for q in sorted(out):
			beside = [out.get(by(q, d)) for d in AROUND]
			if is_ink(out[q]) and None not in beside:
				parts = [part_of(c) for c in beside]
				for p in sorted(set(parts) - {"ink", "head"}):
					if parts.count(p) >= 5:
						out[q] = beside[parts.index(p)]
	im = Image.new("RGBA", (FRAME, FRAME))
	for q, c in out.items():
		im.putpixel(q, tuple(c) + (255,))
	im.save(os.path.join(RAW, "mannequin.png"))


def show_parts(path):
	zoom, wide = 5, 10
	board = Image.new("RGB", (wide * FRAME * zoom, -(-len(CELLS) // wide) * FRAME * zoom), (40, 36, 48))
	draw = ImageDraw.Draw(board)
	for i, (cell, pose) in enumerate(poses().items()):
		ox, oy = i % wide * FRAME * zoom, i // wide * FRAME * zoom
		for q, p in pose.part.items():
			c = INK if p == "ink" else (215, 215, 215) if p == "head" else (255, 190, 200) if p == "cape" else (176, 214, 250) if p == "scarf" \
				else tuple(round(255 * k) for k in colorsys.hsv_to_rgb(HUES[p] / 360, 0.5 if q in pose.under else 0.85, 0.95))
			draw.rectangle((ox + q[0] * zoom, oy + q[1] * zoom, ox + q[0] * zoom + zoom - 1, oy + q[1] * zoom + zoom - 1), fill=c)
		for joint, tip, _, _ in pose.bones.values():
			draw.line([tuple(o + (k + 0.5) * zoom for o, k in zip((ox, oy), p)) for p in (joint, tip)], fill=(0, 0, 0), width=2)
		draw.text((ox + 4, oy + 4), "%s %d%s" % (*cell[:2], " %s" % (cell[2] if cell[2] == "swing" else "held") if cell[2] else ""), fill="white")
	board.save(path)


if __name__ == "__main__":
	if "--master" in sys.argv:
		write_colored()
		write_master()
	elif "--parts" in sys.argv:
		show_parts(sys.argv[sys.argv.index("--parts") + 1])
	else:
		print(__doc__)
