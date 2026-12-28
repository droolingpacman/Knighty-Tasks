"""New crests for the gear borders, drawn with the forge's pencil. Samples: the game still has gear_frames.py's own.

Run from the project root:
    python3 tools/art/gear_crests.py OUT_DIR

Writes OUT_DIR/crests.png (each grade at 3 and 4 stars, the game's beside the new one) and OUT_DIR/gear_borders.png, the whole
sheet as the game would have it. Coordinates are a border's own 60x62: the tile starts at (10, 10), the frame's top is rows 8 to
11, and the item's picture starts at row 14, so a crest ends by about row 13.
"""

import math
import sys
from pathlib import Path
from types import SimpleNamespace

from PIL import Image

import gear_frames as gf
from forge import MATERIALS
from forge_draw import Sheet, outlined

SIZE = (60, 62)
MID = 30


def paint(ramp):
	"""One of the borders' four-tone colors as a material for the pencil, in six."""
	name = "gear_" + ramp
	if name not in MATERIALS:
		d, m, l, g = (gf.rgb(c)[:3] for c in gf.R[ramp])
		mix = lambda a, b, t: tuple(round(x + (y - x) * t) for x, y in zip(a, b))
		MATERIALS[name] = SimpleNamespace(tones=[mix((11, 12, 16), d, 0.6), d, m, l, mix(l, g, 0.5), g])
	return name


class Crest:
	def __init__(self):
		self.im = Image.new("RGBA", SIZE)

	def part(self, ramp, shape, planes=(), lines=(), dots=(), sides=False):
		"""A part inked round: its shape in one tone, then planes, lines and dots of others. `sides`: on the left and, mirrored, on the right."""
		for flip in ((False, True) if sides else (False,)):
			at = lambda pts, d=0: [(MID * 2 - d - x, y) for x, y in pts] if flip else list(pts)
			s = Sheet(*SIZE, paint(ramp), rough=0)
			s.plane(at(shape[1]), shape[0], only=False)
			for tone, pts in planes:
				s.plane(at(pts), tone)
			for tone, pts in lines:
				s.line(at(pts, 1), tone)
			for tone, pts in dots:
				s.dots(at(pts, 1), tone)
			self.im.alpha_composite(outlined(s.image()))

	def dots(self, ramp, tone, spots):
		"""Single pixels over all of it."""
		for x, y in spots:
			self.im.putpixel((x, y), (*MATERIALS[paint(ramp)].tones[tone], 255))


def around(cx, cy, r, n=20):
	return [(cx + r * math.cos(i * 2 * math.pi / n), cy + r * math.sin(i * 2 * math.pi / n)) for i in range(n)]


RAYS = ([(x, y) for x in (29, 30) for y in (2, 3, 12, 13)] + [(x, y) for y in (7, 8) for x in (24, 25, 34, 35)]
	+ [(29 - k, 7 - k) for k in (3, 4, 5)] + [(30 + k, 7 - k) for k in (3, 4, 5)] + [(29 - k, 8 + k) for k in (3, 4)] + [(30 + k, 8 + k) for k in (3, 4)])


def rays(c, ramp, tone):
	"""Rays that grow out of a disc of radius 4: set by hand, since the pencil drops what's this thin, and its ink would cut them off."""
	c.dots(ramp, tone, RAYS)
	c.im = outlined(c.im)


def crest(g, stars):
	c, full = Crest(), stars == 4
	if g == 0:  # a torn plate, bolted over a strap
		if full:
			c.part("scrap", (2, [(19, 8), (41, 7), (41, 11), (19, 12)]), [(3, [(19, 8), (41, 7), (41, 8), (19, 9)])], dots=[(0, [(21, 10), (38, 9)]), (5, [(20, 9), (37, 8)])])
		c.part("rust", (2, [(24, 5), (35, 6), (36, 9), (35, 12), (24, 12)]), [(3, [(24, 5), (35, 6), (35, 8), (29, 7), (24, 8)]), (1, [(24, 11), (36, 11), (36, 13), (24, 13)])],
			dots=[(4, [(24, 5), (25, 5), (26, 5), (31, 6)]), (1, [(29, 9), (30, 9), (30, 10), (28, 7)])])
		for x in (25, 33):
			c.dots("scrap", 4, [(x, 8)])
			c.dots("scrap", 2, [(x + 1, 8), (x, 9)])
			c.dots("scrap", 0, [(x + 1, 9)])
	elif g == 1:  # a cut stone, then its iron setting
		if full:
			c.part("iron", (2, [(20, 12), (21, 9), (24, 8), (25, 5), (28, 7), (28, 12)]), [(4, [(21, 10), (21, 9), (24, 8), (25, 5), (26, 6), (25, 9)]), (1, [(20, 11), (28, 11), (28, 12), (20, 12)])], sides=True)
		c.part("green", (2, [(28, 5), (32, 5), (34, 8), (31, 12), (29, 12), (26, 8)]),
			[(4, [(28, 5), (32, 5), (32, 7), (28, 7)]), (3, [(26, 8), (28, 5), (28, 7), (29, 12)]), (1, [(34, 8), (32, 7), (31, 12)])], dots=[(5, [(28, 6), (29, 6)])])
	elif g == 2:  # a knight's shield, then two swords behind it
		if full:
			c.part("dull_steel", (3, [(19, 3), (22, 4), (29, 10), (27, 12), (20, 6)]), [(5, [(19, 3), (22, 4), (29, 10), (28, 10), (21, 5)])], sides=True)
		c.part("dull_steel", (4, [(25, 4), (35, 4), (35, 9), (33, 11), (30, 13), (27, 11), (25, 9)]), [(2, [(34, 5), (35, 4), (35, 9), (33, 11), (30, 13), (30, 12), (34, 9)])])
		c.dots("blue", 3, [(x, y) for y in range(5, 12) for x in range(26 + max(0, y - 8), 30)])
		c.dots("blue", 1, [(x, y) for y in range(5, 12) for x in range(30, 34 - max(0, y - 8))])
		c.dots("dull_steel", 5, [(29, y) for y in range(5, 11)] + [(x, 7) for x in range(27, 32)])
		c.dots("dull_steel", 3, [(30, y) for y in range(5, 11)] + [(32, 7)])
	elif g == 3:  # a lying crescent, then its stone and two stars
		c.part("moon", (3, [(22, 3), (24, 8), (27, 10), (30, 10.6), (33, 10), (36, 8), (38, 3), (38, 7), (36, 11), (32, 13), (28, 13), (24, 11), (22, 7)]),
			[(5, [(22, 3), (24, 8), (27, 10), (30, 10.6), (30, 11.5), (26, 11), (23, 8)]), (1, [(38, 5), (38, 7), (36, 11), (32, 13), (28, 13), (28, 12), (33, 12), (36, 9)])])
		if full:
			c.part("violet", (3, [(30, 2), (33, 5.5), (30, 9), (27, 5.5)]), [(5, [(30, 2), (30, 5.5), (27, 5.5)]), (1, [(33, 5.5), (30, 9), (30, 5.5)])])
			c.part("moon", (4, [(19, 7), (20, 9), (22, 10), (20, 11), (19, 13), (18, 11), (16, 10), (18, 9)]), dots=[(5, [(18, 9), (19, 9)])], sides=True)
	elif g == 4:  # an ember set in gold, then its rays
		if full:
			rays(c, "gold", 3)
		c.part("gold", (3, around(30, 8, 4.1)), [(1, [(35, 6), (35, 13), (27, 13), (33, 10)])], dots=[(5, [(28, 5), (27, 6)])])
		c.dots("ember", 1, [(x, y) for x in range(28, 32) for y in range(6, 11)] + [(27, 7), (27, 8), (27, 9), (32, 7), (32, 8), (32, 9)])
		c.dots("ember", 3, [(28, 7), (29, 7), (30, 7), (28, 8), (29, 8), (30, 8), (29, 9), (30, 6)])
		c.dots("ember", 5, [(29, 7), (29, 8)])
		if full:
			c.dots("gold", 3, RAYS)
	elif g == 5:  # a skull, then its horns
		if full:
			c.part("bone", (1, [(27, 7), (27, 11), (22, 11), (19, 8), (18, 4), (21, 7), (24, 8)]), [(3, [(27, 7), (27, 9), (22, 9), (19, 7), (18, 4), (21, 7), (24, 8)])], [(0, [(23, 7), (23, 11)]), (0, [(21, 7), (20, 10)])], sides=True)
		c.part("bone", (3, [(27, 3), (33, 3), (35, 5), (35, 8), (33, 10), (33, 13), (27, 13), (27, 10), (25, 8), (25, 5)]),
			[(4, [(27, 3), (32, 3), (32, 5), (30, 6), (25, 6), (25, 5)]), (2, [(34, 4), (35, 5), (35, 8), (33, 10), (33, 13), (32, 13), (32, 10), (34, 8)])], dots=[(5, [(27, 3), (28, 3), (26, 4), (27, 4)])])
		c.dots("glass", 0, [(26, 6), (27, 7), (28, 7), (26, 7), (27, 8), (28, 8), (33, 6), (32, 7), (31, 7), (33, 7), (32, 8), (31, 8), (29, 9), (30, 9), (28, 12), (30, 12), (32, 12), (31, 3), (31, 4)])
		c.dots("blood", 3, [(27, 7), (32, 7)])
	elif g == 6:  # a halo round a light, then its wings
		if full:
			c.part("white", (3, [(27, 7), (27, 12), (23, 12), (20, 10), (18, 7), (16, 3), (20, 5), (24, 6)]),
				[(5, [(27, 7), (24, 6), (20, 5), (16, 3), (18, 6), (22, 8), (27, 9)]), (2, [(27, 11), (27, 12), (23, 12), (20, 10), (22, 10)])],
				[(1, [(18, 6), (21, 8), (26, 9)]), (1, [(21, 10), (26, 10)])], sides=True)
		c.part("halo", (3, around(30, 8, 4.2)), [(5, [(25, 3), (33, 3), (25, 10)]), (1, [(35, 7), (35, 13), (28, 13)])])
		c.dots("ivory", 0, [(x, y) for x in range(27, 33) for y in range(5, 10) if (x - 29.5) ** 2 + (y - 7.5) ** 2 < 6])
		c.dots("white", 5, [(29, 7), (30, 7), (29, 8), (30, 8)])
	elif g == 7:  # the sun put out, then its corona
		if full:
			rays(c, "teal", 2)
		c.part("teal", (3, around(30, 8, 4.2)), [(5, [(24, 3), (32, 3), (25, 11)]), (2, [(35, 7), (35, 13), (28, 13)])])
		c.dots("black", 0, [(x, y) for x in range(26, 35) for y in range(4, 13) if (x - 29.9) ** 2 + (y - 7.9) ** 2 < 8.5])
		c.dots("black", 2, [(31, 10), (32, 9), (30, 10)])
		if full:
			c.dots("teal", 2, RAYS)
	elif g == 8:  # a crystal, then two that lean away from it
		if full:
			c.part("shell", (2, [(28, 12), (22, 12), (19, 8), (19, 4), (23, 6)]), [(4, [(22, 12), (19, 8), (19, 4), (24, 12)]), (1, [(28, 12), (26, 12), (22, 6), (23, 6)])], sides=True)
		c.part("pink", (2, [(27, 13), (26, 6), (30, 2), (34, 6), (33, 13)]), [(4, [(27, 13), (26, 6), (30, 2), (29, 7), (29.5, 13)]), (1, [(33, 13), (34, 6), (32, 7), (32, 13)])], [(5, [(29, 4), (29, 11)])], [(5, [(27, 7), (27, 8)])])
	elif g == 9:  # a dragon's brow over the edge, then its horns
		if full:
			c.part("bone", (1, [(18, 8), (18, 12), (11, 12), (7, 9), (6, 3), (9, 7), (12, 8)]), [(3, [(18, 8), (18, 10), (11, 10), (7, 8), (6, 3), (9, 7), (12, 8)])], [(4, [(11, 8), (16, 8)]), (0, [(15, 8), (15, 12)]), (0, [(12, 8), (11, 12)]), (0, [(9, 7), (8, 9)])], sides=True)
		c.part("scale", (1, [(21, 11), (22, 7), (26, 5), (28, 6), (30, 3), (32, 6), (34, 5), (38, 7), (39, 11), (34, 12), (32, 14), (28, 14), (26, 12)]),
			[(3, [(22, 8), (26, 5), (29, 7), (30, 3), (31, 7), (34, 5), (38, 8), (33, 9), (27, 9)]), (3, [(29, 7), (31, 7), (31, 13), (29, 13)])], [(0, [(23, 8), (28, 9)]), (0, [(36, 8), (31, 9)])], [(5, [(25, 6), (26, 5), (29, 5), (29, 9)]), (0, [(28, 13), (31, 13)])])
		c.dots("lime", 3, [(24, 9), (25, 9), (26, 10), (35, 9), (34, 9), (33, 10)])
		c.dots("lime", 5, [(25, 9), (34, 9)])
		c.dots("lime", 1, [(25, 10), (34, 10), (27, 10), (32, 10)])
	return c.im


def border(g, stars):
	"""The border with the new crest: the frame and corners, and below the crest all that the stars add."""
	im = gf.border(g, min(stars, 2)).image(g)
	if stars >= 3:
		im.paste(gf.border(g, stars).image(g).crop((0, 20, *SIZE)), (0, 20))
		im.alpha_composite(crest(g, stars))
	return im


def main():
	out = Path(sys.argv[1])
	w, h = SIZE
	n = len(gf.COLORS)
	sheet = Image.new("RGBA", (w * 4, h * n))
	board = Image.new("RGBA", (w * 8 + 24, h * 5), (22, 24, 30, 255))
	for g in range(n):
		for t in range(4):
			sheet.paste(border(g, t + 1), (t * w, g * h))
			if t >= 2:
				icon = Image.open(gf.ROOT / f"assets/sprites/icons/gear/weapon_{g * 4 + t}.png").convert("RGBA")
				for new, im in enumerate((gf.border(g, t + 1).image(g), border(g, t + 1))):
					im.alpha_composite(icon, (14, 14))
					board.alpha_composite(im, ((new * 2 + t - 2) * w + new * 4 + g % 2 * (w * 4 + 16), g // 2 * h))
	sheet.save(out / "gear_borders.png")
	board.resize((board.width * 4, board.height * 4), 0).save(out / "crests.png")


if __name__ == "__main__":
	main()
