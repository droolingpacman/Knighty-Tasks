"""The knight's clothes and capes, as layers: his own coat and each grade's armor without head or cape, his cape,
the capes three armors were drawn with, his head, and the slash arc. The game stacks them (HeroSprite), so any
armor goes with any cape, hair and outfit.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/armor.py [--poses]

--poses only writes pixellab/hero/poses.png, all 16 of the hero's frames in a 4x4 grid, his hands empty and
the slash arc left out. PixelLab dresses that whole picture at once (images.json "worn"), so each pose stays
where it was, which keeps the held weapons (weapons.py) lined up. It still draws some parts differently from
frame to frame, so only what covers the body is taken from it, FIXES recolors bits of coat it left, and
PLATES are shoulder plates laid on every idle and run frame at the same place.

All sheets are 9x3 frames of 64x64, indexed (characters.py), each with a palette beside it (.json):
assets/sprites/hero/body/coat.png, armor_<grade>.png   Material "collar" is the scarf at his neck and the
                                                       coat's trim: cape color, or coat color with no cape.
assets/sprites/hero/cape/plain.png, armor_<grade>.png  Behind the body; the plain one is material "scarf".
assets/sprites/hero/head/spiky.png                     His own hair and face; heads.py makes the others.
assets/sprites/hero/hand/coat.png, armor_<grade>.png   His gloves again, over the weapon, closed around its grip.
assets/sprites/hero/arc.png                            Material "blade": the weapon's glow.
"""

import colorsys
import math
import os
import sys

from PIL import Image

import characters
import weapons

GRADES = weapons.GRADES
F = characters.FRAME
POSES = os.path.join(characters.RAW, "hero", "poses.png")
OUT = os.path.join(characters.ROOT, "assets", "sprites", "hero")
# Sheet cells (row, column) in the grid's reading order. The attack's last frame is its fourth again.
CELLS = [(0, c) for c in range(4)] + [(1, c) for c in range(8)] + [(2, c) for c in range(4)]
REPEATED = {(2, 4): (2, 3)}
TOP, HEAD = 22, 17  # First row of the hair in the first frame, and how many rows from there are his head.
# How far the head has moved in each cell since the first, and the shoulder.
HEAD_AT = {(0, 0): (0, 0), (0, 1): (0, 0), (0, 2): (0, 0), (0, 3): (0, 0), (1, 0): (2, 1), (1, 1): (2, 1), (1, 2): (2, 0),
	(1, 3): (2, 1), (1, 4): (2, 1), (1, 5): (2, 0), (1, 6): (2, 1), (1, 7): (2, 1), (2, 0): (-1, 0), (2, 1): (-1, 0),
	(2, 2): (0, 0), (2, 3): (0, 0)}
SHOULDER_AT = {(0, 0): (0, 0), (0, 1): (0, 0), (0, 2): (0, 0), (0, 3): (0, 0), (1, 0): (2, 1), (1, 1): (2, 2), (1, 2): (2, 1),
	(1, 3): (2, 2), (1, 4): (1, 2), (1, 5): (1, 1), (1, 6): (1, 2), (1, 7): (2, 1), (2, 2): (3, 2), (2, 3): (3, 2)}
CUT_HAIR = ((2, 0), (2, 2))  # The old sword or its arc runs through his hair here: the first frame's head is used.
CRUMBS = {(1, 7): [(x, y) for x in range(24, 31) for y in range(44, 50)]}  # Bits of cape edge beside his back.
SPREAD = 2  # How far armor may stick out from his body.
OWN_CAPE = (3, 5, 8)  # Grades drawn with a cape of their own, offered as "Armor's own".
DYED_CAPE = {8: ((64, 10, 46), (124, 18, 82))}  # PixelLab left this one red: its dark and light shade.
# Leftovers of the coat PixelLab didn't cover, by grade: navy cloth, brown boots (and gloves with "gloves") as
# (dark, light), and the red hem.
FIXES = {
	1: {"coat": ((30, 31, 36), (66, 68, 72))},
	2: {"boots": ((58, 74, 98), (150, 178, 205))},
	6: {"boots": ((150, 92, 24), (236, 178, 66))},
	4: {"coat": ((50, 54, 71), (91, 97, 111)), "boots": ((71, 76, 93), (137, 140, 148)), "trim": (228, 83, 21)},
	7: {"coat": ((22, 23, 29), (44, 46, 56)), "boots": ((24, 25, 31), (58, 61, 72)), "gloves": True, "trim": (30, 170, 170)},
	8: {"coat": ((52, 5, 32), (83, 8, 50)), "boots": ((83, 8, 50), (150, 20, 85)), "trim": (207, 26, 108)},
	9: {"coat": ((24, 32, 28), (50, 64, 54)), "boots": ((26, 34, 30), (58, 74, 62)), "gloves": True, "trim": (150, 220, 40)},
}
BLACK_PLATE = {7: (36, 37, 46), 9: (27, 36, 31)}  # Black armors: a shade for plates PixelLab drew as dark as the outline, or they'd be holes.
# Shoulder plates by grade: top left corner in the first frame, colors, and the shape.
PLATES = {
	4: ((29, 39), {"#": characters.INK, "o": (253, 138, 11), "O": (199, 80, 12), "h": (173, 178, 188), "l": (128, 133, 141),
		"m": (92, 103, 120), "d": (60, 68, 84)}, [
		"..#####..",
		".#ooooo#.",
		"#olhhlmo#",
		"#olhllmo#",
		"#ollmmdo#",
		"#OdmmddO#",
		".#OOOOO#.",
		"..#####.."]),
	7: ((29, 39), {"#": characters.INK, "o": (40, 238, 233), "O": (23, 165, 169), "l": (65, 70, 85), "m": (37, 38, 47)}, [
		"..#####..",
		".#ooooo#.",
		"#oollmoO#",
		"#olmmmmO#",
		"#OmmmmmO#",
		"#OO###OO#",
		".##...##."]),
	9: ((28, 39), {"#": characters.INK, "h": (255, 250, 226), "b": (232, 218, 176), "s": (176, 152, 104), "g": (180, 255, 40)}, [
		".#..#.....",
		"#h##h#....",
		"#bh#bh##..",
		".#bhhhhh#.",
		".#bhggbhh#",
		"..#bbgbhb#",
		"..#ssbbb#.",
		"...#####.."]),
}


def cell(im, rc):
	r, c = rc
	return im.crop((c * F, r * F, (c + 1) * F, (r + 1) * F))


def in_grid(im, n):
	return im.crop((n % 4 * F, n // 4 * F, n % 4 * F + F, n // 4 * F + F))


def bare_hero():
	rows = characters.hero_frames()
	frames = [[weapons.without_sword(f, i, a == "attack") for i, f in row] for a, row in rows]
	return characters.build_sheet(frames, characters.HERO["anchor"], characters.HERO["cols"]), rows


def without_arc(im, rc):
	im = im.copy()
	if rc in ((2, 2), (2, 3)):
		px = im.load()
		for x in range(F):
			for y in range(F):
				if weapons.is_blade(px[x, y]):
					px[x, y] = (0, 0, 0, 0)
	return im


def write_poses(hero):
	grid = Image.new("RGBA", (4 * F, 4 * F))
	for n, rc in enumerate(CELLS):
		grid.paste(without_arc(cell(hero, rc), rc), (n % 4 * F, n // 4 * F))
	grid.save(POSES)


def sword_line(rows, rc):
	"""Fist and tip of the sword in an attack cell, in the cell's own pixels; None in the other animations."""
	if rc[0] != 2:
		return None
	frames = rows[2][1]
	dx, dy = characters.placement([f for _, f in frames], characters.HERO["anchor"])
	return [(x + dx, y + dy) for x, y in weapons.SWINGS[frames[rc[1]][0]]]


def off_line(q, line):
	"""How far a pixel is from the sword, or None beside the fist itself."""
	(ax, ay), (bx, by) = line
	length = math.hypot(bx - ax, by - ay)
	ux, uy = (bx - ax) / length, (by - ay) / length
	along = (q[0] - ax) * ux + (q[1] - ay) * uy
	return abs((q[0] - ax) * -uy + (q[1] - ay) * ux) if along > 3 else None


def pixels(im):
	px = im.load()
	return {(x, y): px[x, y][:3] for x in range(im.width) for y in range(im.height) if px[x, y][3] >= 128}


def hsv(c):
	h, s, v = colorsys.rgb_to_hsv(*[k / 255 for k in c])
	return h * 360, s, v


def is_ink(c):
	return max(c) < 36


def is_red(c):
	"""The cape's reds, down to its near-black lining."""
	h, s, v = hsv(c)
	return (h >= 325 or h < 5) and s > 0.72 and v >= 0.14


def is_arm(c):
	"""Glove or steel sleeve, for the frame that raises them in front of his face."""
	h, s, v = hsv(c)
	return (h < 30 and 0.3 < s < 0.62 and 0.17 < v < 0.62) or (180 <= h <= 226 and s < 0.42 and v > 0.3)


def groups(todo):
	"""Connected groups (corners count), largest first."""
	todo, found = set(todo), []
	while todo:
		stack = [todo.pop()]
		blob = set(stack)
		while stack:
			for q in weapons.around(stack.pop(), True):
				if q in todo:
					todo.remove(q)
					blob.add(q)
					stack.append(q)
		found.append(blob)
	return sorted(found, key=len, reverse=True)


class Pose:
	"""One of his 16 frames taken apart: {pixel: color} for head, cape, body and arc."""

	def __init__(self, hero, rows, rc, first=None):
		full = cell(hero, rc)
		own = pixels(without_arc(full, rc))
		self.rc = rc
		self.arc = {q: c for q, c in pixels(full).items() if q not in own}
		line = sword_line(rows, rc)
		if line and rc[1] >= 2:  # The arc's own outline.
			for q in [q for q, c in own.items() if is_ink(c) and q[0] > line[0][0] and off_line(q, line) is not None]:
				self.arc[q] = own.pop(q)
		self.dx, self.dy = HEAD_AT[rc]
		chin = TOP + HEAD + self.dy
		self.arms = {}
		if rc == (2, 1):
			raised = {q for q, c in own.items() if TOP + 12 <= q[1] < chin and 20 < q[0] < 42 and is_arm(c)}
			self.arms = {q: own[q] for g in groups(raised) if len(g) > 5 for q in g}
		self.chin = chin
		if first and rc in CUT_HAIR:
			self.head = {(x + self.dx, y + self.dy): c for (x, y), c in first.head.items()}
			own = {q: c for q, c in own.items() if q[1] >= chin and q not in self.head}
		else:
			self.head = {q: c for q, c in own.items() if q not in self.arms and not is_red(c)
				and (q[1] < chin or (q[1] < chin + 3 and characters.material(c, q[1], TOP) in ("skin", "eyes")))}
			if rc not in CUT_HAIR:
				self.head = {q: self.head[q] for q in groups(self.head)[0]}
		rest = {q: c for q, c in own.items() if q not in self.head and (q[1] >= chin or q in self.arms or is_red(c)
			or is_ink(c) and any(is_red(own.get(n, (0, 0, 0))) for n in weapons.around(q, True)))}
		core = 29 + self.dx
		self.cape = {}
		for blob in groups(q for q, c in rest.items() if is_red(c)):
			if min(x for x, _ in blob) < core - 1 and len(blob) > 16:
				self.cape.update({q: rest[q] for q in blob})
		self.body = {q: c for q, c in rest.items() if q not in self.cape and q not in CRUMBS.get(rc, ())}
		for q, c in self.body.items():
			if 185 <= hsv(c)[0] <= 215 and hsv(c)[1] > 0.4 and hsv(c)[2] > 0.6:  # A shard of the old sword.
				self.body[q] = (35, 38, 73)
		inked(self.body, self.head)
		self.solid = set(self.body)


def inked(body, head):
	"""Drops outline that no longer borders anything of the body, then outlines what lies bare."""
	for q in [q for q, c in body.items() if is_ink(c)]:
		if not any(n in body and not is_ink(body[n]) for n in weapons.around(q, True)):
			del body[q]
	keep = groups(body)[0] if body else set()
	for q in [q for q in body if q not in keep]:
		del body[q]
	for q in [q for q, c in body.items() if not is_ink(c)]:
		for n in weapons.around(q):
			if n not in body and n not in head:
				body[n] = characters.INK


def outlined(shape):
	out = dict(shape)
	for q in shape:
		for n in weapons.around(q):
			if n not in out:
				out[n] = characters.INK
	return out


def behind(pose, cape):
	"""The cape with its outline, reaching in under the body so that nothing shows between them."""
	out = outlined(cape)
	covered = pose.solid | set(pose.head)
	for y in {y for _, y in cape}:
		x = max(x for x, yy in cape if yy == y)
		if x > 38:
			continue
		reach = [i for i in range(1, 6) if (x + i, y) in covered]
		for i in range(1, max(reach, default=0) + 1):
			out[(x + i, y)] = cape[(x, y)]
	return out


def ramp(c, dark, light, top):
	k = min(1.0, max(0.0, max(c) / top))
	return tuple(round(a + (b - a) * k) for a, b in zip(dark, light))


def is_navy(c):
	h, s, v = hsv(c)
	return 218 <= h <= 246 and s > 0.4 and v < 0.6 and not is_ink(c)


def is_brown(c):
	h, s, v = hsv(c)
	return (h < 34 or h > 350) and 0.12 < s < 0.7 and 0.13 < v < 0.65


def dress(grade, pose, grid):
	"""A pose's body in a grade's armor: ({pixel: color}, {pixel: material}, the armor's own cape)."""
	theirs = pixels(grid)
	fixes = FIXES.get(grade, {})
	near = {(x + i, y + j) for x, y in pose.solid for i in range(-SPREAD, SPREAD + 1) for j in range(-SPREAD, SPREAD + 1)}
	line = pose.line
	body, mats, cape = dict(pose.arms), {}, {}
	mats.update({q: "" for q in body})
	for q, c in theirs.items():
		if q in pose.head or q in body:
			continue
		sword = off_line(q, line) if line else None
		if sword is not None and sword < 3.5:
			if q in pose.solid and pose.rc[1] < 2:
				body[q], mats[q] = pose.body[q], ""
			continue
		if q[1] < pose.chin and q not in pose.cape:
			continue
		if q in pose.cape or q not in pose.solid and own_cape(grade, c):
			if not is_ink(c) or grade == 5:
				cape[q] = c
			continue
		if q not in near or (q[0] < 29 + pose.dx and q not in pose.solid and is_ink(c)):
			continue
		mat = ""
		boots = q[1] >= 53
		mine = pose.body.get(q)
		if grade in BLACK_PLATE and mine and is_ink(c) and not is_ink(mine):
			c = BLACK_PLATE[grade]
		if is_ink(c):
			mat = "ink"
		elif mine and characters.material(mine, q[1], TOP) == "skin" and characters.material(c, q[1], TOP) == "skin":
			mat = "skin"
		elif is_red(c) and hsv(c)[0] > 338 and grade not in OWN_CAPE or is_red(c) and grade == 8 and hsv(c)[0] > 342:
			if "trim" in fixes and q[1] > pose.chin + 7:
				c = fixes["trim"]
			else:
				mat = "collar"
		elif "coat" in fixes and is_navy(c):
			c = ramp(c, *fixes["coat"], 100)
		elif "boots" in fixes and (boots or fixes.get("gloves")) and is_brown(c):
			c = ramp(c, *fixes["boots"], 130)
		body[q], mats[q] = c, mat
	if grade in PLATES and pose.rc in SHOULDER_AT:
		(px, py), colors, rows = PLATES[grade]
		dx, dy = SHOULDER_AT[pose.rc]
		for j, row in enumerate(rows):
			for i, k in enumerate(row):
				if k != ".":
					body[(px + dx + i, py + dy + j)] = colors[k]
					mats[(px + dx + i, py + dy + j)] = ""
	inked(body, pose.head)
	return body, {q: "ink" if is_ink(c) else mats.get(q, "") for q, c in body.items()}, cape


def own_cape(grade, c):
	h, s, v = hsv(c)
	if grade == 5:
		return True
	if grade == 3:
		return 250 <= h <= 290 and s > 0.6 and v < 0.62
	return is_red(c) and (h > 338 or grade != 8)


def coat_material(c, y):
	mat = characters.material(c, y, 0)
	return "collar" if mat == "scarf" else "" if mat in ("hair", "eyes", "blade") else mat


def head_material(c):
	mat = characters.material(c, 0, 0)
	return {"blade": "eyes", "armor": "", "scarf": ""}.get(mat, mat)


def dyed(grade, c):
	if grade not in DYED_CAPE:
		return c
	dark, light = DYED_CAPE[grade]
	return ramp(tuple(max(0, k - 90) for k in c), dark, light, 90)


def poses(hero=None, rows=None):
	if not hero:
		hero, rows = bare_hero()
	first = Pose(hero, rows, (0, 0))
	out = {}
	holds = weapons.holds()
	for rc in CELLS:
		out[rc] = Pose(hero, rows, rc, first)
		out[rc].line = sword_line(rows, rc)
		out[rc].fist = holds[rc][0]
		if rc[0] == 0:  # Only his cape moves while he stands, so the rest is the first frame's.
			out[rc].body, out[rc].solid, out[rc].head = first.body, first.solid, first.head
	return out


def gloves(pose, colors, mats):
	"""The part of a dressed body that goes over the weapon's grip."""
	hx, hy = pose.fist
	mine = [q for q, c in pose.body.items() if abs(q[0] - hx - 1) <= 4 and abs(q[1] - hy) <= 4 and is_brown(c)]
	return {q: colors[q] for q in mine if q in colors}, {q: mats.get(q, "") for q in mine}


def write(name, cells):
	"""Writes one layer from {cell: ({pixel: color}, {pixel: material})}."""
	sheet = Image.new("RGBA", (characters.HERO["cols"] * F, 3 * F))
	materials = {}
	for rc in list(cells) + [r for r in REPEATED if REPEATED[r] in cells]:
		colors, mats = cells[REPEATED.get(rc, rc)]
		for (x, y), c in colors.items():
			if 0 <= x < F and 0 <= y < F:
				at = (rc[1] * F + x, rc[0] * F + y)
				sheet.putpixel(at, tuple(c) + (255,))
				materials[at] = "ink" if is_ink(c) else mats.get((x, y), "") if isinstance(mats, dict) else mats
	indexed, info = characters.index_hero(sheet, materials)
	path = os.path.join(OUT, name)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	indexed.save(path + ".png")
	characters.save_json(info, path + ".json")


def main():
	if "--poses" in sys.argv:
		write_poses(bare_hero()[0])
		return
	parts = poses()
	coat = {rc: (p.body, {q: coat_material(c, q[1]) for q, c in p.body.items()}) for rc, p in parts.items()}
	write("body/coat", coat)
	write("hand/coat", {rc: gloves(parts[rc], *coat[rc]) for rc in coat})
	write("cape/plain", {rc: (behind(p, p.cape), "scarf") for rc, p in parts.items()})
	write("head/spiky", {rc: (p.head, {q: head_material(c) for q, c in p.head.items()})
		for rc, p in parts.items()})
	write("arc", {rc: (p.arc, "blade") for rc, p in parts.items() if p.arc and rc[1] >= 2})
	for grade in range(GRADES):
		grid = Image.open(os.path.join(characters.RAW, "worn", "armor_%d.png" % grade)).convert("RGBA")
		made = {rc: dress(grade, parts[rc], in_grid(grid, n)) for n, rc in enumerate(CELLS)}
		made.update({rc: made[(0, 0)][:2] + (made[rc][2],) for rc in CELLS if rc[0] == 0})
		write("body/armor_%d" % grade, {rc: m[:2] for rc, m in made.items()})
		write("hand/armor_%d" % grade, {rc: gloves(parts[rc], *made[rc][:2]) for rc in made})
		if grade in OWN_CAPE:
			write("cape/armor_%d" % grade, {rc: (behind(parts[rc], {q: dyed(grade, c) for q, c in m[2].items()}), "")
				for rc, m in made.items()})
	print("wrote the knight's layers to", OUT)


if __name__ == "__main__":
	main()
