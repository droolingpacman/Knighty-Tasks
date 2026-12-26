"""The player character's wardrobe: every piece he can wear, in every pose, from one drawing each.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/player.py [piece ...]

A piece is one 48x48 picture: PixelLab dresses his standing body (pixellab/player/base.png) in it, as an edit, so
nothing else moves (images.json "clothes" and "hair"). mannequin.py knows which part of him each pixel lies on, and here
each part's bit of the drawing is laid on that part in all of his poses. So a piece can't flicker, and a new pose
costs nothing.

Everything is written to assets/sprites/player/, a folder per slot (SLOTS), a sheet per piece, all indexed like his old
ones (characters.index_hero) with the palette beside it (.json). rig.json tells the game about slots and animations.
A piece fills every slot that has a sheet of its name (HeroLook.sheets).
"""

import json
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

import capes
import characters
import mannequin as body
import weapons
from mannequin import AT, CELLS, FRAME, INK, ORDER, by, hsv, is_ink

OUT = os.path.join(characters.ROOT, "assets", "sprites", "player")
RAW = body.RAW
COLS = 8
ROWS = -(-len(CELLS) // COLS)
# Bottom to top. "shoulder" is the plate over his near arm, "hand" his far glove, closed over the weapon's grip.
SLOTS = ["cape", "legs", "boots", "body", "arms", "gloves", "scarf", "face", "hair", "gear", "shoulder", "arc", "weapon", "hand"]
# With a weapon over his shoulder: on the plate, and behind his scarf and head.
CARRIED = ["cape", "legs", "boots", "body", "arms", "gloves", "shoulder", "weapon", "hand", "scarf", "face", "hair", "gear", "arc"]
CARRY_BACK = 11  # How far a carried weapon is slid back through his hands, so that its head clears his shoulder.
SLOT_OF = {"arm_far": "arms", "arm_near": "arms", "glove_far": "hand", "glove_near": "gloves", "leg_far": "legs", "leg_near": "legs",
	"boot_far": "boots", "boot_near": "boots", "torso": "body"}
SHOULDER = (28.0, 38.2), (5.6, 4.6)  # Where a shoulder plate lies on the standing body: its middle, and how far it reaches.
RISES = 16  # How far behind the shoulder a plate's spikes or wings may reach. Above it, nothing else is there.
PLATE_TURN = 0.5  # How much of his arm's turn the plate on it follows.
PLATE_CARRIED = -60  # And with a weapon over that shoulder: tipped back, so that its wing or horn shows below the shaft.
STRIDE = ("run", 5, "swing")  # The pose of an armor's second drawing: his arm is back and his chest shows.
SHADOW = 0.3  # How much of him lies in shadow.
BOOTS = AT[1] + 40  # The row his boots start at.
BANDS = 3  # How much more a step along a limb counts than one across it, when a hidden part of the clothes is made up.
CAPE_TONES = ((74, 12, 28), (118, 20, 34), (168, 34, 42), (208, 66, 56))  # Dark to light: deep folds, folds, cloth, and where light falls.
ANCHOR = 33
WEAPON_CELL = 96
HEAD_END = AT[1] + 22  # The row below his chin.
FACE = AT[1] + 17  # The row of his brow: below it his own face stays, whatever hair he has.


def at_frame(name):
	return body.picture(name, AT)


class Wardrobe:
	"""What every piece is cut from: his standing body, and the poses."""

	def __init__(self):
		self.still = body.standing()
		self.poses = body.poses()
		self.plain = at_frame("base")
		self.colored = colored = body.picture("colored")
		self.mine = {q: body.part_of(c) for q, c in colored.items() if body.part_of(c) in SLOT_OF}
		self.scarf = {q for q, c in colored.items() if body.part_of(c) == "scarf"}
		skull = {q for q, c in colored.items() if body.part_of(c) == "head"}
		self.head = {q: c for q, c in self.plain.items() if q in skull or is_ink(c) and q[1] <= HEAD_END and any(by(q, d) in skull for d in body.AROUND)}
		self.head = {q: self.head[q] for q in body.groups(self.head)[0]}
		face, _ = split_head(self.head)
		self.face = {q: c for q, c in face.items() if not is_ink(c)}
		self.dark = {}  # How dark the shadow on each part is on the mannequin.
		for p in ORDER:
			tones = sorted(pose.shade[q] for pose in self.poses.values() for q in pose.of.get(p, ()) if pose.part[q] == p)
			self.dark[p] = tones[int(len(tones) * SHADOW)]
		self.turns = {cell: self._head_turn(pose) for cell, pose in self.poses.items()}

		self.faces = {}  # Where his face is in each pose: nothing on his shoulders may hide it.
		for cell in self.poses:
			turn, dx, dy = self.turns[cell]
			self.faces[cell] = {(x + dx, y + dy) for x, y in spin(self.face, turn, body.middle(self.still.of["head"]))}

	def _head_turn(self, pose):
		"""How the head is moved and turned in a pose: (turn in degrees, dx, dy), by laying the bald head over it."""
		here = {q: pose.shade[q] for q in pose.of["head"]}
		mine = self.still.of["head"]
		skull = {q: self.still.shade[q] for q in mine}
		dark = {q for q, p in self.still.part.items() if p == "ink" and all(body.by(q, d) in self.still.part for d in body.AROUND) and q[1] < HEAD_END}
		skull.update({q: 0.0 for q in dark if min(body.apart(q, m) for m in mine) <= 2})
		best = None
		cx, cy = body.middle(mine)
		hx, hy = body.middle(here)
		eyes = {q for q, p in pose.part.items() if p == "ink"}
		raised = reaches_up(pose)  # Then his arms hide some of his head, and he looks up at what he lifts.
		for turn in (0, -15, -30) if raised else (0, -15, -30, -45, -60, -75, -90, 15, 30):
			spun = spin(skull, turn, (cx, cy))
			for dx in range(round(hx - cx) - 2, round(hx - cx) + 3):
				for dy in range(round(hy - cy) - 2, round(hy - cy) + 3):
					miss = 0.0
					for (x, y), k in spun.items():
						q = (x + dx, y + dy)
						miss += abs(here[q] - k) if q in here else 0.2 if raised and not before_head(pose, q) else (0.9 if k > 0 else 0.0) if q in eyes else 1.0
					miss += abs(turn) * 0.02
					if best is None or miss < best[0]:
						best = (miss, turn, dx, dy)
		return best[1:]


def spin(shape, turn, center):
	"""A drawing turned about a point, without new colors: each pixel is looked up in it at three times its size."""
	if not turn:
		return dict(shape)
	big = {}
	for (x, y), c in shape.items():  # Scale3x, so slanted lines stay lines.
		n = [[shape.get((x + i, y + j)) for i in (-1, 0, 1)] for j in (-1, 0, 1)]
		up, left, right, down = n[0][1], n[1][0], n[1][2], n[2][1]
		for j in range(3):
			for i in range(3):
				big[(x * 3 + i, y * 3 + j)] = c
		if up == left and up is not None and left != down and up != right:
			big[(x * 3, y * 3)] = left
		if up == right and up is not None and up != left and right != down:
			big[(x * 3 + 2, y * 3)] = right
		if down == left and down is not None and down != right and left != up:
			big[(x * 3, y * 3 + 2)] = left
		if down == right and down is not None and right != up and down != left:
			big[(x * 3 + 2, y * 3 + 2)] = right
	a = math.radians(-turn)
	cx, cy = center
	reach = 26
	out = {}
	for x in range(round(cx) - reach, round(cx) + reach + 1):
		for y in range(round(cy) - reach, round(cy) + reach + 1):
			px, py = x - cx, y - cy
			sx, sy = cx + px * math.cos(a) - py * math.sin(a), cy + px * math.sin(a) + py * math.cos(a)
			c = big.get((math.floor((sx + 0.5) * 3), math.floor((sy + 0.5) * 3)))
			if c is not None:
				out[(x, y)] = c
	return out


def alike(a, b):
	"""Whether a pixel is as it was: PixelLab gives back what it didn't mean to change in slightly other colors."""
	return a is not None and max(abs(i - j) for i, j in zip(a, b)) < 14


def is_crimson(c):
	"""His scarf and cape as PixelLab draws them."""
	h, s, v = hsv(c)
	return (h >= 325 or h < 8) and s > 0.55


def is_skin(c):
	h, s, v = hsv(c)
	return h < 38 and 0.15 < s < 0.62 and v > 0.78


def outlined(shape, taken=()):
	"""Ink around a shape, but not over `taken`."""
	out = dict(shape)
	for q, c in shape.items():
		if not is_ink(c):
			for d in body.SIDES:
				if by(q, d) not in out and by(q, d) not in taken:
					out[by(q, d)] = INK
	return out


class Stride:
	"""The second drawing of an armor: his whole chest and belt, in mid-stride. As he stands, his arm hides most of them."""

	def __init__(self, wardrobe, name):
		self.pose = pose = wardrobe.poses[STRIDE]
		drawn = at_frame(name)
		body_parts = {q: p for q, p in pose.part.items() if p == "torso" or p.startswith("leg")}
		self.on = {q: drawn[q] for q, p in body_parts.items() if p == "torso" and q in drawn}
		self.beyond = {}
		top = max(y for _, y in pose.of["scarf"])
		for q, c in drawn.items():
			if q[1] <= top or q[1] >= BOOTS or pose.part.get(q, "ink") != "ink":
				continue
			if is_ink(c) and not any(by(q, d) in drawn and by(q, d) not in pose.part and not is_ink(drawn[by(q, d)]) for d in body.SIDES):
				continue
			if is_crimson(c) and any(pose.part.get(by(q, d)) == "cape" for d in body.AROUND):
				continue
			beside = body.nearest(body_parts, q)
			if body_parts[beside] == "torso" and body.apart(beside, q) <= 7:
				self.beyond[q] = c


class Clothes:
	"""One drawing of clothes, cut into the bits that lie on each part and those that stick out beyond it."""

	def __init__(self, wardrobe, name):
		self.w = wardrobe
		drawn = at_frame(name)
		mine = wardrobe.mine
		self.on = {p: {} for p in ORDER}
		self.beyond = {p: {} for p in ORDER}
		self.plate = {}
		for q, c in drawn.items():
			if q in wardrobe.head and (q[1] < AT[1] + 16 or alike(wardrobe.plain.get(q), c) or head_material(c) in ("hair", "skin", "eyes")):
				continue
			if q in mine:
				self.on[mine[q]][q] = c
				continue
			if alike(wardrobe.plain.get(q), c) or q in wardrobe.scarf or body.part_of(wardrobe.colored.get(q, INK)) == "cape" or is_crimson(c):
				continue
			if is_ink(c) and not any(by(q, d) in drawn and by(q, d) not in mine and not is_ink(drawn[by(q, d)]) for d in body.SIDES):
				continue  # His own outline, which every pose has already.
			beside = body.nearest(mine, q)
			if mine[beside].startswith(("glove", "boot")) and (body.apart(beside, q) > 2 or q[1] < BOOTS):  # A skirt or a sleeve, not the glove or the boot.
				beside = body.nearest([p for p in mine if not mine[p].startswith(("glove", "boot"))], q)
			self.beyond[mine[beside]][q] = c
		self._cut_plate(drawn)
		self.stride = Stride(wardrobe, name + "_stride") if os.path.exists(os.path.join(RAW, name + "_stride.png")) else None
		self.best = {}
		self.filler = {p: self._cloth_of(p) for p in ORDER}

	def _cloth_of(self, part):
		"""What a part is mostly made of, for where it shows more than the drawing does: no lines, and no thin bright trim."""
		cloth = {q: c for q, c in self.on[part].items() if not is_ink(c)}
		bright = {q for q, c in cloth.items() if hsv(c)[1] > 0.6 and hsv(c)[2] > 0.55}
		if len(bright) < len(cloth) * 0.6:
			cloth = {q: c for q, c in cloth.items() if q not in bright}
		used = list(cloth.values())
		cloth = {q: c for q, c in cloth.items() if used.count(c) > 1} or cloth  # One odd pixel mustn't become a patch.
		return cloth or self.on[part]

	def _cut_plate(self, drawn):
		"""The shoulder plate: what lies around his near shoulder, as one solid thing in front of his hair."""
		(cx, cy), (rx, ry) = SHOULDER
		head, plain = self.w.head, self.w.plain
		bald = sum(q in head and head_material(c) == "hair" for q, c in drawn.items()) < len(head) / 4  # Some are drawn without his hair, which hides less.
		his = lambda q, c: q in head and (alike(plain[q], c) or is_skin(c) or not bald and head_material(c))
		near = {q for q, c in drawn.items() if (((q[0] - cx) / rx) ** 2 + ((q[1] - cy) / ry) ** 2 <= 1 or q[1] <= cy and cx - RISES <= q[0] <= cx + rx)
			and self.w.mine.get(q, "arm_near") == "arm_near" and not his(q, c) and not (is_crimson(c) and (q in self.w.scarf or alike(plain.get(q), c)))}
		near = {q for q in near if not is_ink(drawn[q]) or any(by(q, d) in near and not is_ink(drawn[by(q, d)]) for d in body.SIDES)}
		blob = body.groups(near)
		self.plate = {q: drawn[q] for q in blob[0]} if blob else {}
		for q in self.plate:
			for p in ORDER:
				self.beyond[p].pop(q, None)
		bare = {q: c for q, c in self.on["arm_near"].items() if q not in self.plate}
		if any(not is_ink(c) for c in bare.values()):  # The plate moves by itself, so the arm mustn't show it a second time.
			self.on["arm_near"] = bare

	def source(self, cell, part):
		"""Which drawing a part is cut from in a pose: (its pose, what's on the part, what sticks out). The one that shows more of him over the
		whole animation, so that nothing on his chest jumps from one frame to the next."""
		still = self.w.still, self.on[part], self.beyond[part]
		if self.stride is None or part != "torso":
			return still
		if cell[0] not in self.best:
			stride = self.stride.pose, self.stride.on
			seen = [0, 0]
			for pose in [pose for c, pose in self.w.poses.items() if c[0] == cell[0]]:
				for i, (drawn, on) in enumerate([(self.w.still, self.on["torso"]), stride]):
					for q in pose.of.get("torso", ()):
						at = body.back(pose, drawn, "torso", q)
						seen[i] += (round(at[0]), round(at[1])) in on
			self.best[cell[0]] = seen[0] < seen[1] * 0.8
		return (self.stride.pose, self.stride.on, self.stride.beyond) if self.best[cell[0]] else still

	def shaded(self, part, c, k):
		"""A made-up pixel of cloth or plate gets the light the pose has there (`k`), in the tones the drawing has."""
		if k > self.w.dark[part]:
			return c
		h, _, v = hsv(c)
		tones = [t for t in set(self.on[part].values()) if not is_ink(t) and 0.5 * v < hsv(t)[2] < 0.88 * v and (hsv(t)[1] < 0.2 or abs(hsv(t)[0] - h) < 25)]
		return max(tones, key=lambda t: (hsv(t)[2], t)) if tones else tuple(round(t * 0.74) for t in c)

	def color(self, part, at, k=1.0, source=None, relit=False):
		pose, cloth, _ = source or (self.w.still, self.on[part], None)
		q = (round(at[0]), round(at[1]))
		if q in cloth:
			return self.shaded(part, cloth[q], k) if relit and not is_ink(cloth[q]) else cloth[q]
		if part == "arm_far" and self.on["arm_near"]:  # Little of it shows as he stands: the rest is like the near one.
			(x, y), (x0, y0) = (self.w.still.bones[p][0] for p in ("arm_near", part))
			part, at = "arm_near", (at[0] + x - x0, at[1] + y - y0)
		filler = self.filler[part] if pose is self.w.still else {q: c for q, c in cloth.items() if not is_ink(c)}
		turn = pose.bones[part][2]
		along, over = (math.cos(turn), math.sin(turn)), (-math.sin(turn), math.cos(turn))
		def off(p):  # The same height on the limb first, so a belt or a plate goes on round him.
			x, y = p[0] - at[0], p[1] - at[1]
			return abs(x * along[0] + y * along[1]) * BANDS + abs(x * over[0] + y * over[1]), p
		return self.shaded(part, filler[min(filler, key=off)], k)

	def slots(self, cell):
		"""{slot: {pixel: color}} for a pose."""
		pose = self.w.poses[cell]
		out = {slot: {} for slot in SLOTS}
		held = cell[2] and cell[2] != "swing"
		slot_of = {**SLOT_OF, "glove_near": "hand"} if held else SLOT_OF  # Both his fists close over the shaft.
		rank = {p: i for i, p in enumerate(ORDER)}
		for q, p in pose.part.items():
			if p in SLOT_OF and self.on[p]:
				source = self.source(cell, p)
				at = body.back(pose, source[0], p, q)
				out[slot_of[p]][q] = self.color(p, at, pose.shade[q], source, held and p == "arm_near")  # That arm is laid anew: its light too.
			elif p == "ink":  # A line between two parts goes with the nearer one.
				beside = [pose.part[by(q, d)] for d in body.AROUND if pose.part.get(by(q, d)) in rank]
				if beside:
					out[slot_of[max(beside, key=rank.get)]][q] = INK
		for i, p in enumerate(ORDER):
			drawn, _, beyond = self.source(cell, p)
			if p not in pose.bones or not beyond:
				continue
			grown = {}
			xs, ys = zip(*pose.of[p])
			for x in range(min(xs) - 9, max(xs) + 10):
				for y in range(min(ys) - 9, max(ys) + 10):
					at = body.back(pose, drawn, p, (x, y))
					c = beyond.get((round(at[0]), round(at[1])))
					if c and not (p.startswith("boot") and y > max(ys)) and self._free(pose, (x, y), i, rank):
						grown[(x, y)] = c
			near = {(x + i, y + j) for x, y in pose.of[p] for i in range(-2, 3) for j in range(-2, 3)}
			grown = {q: grown[q] for blob in body.groups(k for k, c in grown.items() if not is_ink(c)) if len(blob) > 2 and blob & near
				for q in blob | {by(k, d) for k in blob for d in body.SIDES if is_ink(grown.get(by(k, d), (99, 99, 99)))}}  # Nothing loose.
			taken = {q for q, k in pose.part.items() if k in rank or k == "head"}
			out[slot_of[p]].update(outlined(grown, taken))
		if self.plate and "arm_near" in pose.of:  # It sits on his shoulder, and goes and turns with that arm.
			raised = reaches_up(pose)
			joint0, joint = top_of(self.w.still.of["arm_near"]), top_of(pose.of["arm_near"], raised)
			turn = 0 if raised else PLATE_CARRIED if body.carries(cell) else math.degrees(pose.bones["arm_near"][2] - self.w.still.bones["arm_near"][2]) * PLATE_TURN
			turn, dx, dy = round(turn / 15) * 15, round(joint[0] - joint0[0]), round(joint[1] - joint0[1])
			spun = {(x + dx, y + dy): c for (x, y), c in spin(self.plate, turn, joint0).items()}
			out["shoulder"] = {q: c for q, c in outlined(spun).items() if pose.part.get(q) not in ("glove_near", "glove_far") and q not in self.w.faces[cell]}
		ground = max(y for _, y in pose.part)
		for slot in out:
			lines = {q for q, c in out[slot].items() if is_ink(c)}
			for q in lines:  # A line cut down to one dot is a speck.
				beside = [out[slot].get(by(q, d)) for d in body.SIDES]
				if all(beside) and not any(by(q, d) in lines for d in body.AROUND):
					out[slot][q] = beside[0]
			out[slot] = {q: c for q, c in out[slot].items() if q[1] <= ground}
		return out

	@staticmethod
	def _free(pose, q, i, rank):
		"""Whether what sticks out of ORDER[i] may show here: over nothing, the cape, farther parts and their lines."""
		p = pose.part.get(q)
		if p is None or p == "cape":
			return True
		if p == "ink":
			return all(rank.get(pose.part.get(by(q, d)), -1) <= i for d in body.SIDES) \
				and not any(pose.part.get(by(q, d)) == "head" for d in body.SIDES)
		return p in rank and rank[p] < i and ORDER[i] in ("torso", "arm_near")


def reaches_up(pose):
	"""Whether his near fist is above his shoulder."""
	return "glove_near" in pose.of and body.middle(pose.of["glove_near"])[1] < min(y for _, y in pose.of["arm_near"]) + 5


def top_of(arm, raised=False):
	"""The end of an arm at his shoulder: the middle of its upper rows, or of its lower ones if it's raised."""
	if raised:
		low = max(y for _, y in arm)
		return body.middle(q for q in arm if q[1] > low - 7)
	top = min(y for _, y in arm)
	return body.middle(q for q in arm if q[1] < top + 5)


def cloth_material(name, slot, q, c):
	"""Which color the player picked, if any, a pixel of clothes takes."""
	h, s, v = hsv(c)
	if is_ink(c):
		return "ink"
	if (h >= 325 or h < 8) and s > 0.62 and v > 0.2 and name not in RED_KEPT:
		return "collar"
	if name == "coat" and slot in ("body", "arms", "legs") and s < 0.5 and v < 0.5 and not 8 <= h <= 50:
		return "coat"
	if name == "armor_0" and slot in ("gloves", "hand") and is_skin(c):  # He wears no gloves yet.
		return "skin"
	if name == "coat" and slot == "shoulder":
		return "armor"
	return ""


COVERED = ("void_shroud",)  # Nothing of him to recolor.
RED_KEPT = ("armor_5", "armor_8")


def head_material(c):
	h, s, v = hsv(c)
	if is_ink(c):
		return "ink"
	if 215 <= h <= 250 and s > 0.2:
		return "hair"
	if 185 <= h < 215 and s > 0.35:
		return "eyes" if v > 0.6 else "hair"
	if h < 45 and v > 0.55 and 0.12 < s < 0.7:
		return "skin"
	return ""


def write(name, cells, size=FRAME):
	"""Writes one sheet from {cell: {pixel: (color, material)}}. Cells bigger than his frame reach as far past it on every side."""
	sheet = Image.new("RGBA", (COLS * size, ROWS * size))
	past = (size - FRAME) // 2
	materials = {}
	for i, cell in enumerate(CELLS):
		for (x, y), (c, mat) in cells.get(cell, {}).items():
			x, y = x + past, y + past
			if 0 <= x < size and 0 <= y < size:
				at = (i % COLS * size + x, i // COLS * size + y)
				sheet.putpixel(at, tuple(c) + (255,))
				materials[at] = "ink" if is_ink(c) else mat
	if not materials:
		return
	indexed, info = characters.index_hero(sheet, materials)
	path = os.path.join(OUT, name)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	indexed.save(path + ".png")
	characters.save_json(info, path + ".json")


def write_clothes(w, name, picture):
	clothes = Clothes(w, picture)
	made = {cell: clothes.slots(cell) for cell in CELLS}
	for slot in SLOTS:
		cells = {cell: {q: (c, cloth_material(name, slot, q, c)) for q, c in on[slot].items()} for cell, on in made.items()}
		if any(cells.values()):
			write("%s/%s" % (slot, name), cells)


def on_head(w, drawing, keep=lambda pose, q: True):
	"""A drawing for the standing head, in every pose: turned and moved with it."""
	out = {}
	center = body.middle(w.still.of["head"])
	spun = {}
	for cell, pose in w.poses.items():
		turn, dx, dy = w.turns[cell]
		if turn not in spun:
			spun[turn] = spin(drawing, turn, center)
		out[cell] = {(x + dx, y + dy): c for (x, y), c in spun[turn].items() if keep(pose, (x + dx, y + dy))}
	return out


def before_head(pose, q):
	"""Not where his arms or hands pass in front of his face."""
	return pose.part.get(q) not in ("glove_near", "glove_far", "arm_near", "arm_far")


def split_head(head):
	"""A drawn head as (face, hair): the lines go with the hair where they touch it."""
	hair = {q for q, c in head.items() if head_material(c) == "hair"}
	hair = {q for blob in body.groups(hair) if len(blob) > 8 for q in blob}
	for q in [q for q, c in head.items() if is_ink(c)]:
		if any(by(q, d) in hair for d in body.AROUND) and not any(head_material(head.get(by(q, d), INK)) in ("skin", "eyes") for d in body.SIDES):
			hair.add(q)
	face = body.groups(q for q, c in head.items() if q not in hair and head_material(c) in ("skin", "eyes", ""))[0]
	face |= {by(q, d) for q in face for d in body.AROUND if is_ink(head.get(by(q, d), (99, 99, 99))) and by(q, d) not in hair}
	return {q: head[q] for q in face}, {q: c for q, c in head.items() if q not in face}


def write_head(w, slot, name, drawing, plain=False):
	covered = plain or name in COVERED
	write("%s/%s" % (slot, name), {cell: {q: (c, "" if covered and head_material(c) != "eyes" or plain or slot == "hair" and name in HOODS and not is_skin(c)
		and head_material(c) != "eyes" else head_material(c)) for q, c in on.items()} for cell, on in on_head(w, drawing, before_head).items()})


def cape_cells(w, tones, trim=None, grade=None):
	"""The cape in every pose, shaded as the mannequin's is; cut and colored as a grade's own, if one is given."""
	out = {}
	for cell, pose in w.poses.items():
		cloth = {q for q, p in pose.part.items() if p == "cape"} | set(pose.under)
		on = {}
		folds = {q for q in cloth if pose.shade[q] < 0.76}  # The mannequin's cape has a light and a dark pink.
		body_side = {q for q, p in pose.part.items() if p in SLOT_OF or p == "head"}
		for q in cloth:
			beneath = any((q[0] + i, q[1] + j) in body_side for i in range(0, 3) for j in range(-2, 1))  # In his shadow.
			if q in folds:
				on[q] = tones[0] if beneath or all(by(q, d) in folds or by(q, d) not in cloth for d in body.AROUND) else tones[1]
			else:
				on[q] = tones[1] if beneath else tones[3] if by(q, (0, -1)) not in cloth else tones[2]
		if grade is not None:
			level = {q: tones.index(c) for q, c in on.items()}
			on = capes.cape(grade, level, body_side, AT[1] + 46)
		elif trim:
			hem = {q for q in cloth if any(by(q, d) not in cloth and pose.part.get(by(q, d)) == "ink" for d in ((-1, 0), (0, 1)))}
			on.update({q: trim for q in hem})
		out[cell] = outlined(on)
	return out


def grips(w):
	"""The middle of the fist that holds his weapon, in every pose."""
	return {cell: tuple(round(k) for k in body.middle(pose.of["glove_far"])) for cell, pose in w.poses.items()}


def angles():
	return sorted({turn for anim in body.ANIMS.values() for _, turn in anim["cells"]})


# Swords whose guard would lie under his fist, and how many pixels they're slid forward so that he holds the handle.
SLIDE = {4: 2, 8: 2, 12: 1, 16: 3, 19: 3, 20: 2, 24: 2, 29: 2, 32: 1, 36: 2}
# How he stands with a weapon, by rank: a stance has animations of its own in mannequin.ANIMS ("idle/two_hands"). The rest are
# held in one hand. With nothing in his hands the game asks for "empty_hands".
STANCES = {"two_hands": (3, 7, 11, 13, 21, 23, 26, 27, 30, 31, 34, 38, 39), "heavy": (10, 14, 18, 22, 33, 35)}


def write_weapon(rank):
	"""A weapon at every angle he holds one at, its grip in the middle of the cell. The game puts it in his hand."""
	turns = angles()
	cols = 6
	sheet = Image.new("RGBA", (cols * WEAPON_CELL, -(-len(turns) // cols) * WEAPON_CELL))
	half = WEAPON_CELL // 2
	for i, turn in enumerate(turns):
		a, slide = math.radians(turn), SLIDE.get(rank, 0)
		sheet.paste(weapons.drawn(rank, (half + slide * math.cos(a), half + slide * math.sin(a)), a, WEAPON_CELL), (i % cols * WEAPON_CELL, i // cols * WEAPON_CELL))
	os.makedirs(os.path.join(OUT, "held"), exist_ok=True)
	sheet.save(os.path.join(OUT, "held", "weapon_%d.png" % rank))


def write_rig(w):
	at = grips(w)
	turns = angles()
	half, margin = WEAPON_CELL // 2, (WEAPON_CELL - FRAME) // 2
	anims = {}
	for name, anim in body.ANIMS.items():
		back = CARRY_BACK if anim.get("carried") else 0
		hands = [(at[shows][0] + round(back * math.cos(math.radians(turn))), at[shows][1] + round(back * math.sin(math.radians(turn)))) for shows, turn in anim["cells"]]
		anims[name] = {**anim, "cells": [CELLS.index(shows) for shows, _ in anim["cells"]], "held": [turns.index(turn) for _, turn in anim["cells"]],
			"at": [[x + margin - half, y + margin - half] for x, y in hands]}
	for name in [n for n in anims if n.split("/")[0] == "thrust"]:  # With a pointed weapon the light is a dart; any other thrusts without.
		anims[name.replace("thrust", "stab")] = {**anims[name]}
		anims[name]["arc"] = [0] * len(anims[name]["cells"])
	info = {
		"frame": FRAME, "cols": COLS, "rows": ROWS, "anchor": ANCHOR, "face": [27, 21, 18, 18], "slots": SLOTS, "carried_slots": CARRIED,
		"as_drawn": {"hair_color": ["hair", 0]},
		"weapon": {"cell": WEAPON_CELL, "cols": 6, "rows": -(-len(turns) // 6)},
		"anims": anims,
		"combos": body.COMBOS,
		"grips": {str(i): [half - margin, half - margin, round(math.radians(t), 3)] for i, t in enumerate(turns)},
		"stances": {str(r): stance for stance, ranks in STANCES.items() for r in ranks},
		"stab_grips": {str(r): {} for r in weapons.THRUSTS},
		"sparks": {str(r): weapons.spark_points(r) for r in range(3, weapons.RANKS, 4)},
	}
	json.dump(info, open(os.path.join(OUT, "rig.json"), "w"), separators=(", ", ": "))


ARC_PAST = 32  # How far the light of a blow reaches past his frame.


# The light a swing leaves, by the frame it lands in and the one after: where it began and where the blade is now (degrees round his far
# shoulder: 0 forward, 90 down), how strong it is, how far out it reaches, how wide it gets, and how flat (a level sweep is seen from the side).
SWEEPS = {("slash", 7): (-105, 10, 1.0, 36, 9, 1), ("slash", 8): (-105, 10, 0.45, 36, 9, 1),
	("rise", 6): (80, -45, 1.0, 36, 9, 1), ("rise", 7): (80, -45, 0.45, 36, 9, 1),
	("sweep", 5): (170, 2, 1.0, 38, 12, 0.34), ("sweep", 6): (170, 2, 0.45, 38, 12, 0.34),
	("smash", 5): (-125, 32, 1.0, 42, 13, 1), ("smash", 6): (-125, 32, 0.45, 42, 13, 1),
	("heave", 5): (85, -48, 1.0, 42, 13, 1), ("heave", 6): (60, -72, 0.45, 42, 13, 1),
	("side_swing", 6): (190, 2, 1.0, 44, 16, 0.36), ("side_swing", 7): (190, 2, 0.45, 44, 16, 0.36)}
# A stab's dart of light: how strong it is, and which way it points.
DARTS = {("thrust", 4): (1.0, -2), ("thrust", 5): (0.55, -2), ("stab_high", 4): (1.0, 20), ("stab_high", 5): (0.55, 20),
	("stab_low", 3): (1.0, -2), ("stab_low", 4): (0.55, -2)}


def write_arc(w):
	"""The light of his blows: a swing's crescent, and a stab's dart."""
	glow, pale, core = (79, 159, 224), (160, 210, 245), (235, 248, 255)
	cells = {}
	for cell, (start, end, strength, far, most, flat) in [(c, SWEEPS[c[:2]]) for c in CELLS if c[:2] in SWEEPS]:
		cx, cy = w.poses[cell].bones["arm_far"][0]
		on = {}
		for x in range(-ARC_PAST, FRAME + ARC_PAST):
			for y in range(-ARC_PAST, FRAME + ARC_PAST):
				r, a = math.dist((x, (y - cy) / flat), (cx, 0)), math.degrees(math.atan2((y - cy) / flat, x - cx))
				k = ((a - start) * (1 if end > start else -1)) % 360 / abs(end - start)  # 0 where the swing began, 1 at the blade.
				if k > 1 or strength < 1 and k < 0.45:
					continue
				wide = most * strength * k ** 0.8 * min(1, (1 - k) * 9 + 0.35)
				off = far - r
				if 0 <= off <= wide:
					on[(x, y)] = (core if off < wide * 0.3 else pale if off < wide * 0.6 else glow, "blade")
		cells[cell] = on
	hands = grips(w)
	for cell, (strength, turn) in [(c, DARTS[c[:2]]) for c in CELLS if c[:2] in DARTS]:  # A long point of light around the weapon.
		on = {}
		ca, sa = math.cos(math.radians(turn)), math.sin(math.radians(turn))
		for x in range(FRAME // 2, FRAME + ARC_PAST):
			for y in range(FRAME + ARC_PAST):
				px, py = x - hands[cell][0], y - hands[cell][1]
				k, s = (px * ca + py * sa + 6) / 44, abs(py * ca - px * sa)
				if not 0 <= k <= 1:
					continue
				half = 5.5 * strength * min((k / 0.58) ** 1.3, ((1 - k) / 0.42) ** 0.8)
				if s <= half:
					on[(x, y)] = (core if s < half * 0.45 else pale if s < half * 0.75 else glow, "blade")
				elif strength == 1 and abs(s - 7.5) < 0.6 and 0.1 < k < 0.62 or abs(s - 5) < 0.6 and 0.0 < k < 0.4:
					on[(x, y)] = (glow, "blade")
		cells[cell] = on
	write("arc", cells, FRAME + ARC_PAST * 2)


def write_drawn_head(w, name):
	"""Another hair style, a hood or a helm: all of the drawn head that isn't simply his face."""
	drawn = at_frame("heads/" + name)
	face, _ = split_head(w.head)
	new = {q for q, c in drawn.items() if not is_ink(c) and w.plain.get(q) != c and not is_crimson(c)
		and (q[1] < HEAD_END and q not in w.scarf or name in HAIR_STYLES and q[1] < HEAD_END + 8 and head_material(c) == "hair")}
	new = {q for blob in body.groups(new) if len(blob) > 2 and any(q in w.head for q in blob) for q in blob}
	new |= {q for q, c in drawn.items() if q in w.head and face.get(q) != c}
	if name in HAIR_STYLES:
		new -= {q for q in face if q[1] >= FACE}
	lines = {by(q, d) for q in new if not is_ink(drawn[q]) for d in body.SIDES if by(q, d) in drawn and is_ink(drawn[by(q, d)])}
	write_head(w, "hair", name, {q: drawn[q] for q in new | lines})


def write_over_hair(w, name):
	"""A mask or a crown: only what's new, over whatever hair he has."""
	drawn = at_frame("heads/" + name)
	piece = {q for q, c in drawn.items() if q[1] < HEAD_END and w.plain.get(q) != c and not is_ink(c) and head_material(c) not in ("hair", "eyes")
		and not (is_skin(c) and q in w.plain and is_skin(w.plain[q]))}
	piece = body.groups(piece)[0]
	xs, ys = zip(*piece)
	holes = {q for q, c in drawn.items() if is_ink(c) and min(xs) < q[0] < max(xs) and min(ys) < q[1] < max(ys)
		and sum(by(q, d) in piece for d in body.AROUND) >= 3}  # Its eye sockets, and the lines on it.
	write_head(w, "gear", name, outlined({q: drawn[q] for q in piece | holes}), plain=True)


def scarf_cells(w, tones, trim=None, bands=None):
	"""His scarf in every pose: round his neck as it's drawn, moved with his head, and its tail shaded as the mannequin's."""
	dark, middle, light = tones
	drawn = {q: w.plain[q] for q in w.scarf}
	level = {q: light if max(c) > 160 else middle if max(c) > 105 else dark for q, c in drawn.items()}
	out = {}
	for cell, pose in w.poses.items():
		turn, dx, dy = w.turns[cell]
		on = {}
		for q in (q for q, p in pose.part.items() if p == "scarf"):
			at = (q[0] - dx, q[1] - dy)
			if not turn and at in level and at[0] > AT[0] + 23:
				on[q] = level[at]
			else:
				on[q] = dark if pose.shade[q] < 0.72 else light if pose.part.get(by(q, (0, -1))) != "scarf" else middle
		if trim:
			on.update({q: trim for q in list(on) if pose.part.get(by(q, (0, 1))) == "ink" and q[0] - dx <= AT[0] + 13})
		if bands:  # Across the wrap at his chin, and across the tail.
			chin = min((y for x, y in on if x - dx > AT[0] + 23), default=0)
			on.update({q: bands for q in on if ((q[0] - dx - AT[0]) % 4 == 1 if q[0] - dx <= AT[0] + 13 else q[1] - chin in (3, 6))})
		out[cell] = outlined(on, {q for q, p in pose.part.items() if p not in ("ink", "scarf")})
	return out


# The capes, as (four tones from dark to light, the color of the hem), and the scarf that goes with each. The plain ones
# take the color the player picked. The armors' own are in capes.py.
CAPES = {
	"plain": (CAPE_TONES, None),
	"crimson_mantle": (((44, 8, 20), (70, 12, 28), (104, 20, 40), (140, 36, 54)), (232, 178, 62)),
	"void_shroud": (((22, 12, 36), (38, 20, 58), (62, 34, 90), (92, 56, 126)), (176, 60, 240)),
	"legend_helm": (((132, 128, 140), (178, 174, 180), (226, 222, 220), (250, 248, 242)), (222, 168, 58)),
}
SCARF_TONES = ((88, 12, 44), (128, 28, 62), (182, 42, 52))
HAIR_STYLES = ("swept", "long", "cropped")
HOODS = ("wayfarer", "squire_helm", "ashen_hood", "void_shroud", "legend_helm")
OVER_HAIR = ("bone_mask", "grave_crown")
CLOTHES = {"base": "base", "coat": "clothes/coat", **{"armor_%d" % g: "clothes/armor_%d" % g for g in range(weapons.GRADES)}}
TASKS = [("clothes", n) for n in CLOTHES] + [("own head", "spiky")] + [("head", n) for n in HAIR_STYLES + HOODS] \
	+ [("over hair", n) for n in OVER_HAIR] + [("cape", n) for n in CAPES] + [("own cape", "armor_%d" % g) for g in capes.OWN] + [("rig", "")]


def setup():
	global W
	W = Wardrobe()


def job(task):
	kind, name = task
	if kind == "clothes":
		write_clothes(W, name, CLOTHES[name])
	elif kind == "own head":
		face, hair = split_head(W.head)
		write_head(W, "hair", name, hair)
		write_head(W, "face", "base", face)
	elif kind == "head":
		write_drawn_head(W, name)
	elif kind == "over hair":
		write_over_hair(W, name)
	elif kind == "cape":
		mat = "scarf" if name == "plain" else ""
		write("cape/" + name, {cell: {q: (c, mat) for q, c in on.items()} for cell, on in cape_cells(W, *CAPES[name]).items()})
		tones, trim = CAPES[name]
		scarf = scarf_cells(W, SCARF_TONES if name == "plain" else (tones[0], tones[2], tones[3]), trim)
		write("scarf/" + ("base" if name == "plain" else name), {cell: {q: (c, mat) for q, c in on.items()} for cell, on in scarf.items()})
	elif kind == "own cape":
		grade = int(name[6:])
		cape = cape_cells(W, CAPE_TONES, grade=grade)
		write("cape/" + name, {cell: {q: (c, "") for q, c in on.items()} for cell, on in cape.items()})
		write("scarf/" + name, {cell: {q: (c, "") for q, c in on.items()} for cell, on in scarf_cells(W, *capes.scarf(grade)).items()})
	elif kind == "rig":
		write_arc(W)
		write_rig(W)
	elif kind == "weapon":
		write_weapon(name)


def main():
	names = sys.argv[1:]
	tasks = [t for t in TASKS if t[1] in names] if names else TASKS + [("weapon", r) for r in range(weapons.RANKS)]
	with ProcessPoolExecutor(initializer=setup) as pool:
		list(pool.map(job, tasks))
	print("wrote", len(tasks), "pieces to", OUT)


if __name__ == "__main__":
	main()
