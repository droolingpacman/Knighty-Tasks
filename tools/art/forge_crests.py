"""Ideas for the 18 rank crests under their proposed names: 56x56, drawn from beveled plates, with a halo that grows with the rank.

    python3 tools/art/forge_crests.py OUT.png      each beside the game's own crest

Samples only (docs/FORGE.md): the game's crests are still crests.py's. In forge.py each is a piece called crest_NAME. Coordinates are pixels. Everything mirrors across x = 24,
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
	"cold_bone": "#0e1c19 #2c443a #5a7866 #8fac90 #c3d8b4 #eaf6d8 #ffffff",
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

	def pair(self, points, *how, **more):
		self.plate(points, *how, **more)
		self.plate(mirrored(points), *how, **more)

	def mid(self, half, *how, **more):
		"""A plate across the middle, from its left half, top to bottom."""
		self.plate(list(half) + mirrored(half)[::-1], *how, **more)

	def shade(self, points, by, both=True):
		"""Moves what's drawn there `by` tones along its own colors: the planes inside a plate (a brow, a cheek, a fold)."""
		at = np.zeros((SIZE, SIZE), bool)
		for pts in ([points, mirrored(points)] if both else [points]):
			at |= self._mask(pts)
		self._move(at, by)

	def _move(self, at, by):
		done = np.zeros_like(at)
		for name in RAMPS:
			ramp = np.array(tones(name))
			same = (self.color[..., None, :] == ramp).all(-1)
			hit = at & ~done & same.any(-1)
			self.color[hit] = ramp[np.clip(same.argmax(-1)[hit] + by, 0, 6)]
			done |= hit

	def wing(self, root, tips, ramp, tone=3, wide=5.0):
		"""Feathers from `root` out to each of `tips`, laid from the last to the first, on both sides. Each is a curved blade with a lit
		upper half; `root` may be a list, one for each feather."""
		roots = root if isinstance(root, list) else [root] * len(tips)
		for (ax, ay), (bx, by) in list(zip(roots, tips))[::-1]:
			dx, dy = bx - ax, by - ay
			n = np.hypot(dx, dy)
			ux, uy = dy / n * wide / 2, -dx / n * wide / 2  # Across it.
			at = lambda k, side: (ax + dx * k + ux * side, ay + dy * k + uy * side)
			self.pair([at(0, 0.6), at(0.35, 1.1), at(0.72, 1.0), (bx, by), at(0.8, -0.35), at(0.4, -1.0), at(0, -0.8)], ramp, tone, 1)

	def rays(self, y, near, tips, ramp, tone=3, wide=3.4):
		"""Blades round (24, y): `tips` are (degrees from straight up, how far out) for the left side; 0 stands on the axis."""
		for deg, far in tips:
			a = np.radians(deg)
			out, across = np.array([-np.sin(a), -np.cos(a)]), np.array([-np.cos(a), np.sin(a)]) * wide
			c = np.array([24, y])
			blade = [tuple(c + out * near + across), tuple(c + out * far), tuple(c + out * near - across)]
			self.plate(blade, ramp, tone)
			if deg:
				self.plate(mirrored(blade), ramp, tone)

	def disc(self, y, radius, ramp, *how, **more):
		self.mid([(24 - radius * np.sin(a), y - radius * np.cos(a)) for a in np.linspace(0, np.pi, 13)], ramp, *how, **more)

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

	def socket(self, x, y, ramp, long=6, rise=3, deep=3.5):
		"""An eye that glares: a near-black hollow under the brow with a slanted slit of light in it. `x`, `y` is its inner end."""
		self.pair([(x + 1, y + 1), (x - long, y - rise - 1.5), (x - long - 0.5, y - rise + 1.5), (x - long * 0.55, y + deep - 1), (x, y + deep)], ramp, 0, 0, ink=False)
		self.line([(x - long + 2, y - rise + 1), (x - 1, y + 1)], ramp, 5)
		self.line([(x - long + 3, y - rise + 2), (x - 2, y + 1)], ramp, 6)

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
	"""A sword on a winged shield, its guard set with a green stone."""
	c = Crest()
	c.wing([(14, 22), (14, 30)], [(2, 8), (4, 22)], "steel", 4, 7)
	c.mid([(24, 8), (17, 10.5), (10, 11), (10, 26), (13, 34), (18, 40), (24, 45)], "steel", 4)
	c.mid([(24, 12), (18, 14.5), (13.5, 15), (13.5, 26), (16, 32), (20, 37), (24, 40.5)], "green", 3, 1)
	c.shade([(24, 12), (18, 14.5), (13.5, 15), (13.5, 26), (24, 26)], 1, False)
	c.shade([(24, 28), (34, 26), (32, 32), (28, 37), (24, 40.5)], -1, False)
	c.mid([(24, -1), (21, 4), (21, 21), (24, 21)], "steel", 5, 1)
	c.shade([(24, 0), (24, 21), (28, 21), (28, 4)], -2, False)
	c.mid([(24, 24), (22.5, 24), (22.5, 32), (24, 32)], "bronze", 2, 1)
	c.line([(22, 27), (25, 27)], "bronze", 0, False)
	c.line([(22, 30), (25, 30)], "bronze", 0, False)
	c.mid([(24, 31), (21, 34), (24, 37)], "gold", 4)
	c.mid([(24, 19.5), (17, 19), (13.5, 17), (14, 22), (18, 24), (24, 25)], "gold", 4)
	c.gem(22, 2.5, 3, "green")
	return c.image()


def griffonheart():
	"""Mithril: a griffon that glares over its beak, a stone on its brow, wings raised behind it."""
	c = Crest()
	c.wing([(17, 22), (16, 27), (16, 31), (17, 35)], [(3, 0), (1, 12), (3, 23), (8, 33)], "mithril", 3, 7)
	c.pair([(20, 13), (15, 10), (8, 3), (9, 10), (13, 17), (16, 19)], "white", 3)
	c.line([(11, 8), (14, 13)], "white", 1)
	c.mid([(24, 7), (18, 10), (13, 17), (12, 25), (15, 32), (19, 39), (24, 44)], "white", 2)
	c.pair([(18, 31), (12, 26), (12, 31), (16, 34), (16, 38), (21, 42), (22, 36)], "white", 3)
	c.mid([(24, 7), (19, 10), (16, 16), (20, 20), (24, 22)], "white", 3)
	c.pair([(22.5, 24), (19, 20), (12, 16), (11, 20), (14, 23), (21, 27)], "mithril", 4, 2)
	c.socket(20, 27, "black_storm", 6, 3, 3)
	c.line([(16, 26), (19, 28)], "gold", 5)
	c.line([(17, 27), (18, 28)], "gold", 6)
	c.mid([(24, 23), (21, 26), (19.5, 31), (21, 35), (22.5, 40), (24, 42)], "gold", 3)
	c.shade([(24, 23), (21.5, 26), (20.5, 30), (24, 34)], 1, False)
	c.shade([(24, 24), (24, 42), (29, 36), (29, 29)], -1, False)
	c.gem(15, 3.5, 6, "mithril")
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
	"""A silver helm with the sun coming up behind it."""
	c = Crest()
	c.rays(24, 10, [(80, 22), (54, 26), (27, 23.5), (0, 26)], "gold", 4, 4.6)
	c.disc(24, 14.5, "gold", 3)
	c.disc(24, 12.5, "bronze", 0, 0)
	c.mid([(24, 9), (17, 13), (13, 20), (13, 31), (17, 39), (24, 47)], "white", 3)
	c.shade([(24, 9), (17, 13), (14, 20), (24, 19)], 1, False)
	c.shade([(24, 10), (24, 19), (35, 20), (31, 13)], -1, False)
	c.pair([(22.5, 26), (14.5, 20), (15, 31), (19, 38), (22.5, 41)], "white", 2, 1)
	c.shade([(16, 33), (22, 31), (22, 41), (19, 38)], -1)
	c.pair([(22.5, 27), (14.5, 22), (14.5, 26), (18, 30.5), (22.5, 31)], "black_ember", 0, 0, False)
	c.line([(16, 25), (20, 28)], "gold", 5)
	c.line([(16, 26), (20, 29)], "gold", 6)
	c.line([(20, 28), (21, 29)], "gold", 6)
	c.mid([(24, 23), (22, 25), (22.6, 31), (24, 37)], "gold", 4, 1)
	c.gem(16, 4, 7, "gold")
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
	"""A crowned skull that hasn't stopped looking, its bone green from its own light."""
	c = Crest()
	c.pair([(16, 20), (8, 18), (3, 2), (9, 9), (16, 14)], "black_grave", 3)
	c.pair([(15, 28), (6, 27), (1, 14), (8, 20), (15, 21)], "black_grave", 2)
	c.pair([(17, 37), (9, 38), (3, 27), (9, 30), (15, 30)], "black_grave", 2)
	c.shade([(4, 4), (9, 18), (12, 18), (9, 10)], -1)
	c.shade([(3, 17), (7, 27), (11, 26), (8, 21)], -1)
	c.mid([(24, 10), (15, 12), (11, 17), (10.5, 23), (13, 28), (12, 32), (16.5, 35), (18.5, 41), (21, 45), (24, 45.5)], "cold_bone", 3, 1)
	c.shade([(18, 36), (18.5, 41), (21, 45), (24, 46), (24, 38)], -1)
	c.shade([(23, 18), (13, 17), (14, 22), (22, 25)], 1)
	c.pair([(22.5, 28), (21, 25), (13, 21.5), (12.5, 25), (15, 30), (20, 31)], "black_grave", 0, 0)
	c.pair([(20, 31), (13, 29), (13, 32), (17.5, 35), (21.5, 35)], "cold_bone", 4, 1, ink=False)
	c.mid([(24, 29), (22.2, 32.5), (22.2, 35), (24, 34)], "black_grave", 0, 0, False)
	c.mid([(24, 37), (18.5, 36), (20, 42), (24, 43)], "black_grave", 0, 0, False)
	for x in (20, 22):
		c.line([(x, 37), (x, 39)], "cold_bone", 5)
		c.line([(x, 40)], "cold_bone", 3)
	c.line([(23, 37), (23, 38)], "cold_bone", 4)
	c.line([(15, 24), (20, 27)], "black_grave", 5)
	c.line([(16, 25), (19, 27)], "black_grave", 6)
	c.mid([(24, -1), (21, 8), (18.5, 3), (16, 10), (10.5, 5), (11, 18), (18, 18), (24, 22)], "black_grave", 2)
	c.shade([(24, 0), (21.5, 8), (21, 18), (24, 21)], 1, False)
	c.gem(13, 3.5, 6.5, "black_grave")
	return c.image("#28d880", 5)


def deathless_hood():
	"""The same skull under a hood instead of a crown: the reviewers split between the two."""
	c = Crest()
	c.mid([(24, -2), (17, 4), (8, 13), (3, 28), (2, 39), (8, 46), (15, 42), (14, 30), (24, 24)], "black_grave", 2)
	c.shade([(17, 5), (8, 14), (4, 28), (4, 38), (9, 28), (13, 16), (22, 4)], 1)
	c.mid([(24, 8), (17, 10), (12, 17), (11, 28), (15, 38), (24, 46)], "black_grave", 0, 0)
	c.mid([(24, 11), (17, 12), (12.5, 17), (12, 23), (14, 28), (13, 32), (17, 35), (19, 41), (21, 44), (24, 44.5)], "cold_bone", 3, 1)
	c.shade([(18, 36), (19, 41), (21, 45), (24, 45), (24, 37)], -1)
	c.shade([(24, 12), (17, 13), (14, 18), (15, 22), (24, 25)], 1, False)
	c.pair([(22.5, 28), (21, 25), (14, 21.5), (13.5, 25), (16, 30), (20, 31)], "black_grave", 0, 0)
	c.pair([(20, 31), (14, 29), (14, 32), (18, 35), (21.5, 35)], "cold_bone", 4, 1, ink=False)
	c.mid([(24, 29), (22.2, 32.5), (22.2, 35), (24, 34)], "black_grave", 0, 0, False)
	c.mid([(24, 37), (19, 36), (20.5, 42), (24, 43)], "black_grave", 0, 0, False)
	for x in (20, 22):
		c.line([(x, 37), (x, 39)], "cold_bone", 4)
	c.line([(23, 37), (23, 38)], "cold_bone", 4)
	c.line([(16, 24), (20, 27)], "black_grave", 5)
	c.line([(17, 25), (19, 27)], "black_grave", 6)
	c.pair([(12, 13), (9, 24), (10, 35), (14, 46), (6, 44), (3, 35), (5, 24)], "black_grave", 2)
	c.mid([(24, 2), (18, 8), (13, 15), (18, 14), (24, 18)], "black_grave", 3)
	c.gem(12, 3.5, 6.5, "black_grave")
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
VERSIONS = {f.__name__: f for f in (deathless_hood,)}  # Second ideas, until the user picks.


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
