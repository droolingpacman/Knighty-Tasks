"""Samples of a border for each gear grade, in four directions. Not in the game: nothing here writes to assets/.

Run from the project root:
    python3 tools/art/gear_frames.py OUT_DIR

Writes OUT_DIR/<direction>_<grade>.png (60x62, the 40x42 tile at (10, 10)) and a board of each direction:
band (the whole border is the grade's material), corners (a thin rail and an ornament at each corner),
crown (a piece of its own outline, with a crest on top) and mix (a calm band with one small crest).
"""

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
GRADES = ["Rusted", "Iron", "Steel", "Moonsteel", "Ashen", "Abyssal", "Hallowed", "Eclipsed", "Primordial", "Wyrmforged"]
COLORS = ["9aa0a8", "5fbf5a", "4a8fe0", "a95fe0", "f0a040", "e03a3a", "f0dc8c", "2fd6b0", "ff5ad2", "b4ff28"]  # Balance.GRADE_COLORS
W, H = 40, 42  # the tile, in art pixels
PAD = 10
INK = "#0b0c10"

# Ramps: dark, middle, light, glint.
R = {
	"dull_steel": ["#363e4a", "#58626f", "#7e8997", "#b0bac6"], "dull_moon": ["#383444", "#5a5468", "#827c92", "#b8b2c8"],
	"ivory": ["#4a443a", "#79705f", "#a59b86", "#d4cbb4"], "dusk": ["#261e28", "#42353f", "#64525f", "#94808e"],
	"scrap": ["#45474d", "#737880", "#9aa0a8", "#c8ccd2"], "rust": ["#4e2a1a", "#7c4426", "#a86236", "#d08a50"],
	"wood": ["#3a2820", "#5e4030", "#80583c", "#a87a50"], "grey_wood": ["#3a3838", "#62605e", "#8e8e8c", "#b8b8b4"], "thorn": ["#3c1018", "#6c1a26", "#a82c3a", "#f07070"],
	"rope": ["#6a5438", "#94784c", "#bca068", "#dcc48c"],
	"iron": ["#33363d", "#555a64", "#7d838e", "#aab0ba"], "green": ["#245a2c", "#3c8c40", "#5fbf5a", "#b0f09a"],
	"steel": ["#4c5a70", "#8494ac", "#b8c6d8", "#f2f8ff"], "blue": ["#1c3c7c", "#2c62b4", "#4a8fe0", "#a8d8ff"],
	"moon": ["#5c5080", "#9084b8", "#c4b8e4", "#f6f0ff"], "violet": ["#44207a", "#7838b4", "#a95fe0", "#e0b0ff"],
	"char": ["#1e1c20", "#38343a", "#544e54", "#7a7074"], "ember": ["#8c2c10", "#d8601c", "#f0a040", "#ffe8a0"],
	"gold": ["#6c4418", "#a87428", "#dca840", "#fff0a8"],
	"glass": ["#140c12", "#2a1820", "#4a2430", "#90384a"], "blood": ["#5c1018", "#a01c24", "#e03a3a", "#ff9080"],
	"bone": ["#6c5c50", "#a89880", "#d8ccac", "#fff8e0"],
	"white": ["#8c8474", "#c8c0ac", "#f0ead8", "#ffffff"], "halo": ["#8c6828", "#c89c44", "#f0dc8c", "#fffce0"],
	"black": ["#14181c", "#262e34", "#3e4a52", "#687a82"], "teal": ["#0c5c54", "#1c9c88", "#2fd6b0", "#c0fff0"],
	"shell": ["#4c1444", "#8c2474", "#c83ca4", "#ff8ce0"], "pink": ["#a02484", "#e03cb4", "#ff5ad2", "#ffe0fa"],
	"scale": ["#14241a", "#24402a", "#3c6438", "#64904c"], "lime": ["#3c6c10", "#74b41c", "#b4ff28", "#f0ffb0"],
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

	def image(self, grade, tint=0.16):
		im = Image.new("RGBA", (W + PAD * 2, H + PAD * 2))
		c = COLORS[grade]
		back = tuple(int(int(c[i:i + 2], 16) * tint + 6 + (0.16 - tint) * 90) for i in (0, 2, 4)) + (255,)
		for x, y in rect(0, 0, W - 1, H - 1):
			im.putpixel((x + PAD, y + PAD), back)
		for (x, y), v in self.px.items():
			if -PAD <= x < W + PAD and -PAD <= y < H + PAD:
				im.putpixel((x + PAD, y + PAD), v)
		return im


# --- Band: the whole border is made of the grade's material ---

BAND = ring(-2, 1)


def around(d=0):
	"""The cells of the outline d pixels in, in order, clockwise from the upper left."""
	x0, y0, x1, y1 = d, d, W - 1 - d, H - 1 - d
	return ([(x, y0) for x in range(x0, x1)] + [(x1, y) for y in range(y0, y1)]
			+ [(x, y1) for x in range(x1, x0, -1)] + [(x0, y) for y in range(y1, y0, -1)])


def band(g):
	f = Frame(g)
	if g == 0:  # patched scrap: bitten edges, rust, odd bolts
		bites = {(9, -2), (10, -2), (30, 1), (41, 14), (41, 15), (40, 15), (-2, 27), (-2, 28), (22, 43), (23, 43), (24, 43), (23, 42), (1, 12)}
		f.part(BAND - bites, "scrap")
		for p in (rect(24, -2, 35, 1), rect(-2, 30, 1, 43), rect(38, 20, 41, 30)):
			f.part(p, "rust")
			f.grit(p, "rust", 0, 0.12)
		f.grit(BAND - bites, "rust", 1, 0.09)
		for x, y in ((-1, -1), (39, -1), (-1, 41), (39, 41), (26, -1), (39, 22)):
			f.rivet(x, y, "scrap")
	elif g == 1:  # a plain iron strap, green enamel let into it
		f.part(BAND, "iron")
		f.dots(ring(-1, 0), "green", 1)
		f.dots(ring(-1, -1), "green", 2)
		for c in four(rect(-2, -2, 4, 1) | rect(-2, -2, 1, 4)):
			f.part(c, "iron")
		for x in (-1, 39):
			for y in (-1, 20, 41):
				if y == 20:
					f.part(rect(x - 1, y - 2, x + 2, y + 3), "iron")
				f.rivet(x, y, "iron")
		for y in (-1, 41):
			f.part(rect(17, y - 1, 22, y + 2), "iron")
			f.rivet(19, y, "iron")
	elif g == 2:  # polished steel and blue, mitred like a picture frame
		f.part(BAND, "steel")
		f.dots(ring(-1, 0), "blue", 2)
		f.dots(ring(0, 0), "blue", 1)
		for c in four({(i, i) for i in range(-2, 2)}):
			f.dots(c, "steel", 3)
		for x, y in ((19.5, -0.5), (19.5, 41.5), (-0.5, 20.5), (39.5, 20.5)):
			f.part({(a, b) for a in range(-6, 48) for b in range(-6, 48) if abs(a - x) + abs(b - y) <= 4}, "steel")
			f.part({(a, b) for a in range(-6, 48) for b in range(-6, 48) if abs(a - x) + abs(b - y) <= 2}, "blue", ink=False)
			f.dots([(math.floor(x), math.floor(y))], "blue", 3)
	elif g == 3:  # pale metal, moons in every phase along it
		f.part(BAND, "moon")
		f.dots(ring(1, 1), "violet", 1)
		f.dots(ring(-2, -2), "moon", 3)
		for x, y, k in ((10.5, -0.5, 2), (19.5, -0.5, 0), (28.5, -0.5, -2), (10.5, 41.5, 2), (19.5, 41.5, 0), (28.5, 41.5, -2),
				(-0.5, 20.5, 0), (39.5, 20.5, 0)):
			f.part(disc(x, y, 3.6), "violet", flat=0)
			f.dots(disc(x, y, 3) - (disc(x + k, y, 2.7) if k else set()), "moon", 3)
			if not k:
				f.dots([(math.floor(x), math.floor(y) + 1), (math.floor(x) + 1, math.floor(y) - 1)], "moon", 2)
		for x in (-0.5, 39.5):
			for y in (-0.5, 41.5):
				f.part(disc(x, y, 3), "moon")
				f.gem(x, y, "violet")
	elif g == 4:  # charred beams, fire in the cracks
		f.part(BAND, "char")
		f.grit(BAND, "char", 0, 0.15)
		run = around(-1)
		for i in range(2, len(run), 9):
			d, n = -1, 5 + f.rnd.randrange(3)
			for k in range(n):
				x, y = run[(i + k) % len(run)]
				d = max(-2, min(1, d + f.rnd.choice((-1, 0, 1, 1))))
				ox = (1 if x < 0 else -1 if x >= W else 0) * (d + 1)
				oy = (1 if y < 0 else -1 if y >= H else 0) * (d + 1)
				f.dots([(x + ox, y + oy)], "ember", 3 if k == n // 2 else 2 if 0 < k < n - 1 else 1)
		for c in four(rect(-2, -2, 3, 1) | rect(-2, -2, 1, 3)):
			f.part(c, "gold")
		for x in (-1, 39):
			for y in (-1, 41):
				f.rivet(x, y, "ember")
	elif g == 5:  # splintered black glass, bleeding light
		edge = set(ring(-1, 1))
		run = around(-1)
		for i, (x, y) in enumerate(run):
			t = [0, 1, 2, 3, 1, 0, 1, 2, 0][i % 9]
			for k in range(t):
				edge.add((x, y - k) if y == -1 else (x, y + k) if y == H else (x - k, y) if x == -1 else (x + k, y))
		f.part(edge, "glass")
		f.dots(ring(1, 1), "blood", 1)
		for i in range(0, len(run), 9):
			for k, t in ((2, 1), (3, 2), (4, 3), (5, 2)):
				x, y = run[(i + k) % len(run)]
				s = 1 if k in (3, 4) else 0
				f.dots([(x + (s if x < 0 else -s if x >= W else 0), y + (s if y < 0 else -s if y >= H else 0))], "blood", t)
	elif g == 6:  # white enamel between gold beading
		f.part(BAND, "halo")
		f.dots(ring(-1, 0), "white", 2)
		f.dots(ring(0, 0), "white", 1)
		for i, c in enumerate(around(0)):
			if i % 4 == 0:
				f.dots([c], "gold", 1)
		for x in (-0.5, 39.5):
			for y in (-0.5, 41.5):
				f.part(disc(x, y, 3.3), "halo")
				f.dots(disc(x, y, 1.6), "white", 3)
		for y in (-0.5, 41.5):
			c = rect(17, math.floor(y) - 1, 22, math.floor(y) + 2) | rect(19, math.floor(y) - 3, 20, math.floor(y) + 4)
			f.part(c, "halo")
			f.dots(rect(19, math.floor(y), 20, math.floor(y) + 1), "white", 3)
	elif g == 7:  # black steel, one thin broken line of light
		f.part(BAND, "black")
		f.dots(ring(-1, -1), "teal", 2)
		for i, c in enumerate(around(-1)):
			if i % 11 in (0, 1):
				f.dots([c], "black", 1)
			if i % 11 == 6:
				f.dots([c], "teal", 3)
		for x, y in ((19.5, -0.5), (19.5, 41.5), (-0.5, 20.5), (39.5, 20.5)):
			f.part(disc(x, y, 4), "teal", flat=2)
			f.dots(disc(x, y, 3), "black", 0)
			f.dots(disc(x, y, 4) - disc(x + 1, y + 1, 4), "teal", 3)
	elif g == 8:  # grown crystal, white-hot inside
		run = around(-1)
		f.part(BAND, "shell")
		f.dots(ring(0, 0), "pink", 3)
		i = 0
		while i < len(run):
			n = 4 + f.rnd.randrange(4)
			x, y = run[i]
			t = 2 + f.rnd.randrange(3)
			if y == -1 and x + n < W + 1:
				f.part(poly((x, 1), (x, -t + 1), (x + n // 2, -t - 1), (x + n, 0), (x + n - 1, 1)), "pink" if i % 2 else "shell")
			elif y == H and x - n > -2:
				f.part(poly((x, H - 2), (x, H + t - 2), (x - n // 2, H + t), (x - n, H), (x - n + 1, H - 2)), "pink" if i % 2 else "shell")
			elif x == W and y + n < H + 1:
				f.part(poly((W - 2, y), (W + t - 2, y), (W + t, y + n // 2), (W, y + n), (W - 2, y + n - 1)), "pink" if i % 2 else "shell")
			elif x == -1:
				f.part(poly((1, y), (-t + 1, y), (-t - 1, y - n // 2), (0, y - n), (1, y - n + 1)), "pink" if i % 2 else "shell")
			i += n
		f.dots(ring(1, 1), "pink", 3)
	elif g == 9:  # a hide of overlapping scales, lit between
		f.part(BAND, "scale")
		run = around(-1)
		for i in range(0, len(run) - 2, 5):
			x, y = run[i]
			cx = -0.5 if x < 0 else W - 0.5 if x >= W else x + 0.5
			cy = -0.5 if y < 0 else H - 0.5 if y >= H else y + 0.5
			d = disc(cx, cy, 2.9)
			f.part(d, "scale")
			f.dots({(a, b) for a, b in d if (a, b + 1) not in d}, "lime", 2)
			f.dots([(round(cx), round(cy))], "scale", 3)
		f.dots(ring(2, 2), "lime", 1)
	return f


# --- Corners: a thin rail in the grade's color and an ornament at each corner ---

def rail(f, ramp):
	f.part(ring(-1, 0), ramp)


def corners(g):
	f = Frame(g)
	if g == 0:  # scrap plates nailed on, none quite alike
		rail(f, "scrap")
		plates = [poly((-3, -3), (8, -2), (7, 2), (2, 3), (3, 8), (-2, 9)), mx(poly((-2, -3), (10, -3), (9, 1), (1, 2), (1, 6), (-3, 7))),
				my(poly((-3, -2), (6, -3), (7, 2), (2, 2), (2, 10), (-3, 9))), mx(my(poly((-3, -3), (7, -3), (6, 0), (2, 3), (1, 7), (-2, 8))))]
		for i, p in enumerate(plates):
			f.part(p, "rust" if i in (0, 3) else "scrap")
			f.grit(p, "rust", 0 if i in (0, 3) else 1, 0.14)
		for x, y in ((-1, -1), (5, -1), (39, -1), (32, -1), (-1, 41), (-1, 35), (39, 41)):
			f.rivet(x, y, "scrap")
	elif g == 1:  # strap iron with a green stone
		rail(f, "green")
		for s in four(rect(-3, -3, 9, 1) | rect(-3, -3, 1, 9) | rect(2, 2, 3, 3)):
			f.part(s, "iron")
		for x in (-1, 39):
			for y in (-1, 41):
				f.gem(x + 0.5, y + 0.5, "green", 2)
		for x in (7, 32):
			for y in (-1, 41):
				f.dots([(x, y), (x + (1 if x < 20 else -1) * 0, y + 1)], "iron", 3)
		for y in (7, 34):
			for x in (-1, 39):
				f.dots([(x, y), (x + 1, y)], "iron", 3)
	elif g == 2:  # blades that meet in a blue shield
		rail(f, "blue")
		for s in four(poly((-3, -3), (4, -3), (13, -1), (5, 1), (1, 1), (1, 5), (-1, 13), (-3, 4))):
			f.part(s, "steel")
		for s in four(poly((-4, -4), (2, -4), (3, 0), (3, 3), (0, 3), (-4, 2))):
			f.part(s, "steel")
		for s in four(rect(-2, -2, 1, 1)):
			f.part(s, "blue")
		for x in (-2, 38):
			for y in (-2, 40):
				f.dots([(x, y)], "blue", 3)
	elif g == 3:  # a crescent holds each corner
		rail(f, "violet")
		for s in four(disc(2.5, 2.5, 7.6) - disc(5, 5, 7)):
			f.part(s, "moon", flat=2)
			f.dots({(x, y) for x, y in s if (x, y - 1) not in s or (x - 1, y) not in s}, "moon", 3)
			f.dots({(x, y) for x, y in s if (x, y + 1) not in s}, "moon", 1)
		for x in (3, 36):
			for y in (3, 38):
				f.part({(x, y), (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)}, "violet")
				f.dots([(x, y)], "violet", 3)
	elif g == 4:  # burning coals, their flames all rising
		rail(f, "ember")
		for x0, s in ((0, 1), (W - 1, -1)):
			for y0 in (0, H - 1):
				fl = lambda *p: poly(*[(x0 + s * a, y0 + b) for a, b in p])
				if y0 == 0:
					f.part(fl((-4, 1), (-5, -4), (-3, -9), (-2, -5), (0, -8), (2, -4), (4, -6), (5, -2), (9, 0), (4, 2)), "ember", flat=1)
					f.dots(fl((-3, 1), (-3, -4), (-1, -3), (0, -5), (2, -1), (4, -2), (5, 1)), "ember", 2)
					f.dots(fl((-2, 1), (-1, -2), (1, -1), (2, 1)), "ember", 3)
				else:
					f.part(fl((-4, 2), (-5, -3), (-4, -8), (-2, -4), (1, -7), (1, -2), (3, 0), (3, 2)), "ember", flat=1)
					f.dots(fl((-3, 1), (-3, -4), (-1, -2), (1, 1)), "ember", 2)
				f.part(fl((-4, 0), (0, -1), (6, 1), (5, 3), (1, 3), (1, 6), (-1, 7), (-4, 4)) if y0 == 0 else fl((-4, 0), (-3, -4), (0, -4), (1, -1), (7, -1), (8, 2), (-3, 3)), "char")
				f.dots([(x0 - s * 2, y0 + 1), (x0 - s, y0 + 2), (x0, y0 + 1), (x0 + s * 2, y0 + 1)], "ember", 2)
				f.dots([(x0 - s, y0 + 1)], "ember", 3)
	elif g == 5:  # thorns
		rail(f, "blood")
		for s in four(horn((1, 1), (-3, 0), (-6, -7), 2.4)):
			f.part(s, "thorn")
		for s in four(horn((1, 0), (6, -3), (12, -6), 2.4)) + four(horn((0, 1), (-3, 6), (-6, 12), 2.4)):
			f.part(s, "thorn")
		for s in four(poly((-2, -2), (3, -2), (5, 5), (-2, 3))):
			f.part(s, "thorn")
		for s in four({(0, 0), (1, 1), (0, 1), (2, 2), (-1, -1), (3, 3)}):
			f.dots(s, "blood", 2)
		for s in four({(1, 1)}):
			f.dots(s, "blood", 3)
	elif g == 6:  # wings above, gold scrolls below
		rail(f, "halo")
		for flip in (lambda s: s, mx):
			for k in range(4):
				f.part(flip(horn((2, 9 - k * 2.5), (-4, 8 - k * 3), (-7 + k * 0.6, 3 - k * 3.4), 1.7, 0.6)), "white")
			f.part(flip(poly((-1, -2), (9, -2), (6, 1), (2, 2), (1, 10), (-1, 11))), "halo")
			f.part(flip(my(poly((-3, -3), (8, -2), (5, 1), (1, 1), (1, 5), (-2, 8)))), "halo")
			f.part(flip(my(disc(-0.5, -0.5, 1.8))), "white")
			f.part(flip(disc(1.5, 0.5, 1.8)), "white")
	elif g == 7:  # an eclipse on each corner, its rays past the edge
		rail(f, "teal")
		for x, s in ((0, 1), (W - 1, -1)):
			for y, t in ((0, 1), (H - 1, -1)):
				for a, b in ((-7, -7), (-8, 1), (1, -8), (12, -1), (-1, 12)):
					f.part(horn((x, y), (x + s * a / 2, y + t * b / 2), (x + s * a, y + t * b), 1.6), "black")
				f.part(disc(x, y, 4.4), "teal", flat=2)
				f.dots(disc(x, y, 3.4), "black", 0)
				f.dots(disc(x, y, 4.4) - disc(x + 1.2, y + 1.2, 4.6), "teal", 3)
	elif g == 8:  # crystal clusters
		rail(f, "pink")
		shards = [((0, 2), (-3, 13), "shell"), ((2, 0), (14, -3), "shell"), ((1, 1), (-7, 4), "pink"), ((1, 1), (5, -8), "pink"), ((2, 2), (-6, -7), "pink")]
		for flip in (lambda s: s, mx, my, lambda s: mx(my(s))):
			for (x0, y0), (x1, y1), ramp in shards:
				n = math.hypot(x1 - x0, y1 - y0)
				ux, uy = (x1 - x0) / n, (y1 - y0) / n
				wd = 2.1
				kx, ky = x1 - ux * 3, y1 - uy * 3
				f.part(flip(poly((x0 - uy * wd, y0 + ux * wd), (kx - uy * wd, ky + ux * wd), (x1, y1), (kx + uy * wd, ky - ux * wd), (x0 + uy * wd, y0 - ux * wd))), ramp)
				f.dots(flip({(round(x0 + ux * k), round(y0 + uy * k)) for k in range(1, int(n) - 2)}), "pink", 3 if ramp == "pink" else 2)
			f.part(flip(disc(1, 1, 1.8)), "pink", flat=3)
	elif g == 9:  # claws grip the tile from behind
		rail(f, "lime")
		for flip in (lambda s: s, mx, my, lambda s: mx(my(s))):
			f.part(flip(poly((-4, -3), (-1, -5), (10, -3), (9, 1), (2, 2), (1, 9), (-3, 10), (-5, 2))), "scale")
			f.dots(flip({(-2, 6), (-1, 5), (-2, 3), (6, -2), (5, -1), (3, -2)}), "scale", 3)
			for a, b, c in (((8, -1), (10, 2), (7, 6)), ((-1, 8), (2, 10), (6, 8)), ((0, 0), (5, 1), (6, 6))):
				f.part(flip(horn(a, b, c, 1.6)), "bone")
			f.dots(flip({(-1, -1), (0, -1), (-1, 0), (-2, 0)}), "lime", 2)
	return f


# --- Crown: each border a thing of its own, with a crest on top ---

def crown(g):
	f = Frame(g)
	both = lambda s, ramp: (f.part(s, ramp), f.part(mx(s), ramp))
	if g == 0:  # poles lashed together
		f.part(poly((-2, -5), (1, -6), (2, 46), (-1, 45)), "grey_wood")
		f.part(poly((38, -3), (41, -4), (40, 46), (37, 45)), "grey_wood")
		f.part(poly((-6, -1), (45, -3), (46, 0), (-5, 2)), "grey_wood")
		f.part(poly((-5, 40), (45, 41), (44, 44), (-6, 43)), "grey_wood")
		for c in (rect(6, -1, 15, -1), rect(20, 0, 30, 0), rect(8, 42, 20, 42), rect(0, 10, 0, 20), rect(39, 16, 39, 30)):
			f.dots(c, "grey_wood", 0)
		for x, y in ((0, 0), (39, -1), (0, 41), (39, 42)):
			p = rect(x - 2, y - 2, x + 2, y + 2)
			f.part(p, "rope")
			f.dots([c for c in p if (c[0] + c[1]) % 3 == 0], "rope", 0)
		p = poly((13, -5), (25, -4), (26, 1), (14, 2))
		f.part(p, "scrap")
		f.grit(p, "rust", 2, 0.2)
		f.rivet(15, -2, "rust")
		f.rivet(23, -2, "rust")
	elif g == 1:  # a gate: posts with spear points
		f.part(ring(-1, 1), "iron")
		f.dots(ring(0, 0), "green", 2)
		both(rect(-3, 0, 1, 44), "iron")
		both(poly((-1, -9), (2, -3), (0, 0), (-2, 0), (-4, -3)), "iron")
		both(rect(-4, 0, 2, 1), "iron")
		both(rect(-4, 41, 2, 44), "iron")
		both(rect(-1, 5, -1, 37), "green")
		f.part(poly((13, 1), (15, -4), (24, -4), (26, 1)), "iron")
		f.gem(19.5, -1.5, "green", 2.4)
	elif g == 2:  # a shield over steel shoulders
		f.part(ring(-2, 1), "steel")
		f.dots(ring(-1, 0), "blue", 2)
		both(poly((-4, 2), (-4, -3), (1, -5), (9, -3), (6, 1), (2, 2), (1, 9), (-2, 12)), "steel")
		both(poly((-2, 0), (-2, -2), (1, -3), (3, -1), (0, 1), (-1, 5)), "blue")
		both(my(poly((-3, -3), (6, -3), (3, 1), (1, 1), (1, 6), (-3, 7))), "steel")
		f.part(poly((13, -7), (19.5, -9), (26, -7), (26, -1), (19.5, 5), (13, -1)), "steel")
		f.part(poly((15, -5), (19.5, -7), (24, -5), (24, -1), (19.5, 3), (15, -1)), "blue")
		f.dots({(19, y) for y in range(-6, 2)} | {(20, y) for y in range(-6, 2)} | {(x, -3) for x in range(16, 24)}, "steel", 3)
	elif g == 3:  # a moon cradled on top, drops of violet below
		f.part(ring(-1, 1), "moon")
		f.dots(ring(0, 0), "violet", 2)
		both(horn((3, 0), (-6, -1), (-4, -8), 2, 0.5), "moon")
		both(my(horn((8, 0), (-3, 2), (-4, -4), 1.8, 0.5)), "moon")
		f.part(disc(19.5, -3, 6.9) - disc(19.5, -6.4, 5.8), "moon")
		f.gem(19.5, -4.5, "violet", 2.3)
		f.part(poly((16, 41), (23, 41), (19.5, 46)), "violet")
		both(poly((-2, 17), (0, 14), (2, 17), (2, 24), (0, 27), (-2, 24)), "violet")
	elif g == 4:  # a brazier: the whole top alight, a sun in it
		flames = set()
		for x, h, lean in ((0, 6, -1), (5, 8, 1), (10, 6, -1), (15, 9, 0), (24, 9, 1), (29, 6, 1), (34, 8, -1), (39, 6, 1)):
			flames |= horn((x, 0), (x - lean * 2, -h / 2), (x + lean * 2, -h), 3, 0.5)
		f.part(flames, "ember", flat=1)
		f.dots({(x, y) for x, y in flames if (x, y - 2) in flames and (x - 1, y) in flames and (x + 1, y) in flames}, "ember", 2)
		f.dots({(x, y) for x, y in flames if all((x + a, y - b) in flames for a in (-1, 0, 1) for b in (2, 3))}, "ember", 3)
		f.part(ring(-2, 1), "char")
		f.grit(ring(-2, 1), "ember", 1, 0.08)
		f.dots(ring(1, 1), "ember", 1)
		both(my(poly((-5, -3), (6, -3), (5, 0), (1, 1), (0, 6), (-3, 5))), "char")
		both(my(rect(-2, -1, 2, 0)), "gold")
		sun = disc(19.5, -1.5, 4)
		for i in range(8):
			a = i * math.pi / 4
			sun |= horn((19.5, -1.5), (19.5 + 3 * math.cos(a), -1.5 + 3 * math.sin(a)), (19.5 + 7 * math.cos(a), -1.5 + 7 * math.sin(a)), 2.4)
		f.part(sun, "gold")
		f.gem(19.5, -1.5, "ember", 2.4)
	elif g == 5:  # a horned skull over black glass
		f.part(ring(-2, 1), "glass")
		f.dots(ring(1, 1), "blood", 2)
		for y, n in ((8, 5), (17, 6), (26, 5), (35, 4)):
			both(poly((0, y - 3), (-2 - n, y - 3), (0, y + 3)), "glass")
			f.dots({(-1, y), (-2, y - 1), (40, y), (41, y - 1)}, "blood", 2)
		both(poly((2, 41), (10, 41), (4, 46)), "glass")
		both(horn((16, -3), (5, -1), (4, -9), 2.6, 0.5), "glass")
		both(poly((-3, 3), (-5, -6), (3, -2), (6, 1)), "glass")
		f.part(disc(19.5, -3.5, 5) | rect(17, 0, 22, 3), "bone")
		for c in (rect(16, -4, 18, -2), rect(21, -4, 23, -2)):
			f.dots(c, "glass", 0)
		f.dots({(17, -3), (22, -3)}, "blood", 3)
		f.dots({(16, -4), (23, -4), (18, 2), (21, 2), (19, 0), (20, 0), (18, 3), (21, 3)}, "glass", 0)
	elif g == 6:  # wings and a halo
		f.part(ring(-2, 1), "halo")
		f.dots(ring(-1, 0), "white", 2)
		for tip, bend in (((-1, 15), (-4, 9)), ((-5, 10), (-5, 5)), ((-7, 4), (-3, 1)), ((-8, -3), (0, -3)), ((-6, -9), (3, -6))):
			both(horn((9, 1), bend, tip, 2.3, 0.8), "white")
		both(horn((17, 1), (9, -3), (2, 0), 1.7, 0.8), "halo")
		f.part(disc(19.5, -3, 6) - disc(19.5, -3, 3.9), "halo")
		f.part(rect(19, -8, 20, 4) | rect(16, -4, 23, -3), "white")
		both(my(poly((-3, -3), (8, -3), (4, 1), (1, 1), (1, 8), (-3, 8))), "halo")
		f.part(poly((15, 41), (24, 41), (19.5, 46)), "halo")
	elif g == 7:  # the eclipse, and blades down the sides
		for i in range(16):
			a = i * math.pi / 8
			n = 9 if i % 2 == 0 else 7
			f.part(horn((19.5, -1.5), (19.5 + 4 * math.cos(a), -1.5 + 4 * math.sin(a)), (19.5 + n * math.cos(a), -1.5 + n * math.sin(a)), 1.5), "teal", ink=False)
		f.part(ring(-1, 1), "black")
		f.dots(ring(1, 1), "teal", 2)
		both(poly((-1, 3), (-6, -7), (3, -2), (13, 0), (3, 2), (1, 14), (-3, 24)), "black")
		both(my(poly((-1, 3), (-5, -4), (3, -2), (11, 0), (3, 2), (1, 9), (-3, 14))), "black")
		both({(-3, -3), (-2, -2), (-1, -1), (0, 0), (-1, 1), (-1, 2), (-1, 3), (-1, 4), (-2, 5), (-2, 6), (1, 0), (2, 0), (3, 0), (4, 0)}, "teal")
		f.part(disc(19.5, -1.5, 5.6), "teal", flat=3)
		f.dots(disc(19.5, -1.5, 4.7), "black", 0)
	elif g == 8:  # a crown of crystal, grown and not built
		f.part(ring(-2, 1), "shell")
		f.dots(ring(0, 0), "pink", 2)
		def shard(x0, y0, x1, y1, wd, ramp):
			n = math.hypot(x1 - x0, y1 - y0)
			ux, uy = (x1 - x0) / n, (y1 - y0) / n
			kx, ky = x1 - ux * wd * 1.6, y1 - uy * wd * 1.6
			f.part(poly((x0 - uy * wd, y0 + ux * wd), (kx - uy * wd, ky + ux * wd), (x1, y1), (kx + uy * wd, ky - ux * wd), (x0 + uy * wd, y0 - ux * wd)), ramp)
			f.dots({(round(x0 + ux * k), round(y0 + uy * k)) for k in range(2, int(n) - 2)}, "pink", 3 if ramp == "pink" else 2)
		for a in ((3, 2, -6, -7, 2.4, "shell"), (36, 2, 44, -8, 2.6, "shell"), (9, 1, 6, -7, 2.2, "pink"), (31, 1, 34, -6, 2, "pink"), (14, 1, 11, -8, 2.3, "shell"), (26, 1, 28, -8, 2.3, "shell"), (19, 2, 20, -10, 3.2, "pink"),
				(1, 10, -6, 5, 2, "pink"), (39, 14, 46, 8, 2.2, "pink"), (38, 32, 45, 36, 2, "shell"), (1, 30, -7, 33, 2.2, "shell"), (4, 39, -4, 46, 2.4, "pink"), (36, 40, 43, 47, 2.2, "pink")):
			shard(*a)
		both(rect(1, 3, 1, 37), "pink")
	elif g == 9:  # a dragon's brow, horns and teeth
		f.part(ring(-2, 1), "scale")
		run = around(-1)
		for i in range(4, len(run) - 2, 5):
			x, y = run[i]
			if y > 0:
				d = disc(-0.5 if x < 0 else W - 0.5 if x >= W else x, H - 0.5 if y >= H else y, 2.4)
				f.part(d, "scale")
				f.dots([min(d)], "scale", 3)
		both(horn((5, -1), (-7, 2), (-7, -9), 2.9, 0.5), "bone")
		both(my(horn((3, 0), (-5, -1), (-6, -5 + 10), 2, 0.5)), "bone")
		for x, n in ((5, 6), (10, 4), (14, 3)):
			both(poly((x - 1.6, 1), (x + 1.6, 1), (x, 1 + n)), "bone")
		for x, n in ((6, 4), (11, 3)):
			both(my(poly((x - 1.6, 1), (x + 1.6, 1), (x, 1 + n))), "bone")
		both(poly((19, -5), (12, -4), (2, -4), (0, 1), (8, 2), (19, 2)), "scale")
		f.part(poly((19.5, -9), (24, -5), (23, 1), (19.5, 4), (16, 1), (15, -5)), "scale")
		f.dots({(5, -2), (8, -1), (10, -3), (34, -2), (31, -1), (29, -3)}, "scale", 3)
		f.part(disc(19.5, -2.5, 3), "lime")
		f.dots({(19, y) for y in range(-5, 1)} | {(20, y) for y in range(-5, 1)}, "scale", 0)
		f.dots({(18, -4)}, "lime", 3)
	return f


# --- Mix: the band's material, kept calm and neutral, with one small crest from the crown.
# The grade's color is an accent: a thin line, the crest and a point at each corner ---

def mix(g):
	f = Frame(g)
	both = lambda s, ramp: (f.part(s, ramp), f.part(mx(s), ramp))
	caps = lambda ramp, n=3: [f.part(c, ramp) for c in four(rect(-2, -2, n, 1) | rect(-2, -2, 1, n))]
	points = lambda ramp: [f.dots(s, ramp, 2) for s in four({(-1, -1), (0, -1), (-1, 0), (0, 0)})] + [f.dots([(x, y)], ramp, 3) for x in (-1, 39) for y in (-1, 41)]
	if g == 0:  # scrap with two rusted patches; a riveted plate
		b = BAND - {(9, -2), (10, -2), (41, 14), (41, 15), (-2, 27), (-2, 28), (23, 43), (24, 43)}
		f.part(b, "scrap")
		f.grit(b, "rust", 1, 0.04)
		for p in (rect(-2, 32, 1, 43), rect(38, 20, 41, 28)):
			f.part(p, "rust")
		p = poly((14, -4), (25, -3), (25, 2), (13, 2))
		f.part(p, "rust")
		f.rivet(15, -1, "scrap")
		f.rivet(23, -1, "scrap")
	elif g == 1:  # an iron strap with green let in; a green stone
		f.part(BAND, "iron")
		f.dots(ring(0, 0), "green", 1)
		caps("iron")
		points("green")
		f.part(poly((14, 1), (16, -4), (23, -4), (25, 1)), "iron")
		f.gem(19.5, -1.5, "green", 2)
	elif g == 2:  # steel and blue; a small shield
		f.part(BAND, "dull_steel")
		f.dots(ring(0, 0), "blue", 1)
		caps("dull_steel", 3)
		points("blue")
		f.part(poly((15, -5), (24, -5), (24, 0), (19.5, 4), (15, 0)), "dull_steel")
		f.part(poly((17, -3), (22, -3), (22, 0), (19.5, 2), (17, 0)), "blue", ink=False)
	elif g == 3:  # pale metal lined in violet; a crescent round a stone
		f.part(BAND, "dull_moon")
		f.dots(ring(0, 0), "violet", 1)
		for x in (-0.5, 39.5):
			for y in (-0.5, 41.5):
				f.part(disc(x, y, 2.3), "dull_moon")
		points("violet")
		f.part(disc(19.5, -1.5, 5.4) - disc(19.5, -4, 4.4), "moon")
		f.gem(19.5, -2.5, "violet", 1.6)
	elif g == 4:  # charred beams, a few live cracks; a small sun
		f.part(BAND, "char")
		for x, y in ((6, -1), (31, 0), (39, 9), (40, 27), (28, 41), (9, 42), (-1, 31), (0, 13)):
			dx, dy = (1, 0) if y < 2 or y > 39 else (0, 1)
			f.dots([(x, y), (x + dx * 3, y + dy * 3)], "ember", 0)
			f.dots([(x + dx, y + dy), (x + dx * 2, y + dy * 2)], "ember", 2)
		caps("char", 3)
		points("ember")
		sun = disc(19.5, -1.5, 3)
		for i in range(8):
			a = i * math.pi / 4
			sun |= horn((19.5, -1.5), (19.5 + 2 * math.cos(a), -1.5 + 2 * math.sin(a)), (19.5 + 5 * math.cos(a), -1.5 + 5 * math.sin(a)), 1.8)
		f.part(sun, "gold")
		f.gem(19.5, -1.5, "ember", 1.6)
	elif g == 5:  # black glass, one red line; a small horned skull
		f.part(BAND, "glass")
		f.dots(ring(0, 0), "blood", 1)
		for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
			f.part(s, "glass")
		points("blood")
		both(horn((17, -2), (12, -1), (11, -5), 1.6, 0.5), "thorn")
		f.part(rect(16, -5, 23, -1) | rect(17, -6, 22, -6) | rect(17, 0, 22, 0) | rect(18, 1, 21, 2), "bone", flat=2)
		f.dots(rect(17, -6, 20, -6) | {(16, -5)}, "bone", 3)
		f.dots({(23, y) for y in range(-5, 0)} | {(22, 0), (18, 1), (21, 1)}, "bone", 1)
		f.dots(rect(17, -3, 18, -1) | rect(21, -3, 22, -1) | {(19, 0), (20, 0), (19, 2), (20, 2)}, "glass", 0)
		f.dots({(18, -2), (21, -2)}, "blood", 2)
	elif g == 6:  # white and gold; a halo between two short wings
		f.part(BAND, "ivory")
		f.dots(ring(0, 0), "gold", 1)
		caps("ivory", 3)
		points("halo")
		wing = rect(12, -1, 17, 1) | rect(10, -2, 15, -1) | rect(8, -4, 13, -3) | {(7, -5), (8, -5), (9, -5), (10, -5)}
		both(wing, "white")
		f.dots({c for w in (wing, mx(wing)) for c in w if c[1] in (-3, -1)}, "white", 1)
		f.part(disc(19.5, -1.5, 4) - disc(19.5, -1.5, 2), "halo")
		f.dots(rect(19, -2, 20, -1), "white", 3)
	elif g == 7:  # black steel, a thin line of light; the eclipse
		f.part(BAND, "black")
		f.dots(ring(0, 0), "teal", 1)
		for s in four(poly((-5, -5), (3, -2), (1, 1), (-2, 3))):
			f.part(s, "black")
		points("teal")
		for i in range(8):
			a = i * math.pi / 4
			f.part(horn((19.5, -1.5), (19.5 + 3 * math.cos(a), -1.5 + 3 * math.sin(a)), (19.5 + 6 * math.cos(a), -1.5 + 6 * math.sin(a)), 1.2), "teal", ink=False)
		f.part(disc(19.5, -1.5, 4), "teal", flat=2)
		f.dots(disc(19.5, -1.5, 3), "black", 0)
	elif g == 8:  # smooth shell with a bright seam; three crystals
		f.part(BAND, "dusk")
		f.dots(ring(0, 0), "pink", 0)
		for s in four(poly((-5, -5), (0, -3), (2, 1), (1, 2), (-3, 0))):
			f.part(s, "dusk")
		points("pink")
		both(poly((14, 1), (12, -3), (14, -4), (18, 1)), "shell")
		f.part(poly((17, 1), (16, -3), (19.5, -7), (23, -3), (22, 1)), "pink")
		f.dots({(19, y) for y in range(-4, 0)}, "pink", 3)
	elif g == 9:  # scales; a dragon's eye, and short horns at the top
		f.part(BAND, "scale")
		for i, (x, y) in enumerate(around(-1)):
			if i % 4 == 0:
				f.dots([(x, y), (x + 1, y + 1)], "scale", 3)
				f.dots([(x + 1, y)], "scale", 0)
		f.dots(ring(1, 1), "lime", 0)
		both(horn((3, 0), (-4, 1), (-4, -6), 2, 0.5), "bone")
		for s in four(rect(-2, -2, 1, 1))[2:]:
			f.part(s, "bone")
		f.part(poly((12, 1), (15, -4), (24, -4), (27, 1), (19.5, 4)), "scale")
		f.part(rect(16, -2, 23, -1) | rect(17, -3, 22, 0), "lime", flat=2)
		f.dots(rect(17, 0, 22, 0), "lime", 1)
		f.dots({(18, -2)}, "lime", 3)
		f.dots(rect(19, -3, 20, 0), "scale", 0)
	return f


DIRECTIONS = {"band": band, "corners": corners, "crown": crown, "mix": mix}


def main():
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	icons = ROOT / "assets/sprites/icons/gear"
	for name, draw in DIRECTIONS.items():
		board = Image.new("RGBA", (5 * 62, 2 * 64), (22, 24, 30, 255))
		for g in range(10):
			im = draw(g).image(g, 0.09 if name == "mix" else 0.16)
			im.save(out / f"{name}_{g}.png")
			what = f"weapon_{g * 4 + [0, 3, 0, 2, 0, 1, 0, 3, 1, 0][g]}" if g % 2 == 0 or g in (7, 3) else f"armor_{g}"
			icon = Image.open(icons / f"{what}.png").convert("RGBA")
			im.alpha_composite(icon, (PAD + 4, PAD + 4))
			board.alpha_composite(im, (g % 5 * 62 + 1, g // 5 * 64 + 1))
		board.resize((board.width * 4, board.height * 4), 0).save(out / f"board_{name}.png")


if __name__ == "__main__":
	main()
