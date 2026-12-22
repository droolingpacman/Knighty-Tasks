"""The knight wearing each grade's armor: one recolorable sheet per grade, with the same frames as hero.png.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/armor.py [--poses] [--preview out.png]

--poses only writes pixellab/hero/poses.png, all 16 of the hero's frames in a 4x4 grid, his hands empty and
the slash arc left out. PixelLab dresses that whole picture at once (images.json "worn"), so an armor looks the
same in every frame and each pose stays where it was, which keeps the held weapons (weapons.py) lined up.

PixelLab still slips now and then (a turned head, a sword of its own), so only the clothes are taken from it:
the head is always the hero's own, and nothing may stick out far from his outline.

assets/sprites/hero/armor/armor_<grade>.png  9x3 frames of 64x64, indexed like hero.png (characters.py).
assets/sprites/hero/armor/armor_<grade>.json  Its palette. Hair, skin, eyes, scarf and slash arc keep their
                                              materials; the armor's own colors are fixed.
"""

import math
import os
import sys

from PIL import Image

import characters
import weapons

GRADES = 9
F = characters.FRAME
POSES = os.path.join(characters.RAW, "hero", "poses.png")
# Sheet cells (row, column) in the grid's reading order. The attack's last frame is its fourth again.
CELLS = [(0, c) for c in range(4)] + [(1, c) for c in range(8)] + [(2, c) for c in range(4)]
REPEATED = {(2, 4): (2, 3)}
HEAD = 17  # Rows from the top of the hair that are always the hero's own.
DYED_CAPE = {8: ((64, 10, 46), (124, 18, 82))}  # The red cape PixelLab left is dyed: its dark and light shade.
SPREAD = 3  # How far armor may stick out from the hero's outline.
OWN_CAPE = (3, 5)  # Grades whose cape is part of the armor, not the scarf the player colors.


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


def dressed(own, armor, line):
	"""One frame: {pixel: (color, whether it's the hero's own)}."""
	top = own.getbbox()[1]
	solid = {(x, y) for x in range(F) for y in range(F) if own.getpixel((x, y))[3]}
	near = {(x + i, y + j) for x, y in solid for i in range(-SPREAD, SPREAD + 1) for j in range(-SPREAD, SPREAD + 1)}
	out = {}
	for y in range(F):
		for x in range(F):
			q = (x, y)
			mine, theirs = own.getpixel(q), armor.getpixel(q)
			keep = y < top + HEAD
			if not keep and y < top + HEAD + 3 and mine[3]:  # The chin hangs a little lower than the hair's back.
				keep = characters.material(mine[:3], y, top) in ("skin", "eyes")
			if not keep and line:
				d = off_line(q, line)
				keep = d is not None and d < 3.5
			if keep and mine[3]:
				out[q] = (mine[:3], True)
			elif not keep and theirs[3] >= 128 and q in near:
				out[q] = (theirs[:3], False)
	return largest(out)


def largest(pixels):
	todo, best = set(pixels), set()
	while todo:
		stack = [todo.pop()]
		blob = set(stack)
		while stack:
			for q in weapons.around(stack.pop(), True):
				if q in todo:
					todo.remove(q)
					blob.add(q)
					stack.append(q)
		if len(blob) > len(best):
			best = blob
	return {q: pixels[q] for q in best}


def build(grade, hero, rows):
	"""(sheet, {pixel: material}) of the hero in a grade's armor, in full color."""
	grid = Image.open(os.path.join(characters.RAW, "worn", "armor_%d.png" % grade)).convert("RGBA")
	sheet = Image.new("RGBA", hero.size)
	materials = {}
	colors = {p[:3] for _, p in hero.getcolors(hero.width * hero.height) if p[3]}
	scarf = {c for c in colors if characters.material(c, 0, 0) == "scarf"}
	cells = {rc: n for n, rc in enumerate(CELLS)}
	for rc in CELLS + list(REPEATED):
		src = REPEATED.get(rc, rc)
		full = cell(hero, src)
		own = without_arc(full, src)
		top = own.getbbox()[1]
		pixels = dressed(own, in_grid(grid, cells[src]), sword_line(rows, src))
		ox, oy = rc[1] * F, rc[0] * F
		for (x, y), (rgb, mine) in pixels.items():
			sheet.putpixel((ox + x, oy + y), rgb + (255,))
			mat = characters.material(rgb, y, top)
			if not mine and mat != "ink":
				red = mat == "scarf" and min(sum((a - b) ** 2 for a, b in zip(rgb, s)) for s in scarf) < 400
				mat = "scarf" if red and grade not in OWN_CAPE and grade not in DYED_CAPE else ""
				if red and grade in DYED_CAPE:
					dark, light = DYED_CAPE[grade]
					k = min(1.0, max(0.0, (max(rgb) - 90) / 90))
					sheet.putpixel((ox + x, oy + y), tuple(round(a + (b - a) * k) for a, b in zip(dark, light)) + (255,))
			materials[(ox + x, oy + y)] = mat
		for x in range(F):  # The slash arc goes back on top.
			for y in range(F):
				p = full.getpixel((x, y))
				if p[3] and not own.getpixel((x, y))[3]:
					sheet.putpixel((ox + x, oy + y), p)
					materials[(ox + x, oy + y)] = "blade"
	return sheet, materials


def main():
	hero, rows = bare_hero()
	if "--poses" in sys.argv:
		write_poses(hero)
		return
	out = os.path.join(characters.ROOT, "assets", "sprites", "hero", "armor")
	os.makedirs(out, exist_ok=True)
	sheets = []
	for grade in range(GRADES):
		sheet, materials = build(grade, hero, rows)
		indexed, info = characters.index_hero(sheet, materials)
		indexed.save(os.path.join(out, "armor_%d.png" % grade))
		characters.save_json(info, os.path.join(out, "armor_%d.json" % grade))
		sheets.append(sheet)
	print("wrote", GRADES, "worn armor sheets to", out)
	if "--preview" in sys.argv:
		strip = [rc for rc in CELLS]
		prev = Image.new("RGBA", (len(strip) * 48, GRADES * 48), (90, 84, 98, 255))
		for g, sheet in enumerate(sheets):
			held = Image.open(os.path.join(characters.ROOT, "assets", "sprites", "hero", "held", "weapon_%d.png" % g)).convert("RGBA")
			both = Image.alpha_composite(sheet, held)
			for i, rc in enumerate(strip):
				f = cell(both, rc).crop((8, 16, 64, 62))
				prev.alpha_composite(f, (i * 48, g * 48))
		prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
	main()
