"""Ideas for the 18 rank crests under their proposed names: 56x56, drawn from beveled plates, with a halo that grows with the rank.

    python3 tools/art/forge_crests.py OUT.png      each beside the game's own crest

Samples only (docs/FORGE.md): the game's crests are still crests.py's. Coordinates are pixels. Everything mirrors across x = 24,
so a shape is given by its left half.
"""

import sys
from types import SimpleNamespace

import numpy as np
from PIL import Image, ImageDraw

from forge import MATERIALS, OUTLINE, ROOT
from forge_draw import Sheet

SIZE = 48
PAD = 4  # Room round it for the halo: a picture is 56x56.
HALO = [150, 105, 66, 36, 16]  # The halo's strength, step by step outward: clean bands, as in the lands' glows.

# Seven tones each, darkest to glint. The black_ ones stay near black until an edge catches the color.
RAMPS = {
	"rust": "#1f0f0b #3c1c12 #5e2f1c #82482a #a5673c #c98f5c #e6bd8a",
	"iron": "#17171d #2c2d35 #474a54 #686d78 #9096a1 #bcc2ca #eef1f4",
	"steel": "#161b28 #2b3546 #4a586e #7486a0 #a3b4c9 #d2dee9 #ffffff",
	"bronze": "#210d08 #48200f #743c1a #a4602a #cd8b42 #ecbd74 #fff0c4",
	"gold": "#2a1206 #5c2e0a #935510 #c98620 #efb83a #fde07c #fffbe0",
	"green": "#07170f #0f2f1c #1b4f2c #2f7a3e #56a955 #96d67c #e4ffc4",
	"blue": "#070d24 #10204a #1b3a7e #2c5fb8 #4f92e4 #94c8ff #e8f6ff",
	"mithril": "#06141c #0e2c3a #1a4c5e #2b7a90 #4cb4c8 #94ecf2 #f0ffff",
	"violet": "#0e0620 #210e42 #3c1a72 #6030a8 #9058dc #c69cff #f6eaff",
	"crimson": "#1a0408 #3a0a12 #64121c #981e28 #d0383a #ff7c66 #ffe0cc",
	"bone": "#241a18 #4a3a32 #796452 #a8917a #d3c0a0 #f1e6c8 #ffffff",
	"white": "#2c2c40 #56587a #8b90b0 #bcc2d8 #e2e6f0 #f8f9fc #ffffff",
	"leaf": "#241806 #4a340a #7c5c12 #b08c22 #dcbc44 #f8e88c #fffde0",
	"black_storm": "#05060d #0a0f20 #111d3c #1b3a7c #2f74e0 #7cc4ff #f0fbff",
	"black_ember": "#090607 #171013 #2a1c1c #54281a #b8481a #ff9a38 #fff0a8",
	"black_grave": "#050a08 #0c1713 #152a22 #1f5540 #2fa870 #86f4b0 #eefff0",
	"black_teal": "#04090b #0a1519 #11282e #165860 #1fa8a8 #74f4e4 #f0fffc",
	"black_void": "#07040c #110a1c #21122f #4a1a70 #9a30d8 #e07cff #fdeaff",
	"black_moon": "#07060f #120f24 #221c42 #40307a #7a58cc #bca4ff #f6f0ff",
}


def tones(name):
	return [tuple(int(t[i:i + 2], 16) for i in (1, 3, 5)) for t in RAMPS[name].split()]


for _name in RAMPS:
	MATERIALS["crest_" + _name] = SimpleNamespace(tones=tones(_name))


def shifted(a, dx, dy):
	"""The mask moved by (dx, dy), empty where it came from."""
	out = np.zeros_like(a)
	h, w = a.shape
	out[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
	return out


def mirrored(points):
	return [(SIZE - x, y) for x, y in points]


class Crest:
	def __init__(self):
		self.color, self.on = np.zeros((SIZE, SIZE, 3), int), np.zeros((SIZE, SIZE), bool)

	def _mask(self, points):
		return Sheet(SIZE, SIZE, "crest_iron", rough=0)._inside(points, False)

	def plate(self, points, ramp, tone=3, bevel=2, ink=True):
		"""One plate: light on its upper and left edges, shade on the others, a dark line round it."""
		at = self._mask(points)
		if ink:
			near = at | shifted(at, 1, 0) | shifted(at, -1, 0) | shifted(at, 0, 1) | shifted(at, 0, -1)
			self.color[near], self.on = OUTLINE, self.on | near
		t = np.full(at.shape, float(tone))
		open_ = lambda dx, dy: at & ~shifted(at, dx, dy)  # Pixels whose neighbor on that side is outside.
		up, left, down, right = open_(0, 1), open_(1, 0), open_(0, -1), open_(-1, 0)
		t += bevel * np.where(up, 1.0, np.where(left, 0.7, 0)) - 1.0 * (down & ~up) - 0.7 * (right & ~up & ~left)
		y, x = np.mgrid[0:SIZE, 0:SIZE]
		t += 0.55 - ((x - 24) * 0.45 + (y - 22)) / 30  # One light over the whole crest.
		ramp = np.array(tones(ramp))
		self.color[at] = ramp[np.clip(np.floor(t[at]), 0, 6).astype(int)]
		self.on |= at

	def pair(self, points, ramp, tone=3, bevel=2, ink=True):
		self.plate(points, ramp, tone, bevel, ink)
		self.plate(mirrored(points), ramp, tone, bevel, ink)

	def mid(self, half, ramp, tone=3, bevel=2, ink=True):
		"""A plate across the middle, from its left half, top to bottom."""
		self.plate(list(half) + mirrored(half)[::-1], ramp, tone, bevel, ink)

	def line(self, points, ramp, tone, both=True):
		"""A line a pixel wide, only on what's drawn. tone "ink" is the outline's."""
		for pts in ([points, [(SIZE - 1 - x, y) for x, y in points]] if both else [points]):
			for (ax, ay), (bx, by) in zip(pts, pts[1:] or pts):
				n = int(max(abs(bx - ax), abs(by - ay))) + 1
				for x, y in zip(np.linspace(ax, bx, n), np.linspace(ay, by, n)):
					x, y = int(round(x)), int(round(y))
					if self.on[y, x]:
						self.color[y, x] = OUTLINE if tone == "ink" else tones(ramp)[tone]

	def gem(self, y, w, h, ramp):
		"""A cut stone on the axis that shines by itself: `w` and `h` are half its size."""
		self.mid([(24, y - h), (24 - w, y), (24, y + h)], ramp, 4, bevel=0)
		self.mid([(24, y - h), (24 - w, y), (24, y)], ramp, 5, bevel=0, ink=False)
		self.plate([(24, y - h + 1), (24 - w + 1, y), (24, y + 1)], ramp, 6, bevel=0, ink=False)

	def eyes(self, x, y, ramp, long=4, rise=2):
		"""Lit slits that slant down to the middle; `x` is the inner end."""
		self.line([(x - long, y - rise - 1), (x + 1, y)], ramp, "ink")
		self.line([(x - long, y - rise), (x, y)], ramp, 5)
		self.line([(x - 1, y), (x, y)], ramp, 6)

	def image(self, halo=None, reach=0):
		on, color, full = np.pad(self.on, PAD), np.pad(self.color, ((PAD, PAD), (PAD, PAD), (0, 0))), SIZE + PAD * 2
		out = np.zeros((full, full, 4), np.uint8)
		y, x = np.nonzero(on)
		if halo and reach:
			yy, xx = np.mgrid[0:full, 0:full]
			far = np.sqrt(((yy[..., None] - y) ** 2 + (xx[..., None] - x) ** 2).min(-1))
			light = [int(halo[i:i + 2], 16) for i in (1, 3, 5)]
			for step in range(reach, 0, -1):
				out[far <= step + 0.3] = (*light, HALO[step - 1 + 5 - reach])
		out[on] = np.concatenate([color[on], np.full((len(y), 1), 255)], 1)
		return Image.fromarray(out)


SHIELD = [(24, 8), (18, 10), (10, 10), (10, 24), (13, 32), (18, 38), (24, 42)]


def inset(points, k, cy=24):
	return [(24 + (x - 24) * k, cy + (y - cy) * k) for x, y in points]


# --- The crests -----------------------------------------------------------------------------------------------------


def nameless():
	"""A blank, rusted shield with a bite out of its rim."""
	c = Crest()
	c.mid(SHIELD, "rust", 2)
	c.mid(inset(SHIELD, 0.78), "rust", 3, 1)
	c.line([(27, 13), (25, 17), (28, 21), (26, 25)], "rust", "ink", False)
	c.line([(28, 14), (26, 18), (29, 22)], "rust", 5, False)
	c.line([(17, 27), (20, 30)], "rust", 1, False)
	c.line([(17, 28), (20, 31)], "rust", 5, False)
	c.line([(30, 30), (31, 32)], "rust", 1, False)
	for x, y in ((12, 13), (35, 13), (14, 31), (33, 31)):
		c.line([(x, y)], "iron", 5, False)
	for y, x in ((10, 32), (10, 33), (9, 32), (9, 33), (11, 33), (9, 31), (8, 32)):
		c.on[y, x] = False
	return c.image()


def squire():
	"""Plain iron, one chevron."""
	c = Crest()
	c.mid(SHIELD, "iron", 3)
	c.mid(inset(SHIELD, 0.78), "steel", 1, 1)
	c.mid([(24, 17), (14, 26), (14, 31), (24, 22)], "steel", 4)
	c.line([(12, 13)], "steel", 6)
	c.line([(14, 31)], "steel", 6)
	return c.image()


def sellsword():
	"""A bronze buckler over two crossed swords."""
	c = Crest()
	c.pair([(6, 6), (10, 7), (36, 36), (33, 38), (7, 11)], "steel", 4)
	c.pair([(29, 38), (38, 29), (40, 31), (31, 40)], "bronze", 4)
	c.pair([(35, 37), (37, 35), (42, 40), (40, 42)], "rust", 3)
	r = lambda k: [(24 - k * np.sin(a), 24 - k * np.cos(a)) for a in np.linspace(0, np.pi, 13)]
	c.mid(r(13), "bronze", 3)
	c.mid(r(9.5), "rust", 2, 1)
	c.mid(r(4.5), "bronze", 4)
	for p in ((24 - 7, 17), (17, 30)):
		c.line([p], "bronze", 5)
	return c.image()


def vanguard():
	"""A green shield that comes to a spear's point, up front."""
	c = Crest()
	c.pair([(15, 14), (6, 10), (8, 20), (15, 26)], "steel", 3)
	c.pair([(15, 24), (8, 22), (11, 32), (17, 34)], "steel", 2)
	c.mid([(24, 9), (13, 15), (13, 28), (17, 36), (24, 42)], "steel", 4)
	c.mid([(24, 13), (16, 17), (16, 28), (19, 34), (24, 38)], "green", 3)
	c.mid([(24, 26), (17, 31), (19, 34), (24, 30)], "green", 5, 1)
	c.mid([(24, 4), (19, 14), (21, 18), (21, 24), (24, 26)], "steel", 4)
	c.line([(24, 7), (24, 23)], "steel", 2, False)
	return c.image()


def knight():
	"""A great helm with small wings and a green plume, over a steel collar."""
	c = Crest()
	c.pair([(17, 19), (9, 17), (5, 7), (10, 11), (17, 13)], "steel", 3)
	c.mid([(24, 0), (20, 3), (20, 14), (24, 15)], "green", 4)
	c.line([(22, 3), (22, 9)], "green", 2)
	c.pair([(18, 36), (10, 34), (8, 39), (16, 43), (21, 43)], "steel", 2)
	c.mid([(24, 10), (17, 12), (13, 18), (13, 33), (18, 40), (24, 43)], "steel", 3)
	c.mid([(24, 12), (18, 14), (15, 19), (24, 21)], "steel", 4, 1, False)
	c.mid([(24, 21), (14, 20), (14, 24), (24, 25)], "iron", 0, 0)
	c.mid([(24, 9), (22, 11), (22, 19), (14, 18), (14, 21), (22, 23), (22, 41), (24, 43)], "gold", 4, 1)
	for y in (28, 31, 34):
		c.line([(16, y), (19, y)], "steel", "ink")
		c.line([(16, y + 1), (19, y + 1)], "steel", 5)
	return c.image()


def griffonheart():
	"""Mithril: a griffon's beaked brow between raised wings, with a lit heart."""
	c = Crest()
	c.pair([(17, 22), (9, 18), (5, 4), (9, 8), (13, 14), (19, 18)], "mithril", 3)
	c.pair([(18, 27), (9, 26), (4, 13), (9, 18), (18, 22)], "mithril", 3)
	c.pair([(19, 32), (11, 33), (6, 23), (11, 26), (19, 27)], "mithril", 2)
	c.pair([(20, 37), (13, 39), (9, 31), (14, 33), (20, 32)], "mithril", 2)
	c.mid([(24, 5), (20, 11), (16, 17), (16, 27), (20, 34), (24, 43)], "steel", 3)
	c.mid([(24, 5), (20, 11), (21, 16), (24, 18)], "mithril", 4)
	c.mid([(24, 28), (20, 29), (21, 36), (24, 43)], "gold", 4)
	c.line([(24, 31), (24, 39)], "gold", 2, False)
	c.eyes(20, 28, "mithril", 3, 2)
	c.gem(20, 4, 5, "mithril")
	return c.image("#38c8e8", 3)


def banneret():
	"""His own banner, hung from a gilded bar."""
	c = Crest()
	c.mid([(24, 9), (11, 9), (11, 42), (18, 36), (24, 40)], "blue", 3)
	c.pair([(12, 11), (14, 11), (14, 38), (12, 40)], "gold", 3, 1, False)
	c.line([(17, 13), (17, 34)], "blue", 2)
	c.line([(19, 13), (18, 35)], "blue", 5)
	c.mid([(24, 7), (7, 7), (7, 10), (24, 10)], "gold", 4)
	c.pair([(8, 5), (4, 8.5), (8, 12)], "gold", 4)
	c.mid([(24, 2), (20, 7), (24, 12)], "steel", 5)
	c.mid([(24, 16), (22, 21), (16, 23), (22, 25), (24, 34)], "white", 4)
	c.gem(23, 2.5, 3, "blue")
	return c.image("#3c78e8", 2)


def oathsworn():
	"""A silver cross for a shield, sealed with a stone."""
	c = Crest()
	c.pair([(19, 13), (9, 9), (11, 18), (18, 20)], "blue", 3)
	c.pair([(19, 28), (10, 29), (15, 37), (20, 38)], "blue", 2)
	c.mid([(24, 16), (12, 17), (5, 14), (5, 32), (12, 29), (24, 30)], "white", 3)
	c.mid([(24, 4), (16, 5), (19, 14), (19, 33), (17, 38), (24, 45)], "white", 4)
	c.mid([(24, 8), (21, 9), (22, 17), (22, 32), (21, 37), (24, 40)], "blue", 3, 1)
	c.mid([(24, 21.5), (9, 21), (9, 25), (24, 24.5)], "blue", 3, 1)
	c.mid([(24, 15), (16, 23), (24, 31)], "gold", 4)
	c.gem(23, 5, 5.5, "blue")
	return c.image("#6cb4ff", 3)


def nightwarden():
	"""A watcher's helm under a crescent moon, both eyes open."""
	c = Crest()
	c.pair([(15, 20), (8, 18), (4, 26), (7, 36), (12, 41), (13, 32)], "black_moon", 2)
	c.mid([(24, 13), (15, 15), (10, 24), (12, 34), (18, 40), (24, 44)], "black_moon", 2)
	c.pair([(22, 27), (13, 21), (12, 28), (16, 34), (22, 31)], "violet", 2)
	c.pair([(21, 33), (15, 36), (19, 40), (22, 42)], "violet", 1)
	c.mid([(24, 24), (21, 28), (22, 38), (24, 43)], "violet", 3)
	c.mid([(24, 18), (17, 16), (13, 10), (13, 3), (8, 9), (9, 17), (15, 23), (24, 25)], "white", 4)
	c.eyes(20, 31, "violet", 5, 3)
	c.gem(16, 3.5, 6, "violet")
	return c.image("#7c3cf0", 4)


def dawnbringer():
	"""The sun coming up behind a golden mask."""
	c = Crest()
	c.pair([(20, 14), (12, 3), (13, 14), (17, 20)], "gold", 3)
	c.pair([(16, 17), (3, 10), (9, 20), (14, 25)], "gold", 3)
	c.pair([(15, 23), (2, 23), (10, 28), (15, 30)], "gold", 2)
	c.pair([(16, 28), (6, 34), (14, 35), (19, 36)], "gold", 2)
	c.mid([(24, 2), (20, 11), (20, 18), (24, 20)], "gold", 4)
	c.mid([(24, 12), (16, 15), (13, 22), (15, 32), (20, 39), (24, 44)], "bronze", 2)
	c.pair([(22, 25), (15, 22), (16, 30), (20, 33)], "gold", 3)
	c.mid([(24, 29), (20, 34), (21, 39), (24, 43)], "gold", 4)
	c.eyes(20, 29, "gold", 4, 2)
	c.gem(20, 5, 6, "gold")
	return c.image("#ffae30", 4)


def champion():
	"""A laurel round a stone cut like a shield."""
	c = Crest()
	c.mid([(24, 42), (15, 38), (14, 40), (24, 45)], "leaf", 3)
	for i, (x, y, dx, dy) in enumerate([(15, 38, -5, -3), (11, 34, -6, -4), (8, 28, -5, -6), (7, 22, -3, -7), (8, 16, -1, -8), (11, 11, 2, -7)]):
		c.pair([(x, y), (x + dx * 0.6 - dy * 0.32, y + dy * 0.6 + dx * 0.32), (x + dx, y + dy), (x + dx * 0.4 + dy * 0.32, y + dy * 0.4 - dx * 0.32)], "leaf", 3)
		c.pair([(x + 1, y), (x + 5, y - 3), (x + 5, y - 7), (x + 1, y - 4)], "leaf", 3)
	c.mid([(24, 9), (16, 13), (16, 26), (24, 38)], "gold", 4)
	c.mid([(24, 12), (18, 15), (18, 25), (24, 34)], "violet", 3)
	c.plate([(24, 12), (18, 15), (21, 19), (24, 18)], "violet", 5, 0, False)
	c.plate([(18, 15), (18, 25), (21, 23), (21, 19)], "violet", 4, 0, False)
	c.plate([(24, 18), (21, 19), (21, 23), (24, 27), (27, 23), (27, 19)], "violet", 5, 1, False)
	c.mid([(24, 3), (22, 7), (18, 7), (21, 10), (24, 11)], "gold", 5)
	return c.image("#c878ff", 3)


def dragonsbane():
	"""A dragon's skull with the sword still in it."""
	c = Crest()
	c.pair([(16, 18), (9, 16), (4, 10), (4, 1), (9, 8), (18, 12)], "crimson", 3)
	c.pair([(14, 24), (6, 25), (2, 17), (8, 19), (14, 19)], "crimson", 2)
	c.pair([(16, 30), (9, 34), (5, 28), (14, 25)], "crimson", 2)
	c.mid([(24, 13), (16, 13), (11, 19), (12, 26), (17, 30), (19, 38), (21, 44), (24, 46)], "bone", 3)
	c.pair([(18, 32), (12, 30), (15, 36), (19, 38)], "bone", 2)
	c.pair([(22, 17), (16, 15), (12, 19), (20, 24)], "bone", 4, 1)
	c.pair([(21, 26), (13, 21), (13, 26), (18, 30)], "crimson", 0, 0)
	c.line([(21, 40), (22, 42)], "bone", "ink")
	c.line([(15, 24), (18, 26)], "crimson", 5)
	c.line([(16, 25), (17, 26)], "crimson", 6)
	c.mid([(24, 13), (22, 13), (22, 31), (24, 36)], "steel", 5, 1)
	c.line([(24, 15), (24, 32)], "steel", 3, False)
	c.mid([(24, 10), (16, 9), (16, 12), (24, 13)], "gold", 4)
	c.mid([(24, 4), (22, 5), (22, 10), (24, 10)], "crimson", 3)
	c.mid([(24, 0.5), (21, 3), (24, 5.5)], "gold", 5)
	return c.image("#e02838", 4)


def stormcrown():
	"""Blue Abyss's cousin: a black helm whose crown is lightning."""
	c = Crest()
	c.pair([(13, 24), (6, 22), (4, 32), (8, 44), (14, 42), (12, 34)], "black_storm", 2)
	c.pair([(14, 21), (6, 19), (7, 11), (4, 3), (11, 9), (12, 14)], "black_storm", 2)
	c.mid([(24, 14), (13, 18), (11, 27), (14, 36), (20, 41), (24, 41)], "black_storm", 1)
	c.pair([(22, 32), (13, 27), (14, 35), (20, 40), (22, 40)], "black_storm", 2)
	c.mid([(24, 24), (11, 20), (12, 25), (24, 31)], "gold", 3)
	c.pair([(17, 21), (12, 19), (14, 12), (12, 4), (18, 12)], "gold", 4)
	c.mid([(24, 2), (20, 10), (18, 21), (24, 24)], "gold", 4)
	c.eyes(20, 33, "black_storm", 6, 3)
	c.line([(8, 24), (6, 29), (9, 31), (7, 37), (10, 39)], "black_storm", 5)
	c.line([(8, 10), (9, 14), (8, 16), (10, 19)], "black_storm", 5)
	c.gem(18, 4, 8, "black_storm")
	return c.image("#2870ff", 5)


def cinderborn():
	"""A horned helm of coal, still burning inside."""
	c = Crest()
	c.pair([(16, 19), (8, 19), (3, 12), (5, 2), (8, 10), (12, 13), (18, 14)], "black_ember", 2)
	c.pair([(14, 24), (6, 23), (5, 30), (10, 38), (15, 34)], "black_ember", 2)
	c.mid([(24, 9), (17, 13), (12, 21), (12, 31), (17, 39), (24, 44)], "black_ember", 1)
	c.pair([(22, 15), (17, 15), (13, 22), (21, 26)], "black_ember", 2)
	c.pair([(21, 32), (13, 28), (14, 33), (18, 39), (22, 41)], "black_ember", 2)
	c.mid([(24, 5), (21, 12), (22, 28), (24, 32)], "black_ember", 3)
	c.eyes(20, 30, "black_ember", 6, 3)
	c.line([(17, 17), (18, 20), (16, 22), (18, 24)], "black_ember", 5)
	c.line([(16, 34), (18, 35), (18, 38)], "black_ember", 5)
	c.line([(8, 26), (10, 28), (9, 32)], "black_ember", 4)
	for y in (34, 37, 40):
		c.line([(21, y), (26, y)], "black_ember", 5 if y < 40 else 4, False)
	c.gem(16, 3, 6, "black_ember")
	return c.image("#ff5a14", 5)


def deathless():
	"""A crowned skull that hasn't stopped looking."""
	c = Crest()
	c.pair([(15, 16), (8, 14), (6, 4), (12, 9), (18, 13)], "black_grave", 2)
	c.pair([(13, 27), (5, 24), (4, 13), (9, 17), (14, 19)], "black_grave", 2)
	c.pair([(16, 36), (8, 37), (6, 28), (13, 30)], "black_grave", 2)
	c.mid([(24, 10), (16, 12), (12, 19), (12, 27), (16, 31), (17, 40), (24, 42)], "bone", 3)
	c.pair([(22, 27), (20, 22), (14, 21), (14, 26), (17, 29)], "black_grave", 0, 0)
	c.mid([(24, 27), (22.4, 31), (24, 32)], "black_grave", 0, 0)
	c.line([(16, 34), (24, 35)], "bone", "ink")
	for x in (18, 20, 22):
		c.line([(x, 33), (x, 38)], "bone", "ink")
	c.mid([(24, 3), (21, 10), (17, 7), (15, 15), (24, 18)], "black_grave", 2)
	c.line([(17, 24), (18, 25)], "black_grave", 5)
	c.line([(17, 25), (18, 24)], "black_grave", 6)
	c.gem(12, 3, 5, "black_grave")
	return c.image("#28d880", 5)


def doomseer():
	"""One great eye in a black diamond, after Ether."""
	c = Crest()
	c.pair([(17, 13), (10, 13), (7, 8), (11, 2), (12, 7), (20, 8)], "black_teal", 2)
	c.pair([(13, 18), (7, 17), (2, 24), (7, 31), (13, 30)], "black_teal", 2)
	c.pair([(18, 35), (11, 33), (12, 40), (17, 44), (17, 40)], "black_teal", 2)
	c.mid([(24, 5), (14, 13), (8, 24), (14, 35), (24, 44)], "black_teal", 1)
	c.mid([(24, 7), (17, 13), (20, 16), (24, 15)], "black_teal", 2)
	c.pair([(19, 16), (15, 15), (10, 23), (13, 23)], "black_teal", 2)
	c.pair([(13, 26), (10, 26), (15, 34), (20, 34)], "black_teal", 2)
	c.mid([(24, 34), (20, 36), (24, 42)], "black_teal", 3)
	c.mid([(24, 16), (17, 19), (12, 24.5), (17, 30), (24, 33)], "bone", 4, 1)
	r = lambda k: [(24 - k * np.sin(a), 24.5 - k * np.cos(a)) for a in np.linspace(0, np.pi, 13)]
	c.mid(r(6.5), "black_teal", 3, 1)
	c.mid(r(4.6), "black_teal", 5, 0, False)
	c.mid([(24, 18.5), (22.5, 24.5), (24, 30.5)], "black_teal", 0, 0, False)
	c.plate([(20, 20), (22, 20), (22, 22), (20, 22)], "white", 6, 0, False)
	return c.image("#18d0c8", 5)


def voidbreaker():
	"""A black mask broken in two, with the void burning between the halves."""
	c = Crest()
	c.mid([(24, 2), (20, 10), (18, 26), (21, 38), (24, 46)], "black_void", 4, 0)
	c.mid([(24, 5), (22, 12), (21, 26), (22.5, 36), (24, 42)], "black_void", 5, 0, False)
	c.mid([(24, 10), (23, 16), (22.5, 26), (24, 36)], "black_void", 6, 0, False)
	c.pair([(18, 15), (10, 14), (4, 7), (7, 0), (10, 8), (19, 8)], "black_void", 2)
	c.pair([(20, 14), (12, 15), (6, 23), (8, 33), (14, 40), (19, 44), (20, 36), (17, 32), (19, 26), (17, 21)], "black_void", 1)
	c.pair([(17, 17), (13, 17), (9, 23), (17, 26), (15, 21)], "black_void", 2)
	c.pair([(15, 32), (9, 29), (10, 33), (17, 40), (18, 36)], "black_void", 2)
	c.pair([(5, 26), (1, 23), (2, 31), (6, 34)], "black_void", 3)
	c.pair([(8, 37), (5, 38), (9, 43), (11, 41)], "black_void", 3)
	c.eyes(16, 29, "black_void", 6, 3)
	return c.image("#b030ff", 5)


def legend():
	"""White wings, a gold crown and the brightest stone of all."""
	c = Crest()
	c.pair([(18, 19), (9, 15), (4, 1), (11, 6), (19, 13)], "white", 4)
	c.pair([(18, 24), (7, 22), (2, 9), (9, 15), (18, 19)], "white", 4)
	c.pair([(18, 29), (8, 29), (2, 18), (8, 22), (18, 24)], "white", 3)
	c.pair([(19, 34), (11, 35), (5, 27), (10, 29), (19, 29)], "white", 3)
	c.pair([(20, 39), (14, 40), (10, 34), (19, 34)], "gold", 3)
	c.mid([(24, 13), (16, 16), (15, 27), (19, 37), (24, 45)], "gold", 4)
	c.mid([(24, 17), (18, 19), (18, 27), (21, 34), (24, 39)], "white", 4)
	c.mid([(24, 2), (21, 9), (16, 4), (17, 15), (24, 17)], "gold", 4)
	c.line([(24, 7), (24, 9)], "crimson", 5, False)
	c.gem(26, 5.5, 8, "mithril")
	return c.image("#ffe48a", 5)


CRESTS = {f.__name__: f for f in (nameless, squire, sellsword, vanguard, knight, griffonheart, banneret, oathsworn, nightwarden, dawnbringer,
	champion, dragonsbane, stormcrown, cinderborn, deathless, doomseer, voidbreaker, legend)}


def board(path):
	"""Each beside the game's crest of today, at one scale, then the row of them at 1x."""
	old = ("recruit squire man_at_arms sergeant knight knight_errant banneret templar warden paladin champion warlord lord_commander "
		"ashen_knight grave_knight abyssal_knight voidbound legend").split()
	w, h, across = 340, 214, 3
	out = Image.new("RGBA", (w * across, h * 6 + 70), (30, 27, 36, 255))
	pen = ImageDraw.Draw(out)
	for i, (draw, was) in enumerate(zip(CRESTS.values(), old)):
		im, x, y = draw(), i % across * w, i // across * h
		before = Image.open(ROOT / f"assets/sprites/icons/crests/{was}.png").convert("RGBA")
		out.alpha_composite(before.resize((96, 96), 0), (x + 22, y + 40))
		out.alpha_composite(im.resize((168, 168), 0), (x + 146, y + 6))
		pen.text((x + 70, y + 190), was.replace("_", " ").title(), "#8c8494", anchor="mm", font_size=15)
		pen.text((x + 230, y + 190), f"{i + 1}  {draw.__name__.capitalize()}", "#f0dca0", anchor="mm", font_size=19)
		out.alpha_composite(im, (i * 56 + 6, h * 6 + 6))
	out.save(path)


if __name__ == "__main__":
	board(sys.argv[1])
