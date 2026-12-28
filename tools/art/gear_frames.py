"""Draws the border of the gear tiles, one for each grade and number of stars.

Run from the project root:
    python3 tools/art/gear_frames.py [--preview out.png]

Writes assets/sprites/ui/gear_borders.png: a row per grade, a column per star, each 60x62 with the 40x42 tile at (10, 10)
(UITheme.gear_border). The frame is the grade's material, kept neutral; its color is an accent: a thin line, a point at each
corner and the crest. More stars, more of it: 1 is the bare frame, 2 has the corners, 3 the crest, 4 all of it.
"""

import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

from gear_crests import INK, R, crest, rgb

ROOT = Path(__file__).resolve().parents[2]
COLORS = ["9aa0a8", "5fbf5a", "4a8fe0", "a95fe0", "f0a040", "e03a3a", "f0dc8c", "2fd6b0", "ff5ad2", "b4ff28"]  # Balance.GRADE_COLORS
W, H = 40, 42  # the tile, in art pixels
PAD = 10


# --- Shapes: each is a set of (x, y) in tile pixels; negative is outside the tile ---

def ring(a, b):
	"""The tile's outline from a to b pixels in (negative is out)."""
	return {(x, y) for x in range(-9, W + 9) for y in range(-9, H + 9) if a <= min(x, y, W - 1 - x, H - 1 - y) <= b}


def rect(x0, y0, x1, y1):
	return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def disc(cx, cy, r):
	return {(x, y) for x in range(int(cx - r) - 1, int(cx + r) + 2) for y in range(int(cy - r) - 1, int(cy + r) + 2)
			if (x - cx) ** 2 + (y - cy) ** 2 <= r * r}


def poly(*pts):
	im = Image.new("1", (240, 240))
	ImageDraw.Draw(im).polygon([((x + 30) * 3 + 1, (y + 30) * 3 + 1) for x, y in pts], fill=1)
	return {(x - 30, y - 30) for x in range(80) for y in range(80) if im.getpixel((x * 3 + 1, y * 3 + 1))}


def mx(s):
	return {(W - 1 - x, y) for x, y in s}


def my(s):
	return {(x, H - 1 - y) for x, y in s}


def four(s):
	return [s, mx(s), my(s), mx(my(s))]


class Frame:
	def __init__(self, seed):
		self.px = {}
		self.rnd = random.Random(seed)

	def part(self, cells, ramp, ink=True, flat=None):
		"""Lays a part on: lit on its upper left, shaded on its lower right, inked round and over what's under it."""
		tones = [rgb(c) for c in R[ramp]]
		if ink:
			for x, y in cells:
				for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
					if (x + dx, y + dy) not in cells:
						self.px[(x + dx, y + dy)] = rgb(INK)
		for x, y in cells:
			lit = ((x - 1, y) not in cells) + ((x, y - 1) not in cells)
			shade = ((x + 1, y) not in cells) + ((x, y + 1) not in cells)
			t = 1 + (lit > shade) + (lit == 2 and shade == 0) - (shade > lit)
			self.px[(x, y)] = tones[flat if flat is not None else t]
		return cells

	def dots(self, cells, ramp, tone):
		for c in cells:
			self.px[c] = rgb(R[ramp][tone])

	def rivet(self, x, y, ramp):
		self.part(rect(x, y, x + 1, y + 1), ramp, flat=2)
		self.dots([(x, y)], ramp, 3)
		self.dots([(x + 1, y + 1)], ramp, 0)

	def grit(self, cells, ramp, tone, share):
		self.dots([c for c in sorted(cells) if self.rnd.random() < share], ramp, tone)

	def image(self, grade):
		im = Image.new("RGBA", (W + PAD * 2, H + PAD * 2))
		c = COLORS[grade]
		back = tuple(int(int(c[i:i + 2], 16) * 0.09 + 12) for i in (0, 2, 4)) + (255,)
		for x, y in rect(0, 0, W - 1, H - 1):
			im.putpixel((x + PAD, y + PAD), back)
		for (x, y), v in self.px.items():
			if -PAD <= x < W + PAD and -PAD <= y < H + PAD:
				im.putpixel((x + PAD, y + PAD), v)
		return im


BAND = ring(-2, 1)


def around(d=0):
	"""The cells of the outline d pixels in, in order, clockwise from the upper left."""
	x0, y0, x1, y1 = d, d, W - 1 - d, H - 1 - d
	return ([(x, y0) for x in range(x0, x1)] + [(x1, y) for y in range(y0, y1)]
			+ [(x, y1) for x in range(x1, x0, -1)] + [(x0, y) for y in range(y1, y0, -1)])


def border(g, stars):
	"""The border of a grade's item: 1 star is the bare frame, 2 adds the corners, 3 the crest, 4 the rest of it and a foot.
	The crests are drawn in gear_crests.py, all but Rusted's: the user kept its plain bolted plate."""
	f = Frame(g)
	caps = lambda ramp, n=3: [f.part(c, ramp) for c in four(rect(-2, -2, n, 1) | rect(-2, -2, 1, n))]
	# A point of color on each corner.
	points = lambda ramp: [f.dots(s, ramp, 2) for s in four({(-1, -1), (0, -1), (-1, 0), (0, 0)})] + [f.dots([(x, y)], ramp, 3) for x in (-1, 39) for y in (-1, 41)]
	def foot(ramp, accent):
		f.part(poly((15, 40), (24, 40), (22, 43), (19.5, 45), (17, 43)), ramp)
		f.dots(rect(19, 42, 20, 43), accent, 2)
		f.dots([(19, 42)], accent, 3)

	if g == 0:  # scrap with two rusted patches; a riveted plate
		b = BAND - {(9, -2), (10, -2), (41, 14), (41, 15), (-2, 27), (-2, 28), (23, 43), (24, 43)}
		f.part(b, "scrap")
		f.grit(b, "rust", 1, 0.04)
		if stars >= 2:
			for x, y in ((-1, -1), (39, -1), (-1, 41), (39, 41)):
				f.rivet(x, y, "iron")
		if stars >= 3:
			f.part(poly((14, -4), (25, -3), (25, 2), (13, 2)), "rust")
			f.rivet(15, -1, "scrap")
			f.rivet(23, -1, "scrap")
		if stars == 4:
			for p in (rect(-2, 30, 1, 38), rect(38, 18, 41, 26)):
				f.part(p, "rust")
			foot("rust", "scrap")
	elif g == 1:  # an iron strap with green let in
		f.part(BAND, "iron")
		f.dots(ring(0, 0), "green", 1)
		if stars >= 2:
			caps("iron")
			points("green")
		if stars == 4:
			foot("iron", "green")
	elif g == 2:  # steel and blue
		f.part(BAND, "dull_steel")
		f.dots(ring(0, 0), "blue", 1)
		if stars >= 2:
			caps("dull_steel", 3)
			points("blue")
		if stars == 4:
			foot("dull_steel", "blue")
	elif g == 3:  # pale metal lined in violet
		f.part(BAND, "dull_moon")
		f.dots(ring(0, 0), "violet", 1)
		if stars >= 2:
			for x in (-0.5, 39.5):
				for y in (-0.5, 41.5):
					f.part(disc(x, y, 2.3), "dull_moon")
			points("violet")
		if stars == 4:
			foot("dull_moon", "violet")
	elif g == 4:  # charred beams, a few live cracks
		f.part(BAND, "char")
		for x, y in ((6, -1), (31, 0), (39, 9), (40, 27), (28, 41), (9, 42), (-1, 31), (0, 13))[::3 - min(stars, 2)]:
			dx, dy = (1, 0) if y < 2 or y > 39 else (0, 1)
			f.dots([(x, y), (x + dx * 3, y + dy * 3)], "ember", 0)
			f.dots([(x + dx, y + dy), (x + dx * 2, y + dy * 2)], "ember", 2)
		if stars >= 2:
			caps("char", 3)
			points("ember")
		if stars == 4:
			foot("char", "ember")
	elif g == 5:  # black glass, one red line
		f.part(BAND, "glass")
		f.dots(ring(0, 0), "blood", 1)
		if stars >= 2:
			for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
				f.part(s, "glass")
			points("blood")
		if stars == 4:
			foot("glass", "blood")
	elif g == 6:  # white and gold
		f.part(BAND, "ivory")
		f.dots(ring(0, 0), "gold", 1)
		if stars >= 2:
			caps("ivory", 3)
			points("halo")
		if stars == 4:
			foot("ivory", "halo")
	elif g == 7:  # black steel, a thin line of light
		f.part(BAND, "black")
		f.dots(ring(0, 0), "teal", 1)
		if stars >= 2:
			for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
				f.part(s, "black")
			points("teal")
		if stars == 4:
			foot("black", "teal")
	elif g == 8:  # smooth shell with a bright seam
		f.part(BAND, "dusk")
		f.dots(ring(0, 0), "pink", 0)
		if stars >= 2:
			for s in four(poly((-5, -5), (0, -3), (2, 1), (1, 2), (-3, 0))):
				f.part(s, "dusk")
			points("pink")
		if stars == 4:
			foot("dusk", "pink")
	elif g == 9:  # scales, with bone at the corners
		f.part(BAND, "scale")
		for i, (x, y) in enumerate(around(-1)):
			if i % 4 == 0:
				f.dots([(x, y), (x + 1, y + 1)], "scale", 3)
				f.dots([(x + 1, y)], "scale", 0)
		f.dots(ring(1, 1), "lime", 0)
		if stars >= 2:
			for s in four(rect(-2, -2, 1, 1)):
				f.part(s, "bone")
		if stars == 4:
			foot("scale", "lime")
	im = f.image(g)
	if stars >= 3 and g > 0:
		im.alpha_composite(crest(g, stars))
	return im


def main():
	w, h = W + PAD * 2, H + PAD * 2
	sheet = Image.new("RGBA", (w * 4, h * len(COLORS)))
	for g in range(len(COLORS)):
		for t in range(4):
			sheet.paste(border(g, t + 1), (t * w, g * h))
	out = ROOT / "assets/sprites/ui/gear_borders.png"
	sheet.save(out)
	print("wrote", out)
	if "--preview" in sys.argv:  # with the weapons in them, two grades side by side
		board = Image.new("RGBA", (w * 8 + 12, h * ((len(COLORS) + 1) // 2)), (22, 24, 30, 255))
		for rank in range(len(COLORS) * 4):
			g, t = rank // 4, rank % 4
			im = sheet.crop((t * w, g * h, t * w + w, g * h + h))
			im.alpha_composite(Image.open(ROOT / f"assets/sprites/icons/gear/weapon_{rank}.png").convert("RGBA"), (PAD + 4, PAD + 4))
			board.alpha_composite(im, (t * w + (g % 2) * (w * 4 + 12), g // 2 * h))
		board.resize((board.width * 3, board.height * 3), 0).save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
	main()
