"""The knight's hair styles, and the headgear and mantles of the outfits he earns.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/heads.py [--standing]

--standing only writes pixellab/hero/standing.png, his first frame. PixelLab redraws the head on that one picture
(images.json "heads"), and this lays the same head on all 16 of his frames, so it can't flicker and fits
every armor. His own hair (head/spiky) comes from armor.py.

assets/sprites/hero/head/<name>.png   9x3 frames of 64x64, indexed (characters.py): his face with a hair style,
                                      or under headgear that hides the hair. Hair, skin and eyes recolor.
assets/sprites/hero/gear/<name>.png   Over the head and clothes: the mask, the crown, and the part of a mantle
                                      that lies on his shoulders.
assets/sprites/hero/cape/<name>.png   The part of a mantle that hangs behind him, in place of his cape. Mantles
                                      are drawn on all 16 frames at once (images.json "mantles").
"""

import os
import sys

from PIL import Image

import armor
import characters

HAIR = ("swept", "long", "cropped")
HIDES_HAIR = ("wayfarer", "squire_helm", "ashen_hood", "void_shroud", "legend_helm")
OVER_HAIR = ("bone_mask", "grave_crown")
MANTLES = ("crimson_mantle", "void_shroud", "legend_helm")
STANDING = os.path.join(characters.RAW, "hero", "standing.png")


def standing(pose):
	im = Image.new("RGBA", (armor.F, armor.F))
	for q, c in {**armor.behind(pose, pose.cape), **pose.body, **pose.head}.items():
		im.putpixel(q, tuple(c) + (255,))
	return im


def far(a, b):
	return b is None or sum(abs(p - q) for p, q in zip(a, b)) > 60


def raw(name, folder="heads"):
	return Image.open(os.path.join(characters.RAW, folder, name + ".png")).convert("RGBA")


def filled(shape):
	"""The shape with the holes inside it inked, so nothing behind it shows through."""
	if not shape:
		return {}
	xs, ys = [x for x, _ in shape], [y for _, y in shape]
	box = {(x, y) for x in range(min(xs) - 1, max(xs) + 2) for y in range(min(ys) - 1, max(ys) + 2)}
	todo, outside = [(min(xs) - 1, min(ys) - 1)], set()
	while todo:
		q = todo.pop()
		if q in box and q not in outside and q not in shape:
			outside.add(q)
			todo += armor.weapons.around(q)
	return {**{q: characters.INK for q in box - outside}, **shape}


def head_of(name, pose):
	"""{pixel: color} of a redrawn head: all above his chin, and what hangs below it (a hood's edge, a ponytail)."""
	drawn = armor.pixels(raw(name))
	before = armor.pixels(Image.open(STANDING).convert("RGBA"))
	new = {q for q, c in drawn.items() if far(c, before.get(q))}
	out = {}
	for q, c in drawn.items():
		if q[1] < pose.chin:
			keep = not (armor.is_red(c) and q in pose.cape)
		elif q[1] < pose.chin + 3 and q in pose.head:
			keep = True
		else:
			keep = q in new and q[1] < pose.chin + 14 and not armor.is_red(c)
		if keep:
			out[q] = c
	return filled({q: out[q] for q in armor.groups(out)[0]})


def over_hair(name, pose):
	"""Only the headgear: what changed on his head, bar the odd pixel of hair or skin redrawn along with it."""
	drawn = armor.pixels(raw(name))
	new = {q for q, c in drawn.items() if q[1] < pose.chin and far(c, pose.head.get(q))}
	piece = {q for q in new if not armor.is_ink(drawn[q]) and not armor.is_navy(drawn[q])
		and characters.material(drawn[q], 0, 0) != "hair"}
	piece = armor.groups(piece)[0]
	edge = {n for q in piece for n in armor.weapons.around(q) if n in drawn and armor.is_ink(drawn[n])}
	hollow = {n for q in edge for n in armor.weapons.around(q) if n in new and armor.is_ink(drawn[n])}
	return filled({q: drawn[q] for q in piece | edge | hollow})


def is_cloth(name, c):
	"""A color of the mantle: its cloth or its trim."""
	h, s, v = armor.hsv(c)
	if name == "crimson_mantle":
		return (h >= 335 or h < 8) and s > 0.6 or 20 < h < 56 and s > 0.6 and v > 0.5
	if name == "void_shroud":
		return 255 <= h <= 315 and s > 0.35
	return s < 0.22 and v > 0.6 or 25 < h < 60 and s > 0.45 and v > 0.5


def mantle(name, pose, grid):
	"""A mantle in one frame: the cloth behind him, and the cloth over his shoulders."""
	cloth = {q: c for q, c in armor.pixels(grid).items() if is_cloth(name, c) and q not in pose.head}
	back = {q: c for q, c in cloth.items() if q[1] >= pose.chin - 3 and q[0] < 44 + pose.dx
		and (q in pose.cape or q not in pose.solid)}
	front = {q: c for q, c in cloth.items() if q[1] >= pose.chin - 1 and q in pose.solid and far(c, pose.body.get(q))}
	kept = {q for blob in armor.groups(set(back) | set(front)) if len(blob) > 12 for q in blob
		if q[1] < pose.chin + 8 or q[0] < 37 + pose.dx}  # The far edge, which shows in some frames only, is left out.
	drawn = armor.pixels(grid)
	creases = {n for q in kept for n in armor.weapons.around(q, True) if n in drawn and armor.is_ink(drawn[n])}
	whole = filled({q: drawn[q] for q in kept | creases if q[1] >= pose.chin - 1})
	return ({q: c for q, c in back.items() if q in kept},
		{q: c for q, c in whole.items() if q not in back and q in pose.solid and q not in pose.head})


def on_every_frame(head, parts, mats):
	cells = {}
	for rc, pose in parts.items():
		moved = {(x + pose.dx, y + pose.dy): (c, mats(c)) for (x, y), c in head.items()
			if (x + pose.dx, y + pose.dy) not in pose.arms}
		cells[rc] = ({q: c for q, (c, _) in moved.items()}, {q: m for q, (_, m) in moved.items()})
	return cells


def main():
	parts = armor.poses()
	first = parts[(0, 0)]
	if "--standing" in sys.argv:
		standing(first).save(STANDING)
		return
	for name in HAIR:
		armor.write("head/" + name, on_every_frame(head_of(name, first), parts, armor.head_material))
	for name in HIDES_HAIR:
		def mats(c, covered=name in ("void_shroud", "legend_helm"), steel=name == "squire_helm"):
			mat = armor.head_material(c)
			return "" if covered or steel and mat == "hair" else mat
		armor.write("head/" + name, on_every_frame(head_of(name, first), parts, mats))
	for name in OVER_HAIR:
		armor.write("gear/" + name, on_every_frame(over_hair(name, first), parts, lambda c: ""))
	for name in MANTLES:
		grid = raw(name, "mantles")
		made = {rc: mantle(name, parts[rc], armor.in_grid(grid, n)) for n, rc in enumerate(armor.CELLS)}
		hood = head_of(name, first) if name in HIDES_HAIR else {}
		armor.write("cape/" + name, {rc: (armor.behind(parts[rc], back), "") for rc, (back, _) in made.items()})
		armor.write("gear/" + name, {rc: ({q: c for q, c in front.items()
			if (q[0] - parts[rc].dx, q[1] - parts[rc].dy) not in hood}, "") for rc, (_, front) in made.items()})
	print("wrote", len(HAIR) + len(HIDES_HAIR) + len(OVER_HAIR), "heads and", len(MANTLES), "mantles to", armor.OUT)


if __name__ == "__main__":
	main()
