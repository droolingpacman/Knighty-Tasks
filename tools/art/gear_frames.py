"""Draws the border of the gear tiles, one for each grade and number of stars.

Run from the project root:
    python3 tools/art/gear_frames.py [--preview out.png]

Writes assets/sprites/ui/gear_borders.png: a row per grade, a column per star, each 60x62 with the 40x42 tile at (10, 10)
(UITheme.gear_border). The frame is the grade's material, kept neutral; its color is an accent: a thin line, a point at each
corner and the crest. More stars, more of it: 1 is the bare frame, 2 has the corners, 3 the crest, 4 all of it.
"""

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
COLORS = ["9aa0a8", "5fbf5a", "4a8fe0", "a95fe0", "f0a040", "e03a3a", "f0dc8c", "2fd6b0", "ff5ad2", "b4ff28"]  # Balance.GRADE_COLORS
W, H = 40, 42  # the tile, in art pixels
PAD = 10
INK = "#0b0c10"

# Ramps: dark, middle, light, glint.
R = {
	"dull_steel": ["#363e4a", "#58626f", "#7e8997", "#b0bac6"],
	"dull_moon": ["#383444", "#5a5468", "#827c92", "#b8b2c8"],
	"ivory": ["#4a443a", "#79705f", "#a59b86", "#d4cbb4"],
	"dusk": ["#261e28", "#42353f", "#64525f", "#94808e"],
	"scrap": ["#45474d", "#737880", "#9aa0a8", "#c8ccd2"],
	"rust": ["#4e2a1a", "#7c4426", "#a86236", "#d08a50"],
	"thorn": ["#3c1018", "#6c1a26", "#a82c3a", "#f07070"],
	"iron": ["#33363d", "#555a64", "#7d838e", "#aab0ba"],
	"green": ["#245a2c", "#3c8c40", "#5fbf5a", "#b0f09a"],
	"blue": ["#1c3c7c", "#2c62b4", "#4a8fe0", "#a8d8ff"],
	"moon": ["#5c5080", "#9084b8", "#c4b8e4", "#f6f0ff"],
	"violet": ["#44207a", "#7838b4", "#a95fe0", "#e0b0ff"],
	"char": ["#1e1c20", "#38343a", "#544e54", "#7a7074"],
	"ember": ["#8c2c10", "#d8601c", "#f0a040", "#ffe8a0"],
	"gold": ["#6c4418", "#a87428", "#dca840", "#fff0a8"],
	"glass": ["#140c12", "#2a1820", "#4a2430", "#90384a"],
	"blood": ["#5c1018", "#a01c24", "#e03a3a", "#ff9080"],
	"bone": ["#6c5c50", "#a89880", "#d8ccac", "#fff8e0"],
	"white": ["#8c8474", "#c8c0ac", "#f0ead8", "#ffffff"],
	"halo": ["#8c6828", "#c89c44", "#f0dc8c", "#fffce0"],
	"black": ["#14181c", "#262e34", "#3e4a52", "#687a82"],
	"teal": ["#0c5c54", "#1c9c88", "#2fd6b0", "#c0fff0"],
	"shell": ["#4c1444", "#8c2474", "#c83ca4", "#ff8ce0"],
	"pink": ["#a02484", "#e03cb4", "#ff5ad2", "#ffe0fa"],
	"scale": ["#14241a", "#24402a", "#3c6438", "#64904c"],
	"lime": ["#3c6c10", "#74b41c", "#b4ff28", "#f0ffb0"],
}


def rgb(h):
	return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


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


def horn(p0, p1, p2, a, b=0.5):
	"""A bend through three points, tapering from radius a to b."""
	out = set()
	for i in range(61):
		t = i / 60
		x = (1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0]
		y = (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]
		r = a + (b - a) * t
		out |= disc(x, y, r) if r > 0.75 else {(round(x), round(y))}
	return out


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

	def gem(self, cx, cy, ramp, r=1.5):
		self.part(disc(cx, cy, r), ramp)
		self.dots([(math.floor(cx - 0.5), math.floor(cy - 0.5))], ramp, 3)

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
	"""The border of a grade's item: 1 star is the bare frame, 2 adds the corners, 3 the crest, 4 the rest of it and a foot."""
	f = Frame(g)
	both = lambda s, ramp: (f.part(s, ramp), f.part(mx(s), ramp))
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
	elif g == 1:  # an iron strap with green let in; a green stone
		f.part(BAND, "iron")
		f.dots(ring(0, 0), "green", 1)
		if stars >= 2:
			caps("iron")
			points("green")
		if stars == 4:
			f.part(poly((14, 1), (16, -4), (23, -4), (25, 1)), "iron")
			foot("iron", "green")
		if stars >= 3:
			f.gem(19.5, -1.5, "green", 2)
	elif g == 2:  # steel and blue; a small shield
		f.part(BAND, "dull_steel")
		f.dots(ring(0, 0), "blue", 1)
		if stars >= 2:
			caps("dull_steel", 3)
			points("blue")
		if stars == 4:
			both(poly((9, 0), (12, -4), (16, -3), (16, 1)), "dull_steel")
			foot("dull_steel", "blue")
		if stars >= 3:
			f.part(poly((15, -5), (24, -5), (24, 0), (19.5, 4), (15, 0)), "dull_steel")
			f.part(poly((17, -3), (22, -3), (22, 0), (19.5, 2), (17, 0)), "blue", ink=False)
	elif g == 3:  # pale metal lined in violet; a crescent round a stone
		f.part(BAND, "dull_moon")
		f.dots(ring(0, 0), "violet", 1)
		if stars >= 2:
			for x in (-0.5, 39.5):
				for y in (-0.5, 41.5):
					f.part(disc(x, y, 2.3), "dull_moon")
			points("violet")
		if stars >= 3:
			f.part(disc(19.5, -1.5, 5.4) - disc(19.5, -4, 4.4), "moon")
		if stars == 4:
			f.gem(19.5, -2.5, "violet", 1.6)
			both(disc(10.5, -0.5, 1.6), "moon")
			foot("dull_moon", "violet")
	elif g == 4:  # charred beams, a few live cracks; a small sun
		f.part(BAND, "char")
		for x, y in ((6, -1), (31, 0), (39, 9), (40, 27), (28, 41), (9, 42), (-1, 31), (0, 13))[::3 - min(stars, 2)]:
			dx, dy = (1, 0) if y < 2 or y > 39 else (0, 1)
			f.dots([(x, y), (x + dx * 3, y + dy * 3)], "ember", 0)
			f.dots([(x + dx, y + dy), (x + dx * 2, y + dy * 2)], "ember", 2)
		if stars >= 2:
			caps("char", 3)
			points("ember")
		if stars >= 3:
			sun = disc(19.5, -1.5, 3)
			for i in range(8 if stars == 4 else 0):
				a = i * math.pi / 4
				sun |= horn((19.5, -1.5), (19.5 + 2 * math.cos(a), -1.5 + 2 * math.sin(a)), (19.5 + 5 * math.cos(a), -1.5 + 5 * math.sin(a)), 1.8)
			f.part(sun, "gold")
			f.gem(19.5, -1.5, "ember", 1.6)
		if stars == 4:
			foot("char", "ember")
	elif g == 5:  # black glass, one red line; a small horned skull
		f.part(BAND, "glass")
		f.dots(ring(0, 0), "blood", 1)
		if stars >= 2:
			for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
				f.part(s, "glass")
			points("blood")
		if stars == 4:
			both(horn((17, -2), (12, -1), (11, -5), 1.6, 0.5), "thorn")
			foot("glass", "blood")
		if stars >= 3:
			f.part(rect(16, -5, 23, -1) | rect(17, -6, 22, -6) | rect(17, 0, 22, 0) | rect(18, 1, 21, 2), "bone", flat=2)
			f.dots(rect(17, -6, 20, -6) | {(16, -5)}, "bone", 3)
			f.dots({(23, y) for y in range(-5, 0)} | {(22, 0), (18, 1), (21, 1)}, "bone", 1)
			f.dots(rect(17, -3, 18, -1) | rect(21, -3, 22, -1) | {(19, 0), (20, 0), (19, 2), (20, 2)}, "glass", 0)
			f.dots({(18, -2), (21, -2)}, "blood", 2)
	elif g == 6:  # white and gold; a halo between two short wings
		f.part(BAND, "ivory")
		f.dots(ring(0, 0), "gold", 1)
		if stars >= 2:
			caps("ivory", 3)
			points("halo")
		if stars == 4:
			wing = rect(12, -1, 17, 1) | rect(10, -2, 15, -1) | rect(8, -4, 13, -3) | {(7, -5), (8, -5), (9, -5), (10, -5)}
			both(wing, "white")
			f.dots({c for w in (wing, mx(wing)) for c in w if c[1] in (-3, -1)}, "white", 1)
			foot("ivory", "halo")
		if stars >= 3:
			f.part(disc(19.5, -1.5, 4) - disc(19.5, -1.5, 2), "halo")
			f.dots(rect(19, -2, 20, -1), "white", 3)
	elif g == 7:  # black steel, a thin line of light; the eclipse
		f.part(BAND, "black")
		f.dots(ring(0, 0), "teal", 1)
		if stars >= 2:
			for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
				f.part(s, "black")
			points("teal")
		if stars == 4:
			for i in range(8):
				a = i * math.pi / 4
				f.part(horn((19.5, -1.5), (19.5 + 3 * math.cos(a), -1.5 + 3 * math.sin(a)), (19.5 + 6 * math.cos(a), -1.5 + 6 * math.sin(a)), 1.2), "teal", ink=False)
			foot("black", "teal")
		if stars >= 3:
			f.part(disc(19.5, -1.5, 4), "teal", flat=2)
			f.dots(disc(19.5, -1.5, 3), "black", 0)
	elif g == 8:  # smooth shell with a bright seam; three crystals
		f.part(BAND, "dusk")
		f.dots(ring(0, 0), "pink", 0)
		if stars >= 2:
			for s in four(poly((-5, -5), (0, -3), (2, 1), (1, 2), (-3, 0))):
				f.part(s, "dusk")
			points("pink")
		if stars == 4:
			both(poly((14, 1), (12, -3), (14, -4), (18, 1)), "shell")
			foot("dusk", "pink")
		if stars >= 3:
			f.part(poly((17, 1), (16, -3), (19.5, -7), (23, -3), (22, 1)), "pink")
			f.dots({(19, y) for y in range(-4, 0)}, "pink", 3)
	elif g == 9:  # scales; a dragon's eye, and short horns at the top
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
			both(horn((3, 0), (-4, 1), (-4, -6), 2, 0.5), "bone")
			foot("scale", "lime")
		if stars >= 3:
			f.part(poly((12, 1), (15, -4), (24, -4), (27, 1), (19.5, 4)), "scale")
			f.part(rect(16, -2, 23, -1) | rect(17, -3, 22, 0), "lime", flat=2)
			f.dots(rect(17, 0, 22, 0), "lime", 1)
			f.dots({(18, -2)}, "lime", 3)
			f.dots(rect(19, -3, 20, 0), "scale", 0)
	return f


def main():
	w, h = W + PAD * 2, H + PAD * 2
	sheet = Image.new("RGBA", (w * 4, h * len(COLORS)))
	for g in range(len(COLORS)):
		for t in range(4):
			sheet.paste(border(g, t + 1).image(g), (t * w, g * h))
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
