"""The player character's body, read from a color-coded mannequin: which part of him every pixel of every frame is.

PixelLab animates a mannequin whose shirt, sleeves, gloves, trousers, boots and cape each have a color of their own
(pixellab/player/<animation>/). The colors survive, so they say where each part is, in front of what, and how it's
turned. player.py lays clothes on that: a piece is drawn once, on the standing body, and follows him everywhere.

A new animation is one more entry in CELLS (docs/KNIGHT.md has the recipe). Nothing in the wardrobe is drawn again.

    python3 tools/art/mannequin.py --master      writes pixellab/player/colored.png, the plain body in its colors, and
                                                 mannequin.png, which the animations start from: that body over the bald
                                                 head and the cape PixelLab drew on it
    python3 tools/art/mannequin.py --parts out.png   every cell as the script reads it, with joints and angles, to check by eye
"""

import colorsys
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "pixellab", "player")
FRAME = 64
INK = (11, 12, 16)
AT = (8, 13)  # Where the 48x48 drawings lie in a frame: their feet on row 59.
HUES = {"glove_near": 0, "boot_near": 28, "arm_near": 52, "boot_far": 90, "torso": 140, "arm_far": 180, "leg_near": 215,
	"leg_far": 265, "glove_far": 315}
# Farthest to nearest. What sticks out of a part (a skirt, a cuff) goes over the parts before it only.
ORDER = ["arm_far", "glove_far", "leg_far", "boot_far", "leg_near", "boot_near", "torso", "arm_near", "glove_near"]
# A part's axis goes from the point where it meets the first to the middle of the second (or of itself).
JOINTS = {"arm_near": ("torso", "glove_near"), "arm_far": ("torso", "glove_far"), "leg_near": ("torso", "boot_near"),
	"leg_far": ("torso", "boot_far"), "glove_near": ("arm_near", None), "glove_far": ("arm_far", None),
	"boot_near": ("leg_near", None), "boot_far": ("leg_far", None), "torso": ("head", None)}

# The frames used, as (PixelLab's animation, its frame, the weapon's angle in degrees: 0 forward, -90 up). An animation of the
# game is a list of them; a frame used twice is one cell of his sheets.
ANIMS = {
	"idle": {"cells": [("idle", n, 16) for n in range(1, 9)], "fps": 6.0, "loop": True},
	"run": {"cells": [("run", n, 10) for n in range(1, 9)], "fps": 12.0, "loop": True},
	"attack": {"cells": [("slash", 1, -120), ("slash", 3, -140), ("slash", 5, 14), ("slash", 6, 24), ("slash", 6, 24)], "fps": 20.0,
		"loop": False, "hit": 2},
	"thrust": {"cells": [("thrust", 2, -8), ("thrust", 3, -6), ("thrust", 4, -2), ("thrust", 5, -2), ("thrust", 3, -12)], "fps": 20.0,
		"loop": False, "hit": 2, "move": [-1, -2, 4, 3, 1]},
	"raise": {"cells": [("slash", 1, -110), ("slash", 2, -96), ("slash", 3, -92)], "fps": 16.0, "loop": False},
	"ram": {"cells": [("charge", n, 8) for n in (2, 4, 6)], "fps": 14.0, "loop": False},
	"hit": {"cells": [("hit", 3, 40), ("hit", 4, 34), ("hit", 6, 24)], "fps": 14.0, "loop": False},
	"death": {"cells": [("hit", 3, 40), ("death", 5, 20), ("death", 6, 34), ("death", 7, 8), ("death", 8, 4)], "fps": 9.0, "loop": False,
		"stay": True},
	"cast": {"cells": [("cast", 1, 16), ("cast", 2, 16), ("cast", 3, 16), ("cast", 4, 16), ("cast", 5, 16), ("cast", 7, 16)], "fps": 12.0,
		"loop": False},
	"sit": {"cells": [("sitting", 0, 70)], "fps": 1.0, "loop": True},
}
CELLS = list(dict.fromkeys(cell[:2] for anim in ANIMS.values() for cell in anim["cells"]))

SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))
AROUND = SIDES + ((1, 1), (1, -1), (-1, 1), (-1, -1))


def by(q, d):
	return q[0] + d[0], q[1] + d[1]


def pixels(im, at=(0, 0)):
	im = im.convert("RGBA")
	px = im.load()
	return {(x + at[0], y + at[1]): px[x, y][:3] for x in range(im.width) for y in range(im.height) if px[x, y][3] >= 128}


def picture_of(cell):
	"""The colors of a cell. Frame 0 is a picture by itself."""
	name, n = cell
	colors = picture("%s/%02d" % cell if n else name)
	if name == "sitting":  # PixelLab gave both boots one color: the one out in front is the far one.
		colors = {q: (110, 200, 24) if q[0] > 42 and part_of(c) == "boot_near" else c for q, c in colors.items()}
	return colors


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


def part_of(c):
	"""The part a mannequin's color stands for."""
	if max(c) < 48:
		return "ink"
	h, s, _ = hsv(c)
	if s < 0.13:
		return "head"
	if s < 0.5 and (h > 330 or h < 20):
		return "cape"
	return min(HUES, key=lambda n: min(abs(HUES[n] - h), 360 - abs(HUES[n] - h)))


class Pose:
	"""One frame taken apart. `part`: {pixel: part}; `shade`: {pixel: 0 to 1}; `bones`: {part: (joint, end, angle, length)}."""

	def __init__(self, colors):
		whole = groups(colors)[0]  # Bits of light and speed lines that PixelLab added lie apart from him.
		colors = {q: c for q, c in colors.items() if q in whole}
		self.part = {q: part_of(c) for q, c in colors.items()}
		self.shade = {q: sum(c) / 765 for q, c in colors.items()}
		self._settle_specks()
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


def standing():
	return Pose(picture("mannequin"))


def poses():
	"""{(animation, frame): Pose} for all of CELLS."""
	still = standing()
	out = {}
	for cell in CELLS:
		out[cell] = Pose(picture_of(cell))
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
	"""The part a pixel of the plain body (base.png, 48x48) belongs to: read off that one drawing by eye."""
	h, s, v = hsv(c)
	skin = h < 47 and s > 0.2 and v > 0.6
	if 19 <= y <= 20 and x <= 22 and not skin:
		return "arm_near"
	if y <= 20 or y <= 22 and skin:
		return "head"
	if 18 <= x <= 23 and 25 <= y <= 28:
		return "glove_near"
	if x >= 35 and 24 <= y <= 28:
		return "glove_far"
	if y <= 24 and x <= 20 or y <= 29 and x <= 17:
		return "arm_near"
	if x >= 31 and 22 <= y <= 30:
		return "arm_far"
	if y <= 31:
		return "torso"
	if y >= 39 and v < 0.36 or y >= 41:
		return "boot_near" if x <= 21 else "boot_far"
	return "leg_near" if x <= 24 else "leg_far"


def write_colored():
	"""The plain body with every part in its color, as bright as it's drawn. PixelLab gives this one a bald head and a cape."""
	out = Image.new("RGBA", (FRAME, FRAME))
	for (x, y), c in picture("base").items():
		if max(c) < 30:
			new = INK
		else:
			part = region(x, y, c)
			if part == "head":
				k = int(70 + 170 * (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / 255)
				new = (k, k, k)
			else:
				full = 0.55 if part.startswith("glove") else 0.4 if part.startswith("leg") else 0.62
				new = tuple(round(255 * k) for k in colorsys.hsv_to_rgb(HUES[part] / 360, 0.85, min(1, 0.55 + 0.45 * max(c) / 255 / full)))
		out.putpixel((x + AT[0], y + AT[1]), new + (255,))
	out.save(os.path.join(RAW, "colored.png"))


def write_master():
	"""The bald head and the cape of one drawing, behind the body of the other."""
	body, drawn = picture("colored"), picture("bald")
	mine = {q for q, c in body.items() if part_of(c) in HUES}
	out = Image.new("RGBA", (FRAME, FRAME))
	for q, c in drawn.items():
		p = part_of(c)
		if p in ("ink", "head", "cape"):
			out.putpixel(q, (INK if p == "ink" else c) + (255,))
	for q in sorted(mine):
		out.putpixel(q, body[q] + (255,))
		for d in SIDES:
			n = by(q, d)
			if n[1] > 33 and n not in mine and n in body and is_ink(body[n]):
				out.putpixel(n, INK + (255,))
	out.save(os.path.join(RAW, "mannequin.png"))


def show_parts(path):
	zoom, wide = 5, 10
	board = Image.new("RGB", (wide * FRAME * zoom, -(-len(CELLS) // wide) * FRAME * zoom), (40, 36, 48))
	draw = ImageDraw.Draw(board)
	for i, (cell, pose) in enumerate(poses().items()):
		ox, oy = i % wide * FRAME * zoom, i // wide * FRAME * zoom
		for q, p in pose.part.items():
			c = INK if p == "ink" else (215, 215, 215) if p == "head" else (255, 190, 200) if p == "cape" \
				else tuple(round(255 * k) for k in colorsys.hsv_to_rgb(HUES[p] / 360, 0.5 if q in pose.under else 0.85, 0.95))
			draw.rectangle((ox + q[0] * zoom, oy + q[1] * zoom, ox + q[0] * zoom + zoom - 1, oy + q[1] * zoom + zoom - 1), fill=c)
		for joint, tip, _, _ in pose.bones.values():
			draw.line([tuple(o + (k + 0.5) * zoom for o, k in zip((ox, oy), p)) for p in (joint, tip)], fill=(0, 0, 0), width=2)
		draw.text((ox + 4, oy + 4), "%s %d" % cell, fill="white")
	board.save(path)


if __name__ == "__main__":
	if "--master" in sys.argv:
		write_colored()
		write_master()
	elif "--parts" in sys.argv:
		show_parts(sys.argv[sys.argv.index("--parts") + 1])
	else:
		print(__doc__)
