"""The knight sitting by the camp's fire, leaning back with one knee up: one still frame of his clothes and cape.

Run from anywhere (no network, no cost), after pixellab.py:
    python3 tools/art/sit.py [--preview out.png]

PixelLab drew the pose once, in Steel (pixellab/sit/armor_2.png), and his coat and the other armors as edits of it
(images.json "sit"), so all of them sit alike. The head comes from his usual sheets (heads.py): the first frame, moved by
HEAD, so every hair style, hood and helm fits without being drawn again. Only one cape is drawn; an armor's own cape
and the mantles are that one in their colors.

assets/sprites/hero/sit/body/<clothes>.png, sit/cape/<cape>.png and sit/gear/<mantle>.png (its front)   64x64, indexed as his other layers (armor.py).
"""

import os
import sys

from PIL import Image

import armor
import characters

HEAD = (-1, -2)  # From his head in the first idle frame to where it is as he sits (SeatedHero.HEAD).
CLOTHES = ["coat"] + ["armor_%d" % g for g in range(armor.GRADES)]
# The darkest and lightest shade of the capes that aren't his plain one.
CAPES = {"armor_3": ((44, 22, 82), (104, 58, 168)), "armor_5": ((16, 14, 18), (62, 40, 46)), "armor_8": ((64, 10, 46), (136, 22, 92)),
	"crimson_mantle": ((58, 10, 24), (128, 26, 46)), "void_shroud": ((30, 14, 46), (84, 46, 122)),
	"legend_helm": ((138, 126, 104), (236, 226, 200))}

# Black cloth and plate: its darkest and lightest shade. Darker ones would pass for outline, which inked() clears away inside a shape.
BLACK = {"coat": ((37, 38, 50), (66, 69, 92)), "armor_5": ((37, 33, 42), (74, 66, 78)), "armor_7": ((36, 37, 46), (84, 88, 104)), "armor_9": ((27, 36, 31), (66, 84, 70))}
SCALES = ("armor_9",)  # Black with a tint, and drawn as a checkerboard of plate and outline, which is filled in.
MANTLES = ("crimson_mantle", "void_shroud", "legend_helm")
LAP = 7  # How many rows below his chin the front of a mantle reaches; the rest would hang through his lap.


def drawn(name):
	return armor.pixels(Image.open(os.path.join(characters.RAW, "sit", name + ".png")).convert("RGBA"))


class Seat:
	"""What armor.behind asks of a pose."""

	def __init__(self, head):
		self.head = {(x + HEAD[0], y + HEAD[1]): c for (x, y), c in head.head.items()}
		self.chin = head.chin + HEAD[1]
		self.solid = set()


def cape_of(pixels):
	red = [q for q, c in pixels.items() if armor.is_red(c)]
	return {q: pixels[q] for blob in armor.groups(red) if len(blob) > 16 and min(x for x, _ in blob) < 26 for q in blob}


def blackened(pixels, dark, light, scales=False):
	"""Black clothes in shades that tell them from the outline, whose lines between the plates stay."""
	out = dict(pixels)
	for (x, y), c in pixels.items():
		if y > 35 and max(c) - min(c) < (40 if scales else 12) and 12 < max(c) < 90:
			out[(x, y)] = armor.ramp(tuple(max(0, k - 20) for k in c), dark, light, 56)
	for q, c in list(out.items()):
		if q[1] > 35 and armor.is_ink(c) and all(n in out for n in armor.weapons.around(q, True)) \
				and all(armor.is_ink(out[n]) for n in armor.weapons.around(q)):
			out[q] = dark
	if scales:
		specks = [q for q, c in out.items() if q[1] > 35 and armor.is_ink(c) and not any(armor.is_ink(out.get(n, characters.INK)) for n in armor.weapons.around(q))]
		out.update({q: dark for q in specks})
	return out


def body_of(name, seat, cape):
	"""His clothes below the chin, and what recolors on them."""
	pixels = blackened(drawn(name), *BLACK[name], name in SCALES) if name in BLACK else drawn(name)
	body, mats = {}, {}
	for q, c in pixels.items():
		if q in seat.head or q in cape or q[1] < seat.chin - 2:
			continue
		if q[0] < 30 and armor.is_red(c) and not name.endswith(("5", "8")):
			continue  # The edge of the cape, where this armor shows a little more of it.
		mat = armor.coat_material(c, q[1]) if name == "coat" else ""
		if characters.material(c, q[1], armor.TOP) == "skin":
			mat = "skin"
		elif armor.is_red(c) and q[1] < seat.chin + 7 and q[0] > 29 and name not in ("armor_5", "armor_8"):
			mat = "collar"
		body[q], mats[q] = c, mat
	cover_arms(name, body, mats, seat)
	armor.inked(body, seat.head)
	return body, {q: "ink" if armor.is_ink(c) else mats.get(q, "") for q, c in body.items()}


SLEEVE = ((88, 42, 30), (150, 86, 58))  # The leather's sleeves...
STEEL = ((82, 98, 116), (201, 223, 233))  # ...the iron armor's bracers...
GLOVE = ((75, 49, 43), (141, 92, 66))  # ...and the gloves he has with all of them. Darkest and lightest shades.


def cover_arms(name, body, mats, seat):
	"""PixelLab bared his arms and hands in some clothes; standing, he always has sleeves and gloves."""
	if name not in ("coat", "armor_0", "armor_1"):
		return
	for (x, y), c in list(body.items()):
		if y < seat.chin + 4 or armor.is_ink(c):
			continue
		if mats[(x, y)] == "skin":
			hand = y > 47 or x > 29 and (name != "armor_0" or x > 40)
			body[(x, y)] = armor.ramp(tuple(max(0, k - 120) for k in c), *(GLOVE if hand else SLEEVE), 110)
			mats[(x, y)] = ""
		elif name == "armor_1" and x < 29 and 43 < y < 48:
			body[(x, y)] = armor.ramp(c, *STEEL, 110)


def write(name, colors, mats):
	sheet = Image.new("RGBA", (armor.F, armor.F))
	materials = {}
	for q, c in colors.items():
		if 0 <= q[0] < armor.F and 0 <= q[1] < armor.F:
			sheet.putpixel(q, tuple(c) + (255,))
			materials[q] = "ink" if armor.is_ink(c) else mats[q] if isinstance(mats, dict) else mats
	indexed, info = characters.index_hero(sheet, materials)
	path = os.path.join(armor.OUT, "sit", name)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	indexed.save(path + ".png")
	characters.save_json(info, path + ".json")


def main():
	seat = Seat(armor.poses()[(0, 0)])
	cape = cape_of(drawn("armor_2"))
	bodies = {name: body_of(name, seat, cape) for name in CLOTHES}
	seat.solid = set.intersection(*[set(b) for b, _ in bodies.values()])
	whole = armor.behind(seat, cape)
	write("cape/plain", whole, "scarf")
	for name, (dark, light) in CAPES.items():
		write("cape/" + name, {q: c if armor.is_ink(c) else armor.ramp(tuple(max(0, k - 70) for k in c), dark, light, 110)
			for q, c in whole.items()}, "")
	for name, (body, mats) in bodies.items():
		write("body/" + name, body, mats)
	for name in MANTLES:
		front = armor.pixels(characters.in_color("gear/" + name).crop((0, 0, armor.F, armor.F)))
		write("gear/" + name, {(x + HEAD[0], y + HEAD[1]): c for (x, y), c in front.items() if y + HEAD[1] <= seat.chin + LAP}, "")
	print("wrote", len(bodies), "seated clothes and", len(CAPES) + 1, "capes to", os.path.join(armor.OUT, "sit"))
	if "--preview" in sys.argv:
		preview(sys.argv[sys.argv.index("--preview") + 1])


def preview(path):
	"""Every armor with a head, and every cape and mantle with its own."""
	rows = [("cape/plain", n, "spiky", "") for n in CLOTHES] + [("cape/armor_%d" % g, "armor_%d" % g, h, "") for g, h in ((3, "swept"), (5, "long"), (8, "cropped"))] \
		+ [("cape/" + n, "armor_1", "spiky" if n == "crimson_mantle" else n, n) for n in ("crimson_mantle", "void_shroud", "legend_helm")] \
		+ [("cape/plain", "armor_2", n, "") for n in ("wayfarer", "squire_helm")] + [("cape/plain", "coat", "spiky", n) for n in ("bone_mask", "grave_crown")]
	board = Image.new("RGB", (5 * 256, -(-len(rows) // 5) * 256), (58, 46, 60))
	for i, (cape, body, head, gear) in enumerate(rows):
		im = Image.new("RGBA", (armor.F, armor.F))
		for layer in ("sit/" + cape, "sit/body/" + body, "head/" + head) + ((("sit/gear/" if gear in MANTLES else "gear/") + gear,) if gear else ()):
			part = characters.in_color(layer).crop((0, 0, armor.F, armor.F))
			moved = Image.new("RGBA", part.size)
			moved.paste(part, HEAD if not layer.startswith("sit/") else (0, 0))
			im.alpha_composite(moved)
		big = im.resize((256, 256), Image.NEAREST)
		board.paste(big, (i % 5 * 256, i // 5 * 256), big)
	board.save(path)


if __name__ == "__main__":
	main()
