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
	"wood": "#1f0e0a #44251a #6b3f26 #96602f #c78d45 #e8bf74 #fbe6b0",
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
	"""A rusted shield with a bite out of its rim, its emblem scraped off."""
	c = Crest()
	c.mid(SHIELD, "iron", 1)
	c.mid(inset(SHIELD, 0.82), "rust", 3, 1)
	c.shade([(24, 8), (8, 8), (8, 30), (24, 24)], 1, False)
	c.shade([(24, 26), (40, 20), (40, 34), (24, 44)], -1, False)
	c.shade([(24, 15), (18, 20), (19, 29), (24, 35), (29, 29), (30, 20)], 1, False)
	for a, b in (((17, 19), (27, 31)), ((25, 18), (30, 24))):
		c.line([a, b], "rust", 0, False)
		c.line([(a[0], a[1] + 1), (b[0], b[1] + 1)], "rust", 5, False)
	c.line([(33, 9), (31, 14), (33, 18), (30, 23)], "rust", "ink", False)
	c.line([(34, 12), (32, 16), (34, 19)], "rust", 5, False)
	for y, x in ((9, 32), (9, 33), (10, 32), (10, 33), (10, 34), (11, 33), (11, 34), (12, 33), (9, 34), (8, 33), (8, 32), (8, 34), (8, 31), (9, 31), (10, 31), (11, 32), (12, 34), (13, 33), (13, 34), (10, 35), (9, 35), (11, 35)):
		c.on[y, x] = False
	for x, y in ((12, 13), (14, 32), (34, 31)):
		c.line([(x, y)], "iron", 5, False)
	return c.image()


def squire():
	"""A wooden practice sword, point down, on a plain shield: Knight's is steel and points up."""
	c = Crest()
	c.mid([(24, 9), (17, 11), (10, 11), (10, 26), (13, 34), (18, 40), (24, 45)], "iron", 3)
	c.mid([(24, 13), (18, 15), (13.5, 15), (13.5, 26), (16, 32), (20, 37), (24, 40.5)], "blue", 1, 1)
	c.shade([(24, 12), (12, 12), (12, 26), (24, 26)], 1, False)
	c.mid([(24, 16), (21, 16), (21, 35), (22, 37.5), (24, 37.5)], "wood", 4, 1)
	c.shade([(24, 16), (24, 39), (28, 39), (28, 16)], -1, False)
	c.line([(25, 22), (25, 26)], "wood", 1, False)
	c.line([(22, 28), (22, 31)], "wood", 2, False)
	c.mid([(24, 6), (22, 6), (22, 15), (24, 15)], "rust", 3, 1)
	c.line([(22, 9), (25, 9)], "rust", 1, False)
	c.line([(22, 12), (25, 12)], "rust", 1, False)
	c.mid([(24, 14.5), (15.5, 14.5), (15.5, 18.5), (24, 18.5)], "wood", 4, 1)
	c.mid([(24, 2), (21, 4.5), (24, 7)], "wood", 4, 1)
	return c.image()


def sellsword():
	"""Two plain blades crossed before a buckler."""
	c = Crest()
	c.disc(23, 17, "bronze", 3)
	c.disc(23, 13.5, "rust", 2, 1)
	c.shade([(24, 23), (8, 30), (6, 10), (24, 6), (32, 8)], 1, False)
	for a in range(0, 360, 45):
		x, y = (24 + 15.2 * np.sin(np.radians(a + 22)), 23 - 15.2 * np.cos(np.radians(a + 22)))
		c.line([(int(x), int(y))], "bronze", 6, False)
	for f in (mirrored, list):
		c.plate(f([(5, 3), (10, 5), (33, 29), (30, 32), (7, 8)]), "steel", 5, 1)
		c.plate(f([(5, 3), (7, 8), (30, 32), (31.5, 30.5)]), "steel", 3, 0, False)
		c.plate(f([(33, 32), (36, 30), (42, 37), (39, 40)]), "wood", 2, 1)
		c.plate(f([(27, 35), (36, 26), (39, 28), (29, 38)]), "iron", 4, 1)
		c.plate(f([(40, 38), (43, 38), (44, 41), (41, 43), (38, 41)]), "iron", 5, 1)
	return c.image()


def vanguard():
	"""A spear before a red shield and two behind it, with chevrons that point forward."""
	c = Crest()
	for f in (list, mirrored):
		c.plate(f([(9, 11), (11.5, 9.5), (40, 43), (38, 45)]), "wood", 3, 1)
		c.plate(f([(3, 1), (11, 5), (14, 12), (10, 14), (4, 9)]), "steel", 4, 1)
		c.plate(f([(3, 1), (4, 9), (10, 14), (12, 13)]), "steel", 2, 0, False)
	c.mid([(24, 14), (17, 15), (10, 18), (10, 31), (14, 39), (24, 46)], "steel", 4)
	c.mid([(24, 18), (18, 18.5), (13.5, 20.5), (13.5, 31), (17, 37), (24, 42)], "crimson", 3, 1)
	c.shade([(24, 16), (12, 18), (12, 31), (24, 30)], 1, False)
	c.mid([(24, 22), (15.5, 30), (15.5, 35), (24, 27.5)], "gold", 4, 1)
	c.mid([(24, 30), (17, 36), (18.5, 39), (24, 35)], "gold", 3, 1)
	c.mid([(24, -0.5), (18.5, 9), (21.5, 16), (24, 17)], "steel", 5)
	c.shade([(24, 0), (24, 17), (27, 16), (30, 9)], -2, False)
	c.mid([(24, 15), (20.5, 15), (21.5, 19.5), (24, 19.5)], "gold", 4, 1)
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
	"""His own banner, hung from a gilded bar and hemmed in gold."""
	c = Crest()
	c.mid([(24, 8), (10, 8), (10, 45), (17, 38), (24, 43)], "blue", 3)
	c.shade([(13, 8), (17, 8), (16, 40), (13, 43)], 1)
	c.shade([(18, 8), (20, 8), (19, 40), (17, 40)], -1)
	c.shade([(24, 8), (38, 8), (38, 45), (24, 43)], -1, False)
	c.pair([(10.5, 10), (12.5, 10), (12.5, 41), (10.5, 43)], "gold", 3, 1, False)
	c.pair([(10, 41), (17, 34.5), (24, 39.5), (24, 43), (17, 38), (10, 45)], "gold", 4, 1)
	c.mid([(24, 5), (5, 5), (5, 9), (24, 9)], "gold", 4)
	c.pair([(6, 2), (1, 7), (6, 12)], "gold", 4)
	c.mid([(24, -0.5), (19.5, 6), (24, 12)], "steel", 5, 0)
	c.shade([(24, 0), (29, 6), (24, 12)], -2, False)
	c.shade([(24, 6), (19, 6), (24, 12)], -1, False)
	c.mid([(24, 12), (21.5, 20), (15, 24), (21.5, 28), (24, 36)], "white", 5, 1)
	c.shade([(24, 12), (24, 36), (27, 28), (34, 24), (27, 20)], -1, False)
	c.gem(24, 3, 4, "blue")
	return c.image("#3c78e8", 3)


def oathsworn():
	"""A silver cross over a rimmed shield, sealed with a stone."""
	c = Crest()
	c.mid([(24, 6), (16, 9), (8, 8), (7, 26), (13, 38), (24, 46)], "steel", 3)
	c.mid([(24, 9), (17, 12), (11, 11.5), (10.5, 26), (15, 35), (24, 42)], "blue", 1, 1)
	c.mid([(24, 17.5), (13, 18.5), (3, 15), (3, 31), (13, 27.5), (24, 28.5)], "white", 4)
	c.shade([(24, 24), (3, 24), (3, 32), (13, 28), (24, 29)], -1)
	c.mid([(24, -0.5), (15, 3), (18.5, 13), (18.5, 33), (16, 39), (24, 47)], "white", 4)
	c.shade([(24, 0), (24, 47), (33, 40), (30, 33), (30, 13), (33, 3)], -1, False)
	c.mid([(24, 4), (21.5, 6), (22.5, 14), (22.5, 33), (21, 39), (24, 43)], "blue", 3, 1)
	c.pair([(18, 21.5), (6, 20), (6, 26), (18, 24.5)], "blue", 3, 1)
	c.mid([(24, 12), (14, 23), (24, 34)], "gold", 4)
	c.shade([(24, 23), (34, 23), (24, 34), (14, 23)], -1, False)
	c.gem(23, 6, 7.5, "blue")
	return c.image("#6cb4ff", 3)


def nightwarden():
	"""A watcher's hooded helm under a crescent moon, both eyes open."""
	c = Crest()
	c.pair([(15, 18), (8, 16), (2, 25), (4, 37), (10, 46), (14, 40)], "black_moon", 2)
	c.line([(11, 22), (9, 40)], "black_moon", "ink")
	c.line([(7, 24), (6, 37)], "black_moon", "ink")
	c.shade([(8, 17), (3, 25), (5, 36), (8, 30)], 1)
	c.mid([(24, 13), (15, 15), (10, 23), (12, 34), (18, 42), (24, 47)], "black_moon", 2)
	c.pair([(22.5, 27), (12, 21), (12, 29), (17, 35), (22.5, 32)], "violet", 3)
	c.socket(21, 31, "violet", 7, 4, 3)
	c.pair([(22, 36), (14, 34), (16, 40), (22, 44)], "violet", 2, 1)
	c.mid([(24, 23), (21.5, 27), (22, 38), (24, 44)], "violet", 4, 1)
	c.mid([(24, 19), (17, 17), (11.5, 11), (15, 1), (6, 7), (7.5, 18), (15, 24), (24, 26)], "white", 4)
	c.shade([(24, 22.5), (15, 20), (9, 13), (6, 8), (7, 18), (15, 24), (24, 27)], -1)
	c.gem(16, 4.2, 8, "violet")
	return c.image("#5c48f8", 4)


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
	"""A laurel and a star round a stone cut like a shield."""
	c = Crest()
	c.mid([(24, 41), (17, 38), (15, 42), (24, 47)], "leaf", 3)
	leaf = lambda x, y, dx, dy, w: [(x, y), (x + dx * 0.35 - dy * w, y + dy * 0.35 + dx * w), (x + dx, y + dy), (x + dx * 0.35 + dy * w, y + dy * 0.35 - dx * w)]
	for x, y, dx, dy in ((17, 41, -11, -2), (12, 35, -10, -6), (9, 28, -7, -9), (8, 20, -3, -11), (10, 12, 2, -11)):
		c.pair(leaf(x, y, dx, dy, 0.28), "leaf", 4, 1)
	for x, y, dx, dy in ((16, 37, 2, -8), (12, 30, 4, -8), (10, 22, 5, -7)):
		c.pair(leaf(x, y, dx, dy, 0.28), "leaf", 3, 1)
	c.mid([(24, 10), (15, 13), (15, 26), (24, 39)], "gold", 4)
	c.mid([(24, 13), (17.5, 15.5), (17.5, 25), (24, 35)], "violet", 3, 0)
	c.plate([(24, 13), (17.5, 15.5), (21, 19), (24, 18)], "violet", 6, 0, False)
	c.plate([(24, 13), (30.5, 15.5), (27, 19), (24, 18)], "violet", 4, 0, False)
	c.plate([(17.5, 15.5), (17.5, 25), (21, 24), (21, 19)], "violet", 4, 0, False)
	c.plate([(30.5, 15.5), (30.5, 25), (27, 24), (27, 19)], "violet", 2, 0, False)
	c.mid([(24, 18), (21, 19), (21, 24), (24, 28)], "violet", 5, 0, False)
	c.plate([(24, 28), (27, 24), (30.5, 25), (24, 35)], "violet", 1, 0, False)
	c.mid([(24, -0.5), (22, 4), (17, 4.5), (21, 8), (19.5, 13), (24, 10.5)], "gold", 5, 1)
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
	"""Blue Abyss's cousin: a black helm in a gold crown, with lightning at its sides."""
	c = Crest()
	c.pair([(15, 30), (8, 30), (9, 25), (1, 29), (5, 20), (1, 18), (9, 11), (8, 18), (14, 19)], "black_storm", 4, 1)
	c.pair([(15, 40), (9, 45), (10, 39), (3, 41), (8, 33), (15, 31)], "black_storm", 4, 1)
	c.line([(13, 21), (8, 21), (5, 24)], "black_storm", 6)
	c.line([(13, 34), (9, 37), (7, 39)], "black_storm", 6)
	c.mid([(24, 14), (14, 18), (11, 26), (14, 37), (19, 43), (24, 46)], "black_storm", 2)
	c.pair([(22.5, 32), (13, 26), (13, 33), (18, 39), (22.5, 38)], "black_storm", 2, 1)
	c.socket(21, 33, "black_storm", 7, 4, 3)
	c.mid([(24, 28), (22, 31), (22.5, 40), (24, 45)], "black_storm", 3, 1)
	c.pair([(16, 22), (10, 20), (7, 3), (14, 11), (18, 17)], "gold", 4)
	c.mid([(24, -0.5), (18, 9), (17, 20), (24, 24)], "gold", 4)
	c.shade([(24, 0), (24, 24), (31, 20), (30, 9)], -1, False)
	c.mid([(24, 22), (10, 18.5), (11.5, 24), (24, 29)], "gold", 3)
	c.gem(16, 4.5, 9, "black_storm")
	return c.image("#2870ff", 5)


def cinderborn():
	"""A horned helm of coal, still burning inside."""
	c = Crest()
	c.pair([(17, 20), (8, 21), (1, 13), (3, -0.5), (8, 9), (13, 12), (19, 12)], "black_ember", 2)
	c.shade([(3, 1), (3, 12), (8, 18), (12, 17), (7, 11)], 1)
	c.pair([(14, 26), (5, 25), (5, 33), (11, 41), (16, 36)], "black_ember", 2)
	c.mid([(24, 8), (16, 12), (11, 21), (12, 32), (17, 41), (24, 47)], "black_ember", 2)
	c.pair([(22, 13), (17, 14), (13, 21), (21, 26)], "black_ember", 2)
	c.socket(21, 30, "black_ember", 8, 4, 3)
	c.pair([(22, 34), (13, 31), (15, 37), (19, 42), (22, 44)], "black_ember", 2, 1)
	c.mid([(24, 24), (22, 27), (22, 35), (24, 37)], "black_ember", 3, 1)
	c.line([(23, 37), (21, 39), (25, 41), (23, 44)], "black_ember", 5, False)
	c.line([(24, 38), (22, 39)], "black_ember", 6, False)
	c.line([(16, 17), (17, 20), (15, 22)], "black_ember", 5)
	c.line([(8, 28), (10, 31), (9, 35)], "black_ember", 5)
	c.gem(15, 4, 9, "black_ember")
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


def doomseer():
	"""One great eye under angry lids, in a horned helm."""
	c = Crest()
	c.pair([(18, 14), (10, 15), (4, 9), (6, -0.5), (9, 7), (20, 7)], "black_teal", 2)
	c.shade([(6, 2), (5, 9), (10, 14), (9, 9)], 1)
	c.pair([(12, 22), (5, 20), (1, 27), (5, 36), (14, 34)], "black_teal", 2)
	c.mid([(24, 4), (15, 10), (9, 21), (10, 31), (16, 40), (24, 47)], "black_teal", 2)
	c.mid([(24, 17), (12, 17), (9, 24), (14, 32), (24, 35)], "black_teal", 0, 0)
	c.mid([(24, 17.5), (16.8, 19.5), (12, 26.5), (17.4, 31.9), (24, 33.5)], "black_teal", 3, 0)
	c.disc(25.5, 7.36, "black_teal", 4, 1)
	c.disc(25.5, 4.8, "black_teal", 5, 0, ink=False)
	c.mid([(24, 18.3), (21.76, 25.5), (24, 32.7)], "black_teal", 0, 0, False)
	c.plate([(20, 21.5), (22, 21.5), (22, 23.5), (20, 23.5)], "white", 6, 0, False)
	c.pair([(24, 20), (18, 18.5), (8, 15), (9, 21), (13, 23), (19, 21.5), (24, 24)], "black_teal", 3)
	c.pair([(24, 35), (17, 33), (10, 27), (12, 34), (18, 41), (24, 43)], "black_teal", 2)
	c.mid([(24, 4), (20, 10), (20, 18), (24, 22)], "black_teal", 3)
	c.mid([(24, 34), (21, 37), (24, 46)], "black_teal", 4, 1)
	c.gem(11, 2.5, 4.5, "black_teal")
	c.shade([(20, 5), (28, 5), (28, 16), (20, 16)], -1, False)
	c.line([(13, 35), (18, 41)], "black_teal", 4)
	c.line([(14, 35), (18, 40)], "black_teal", 5)
	return c.image("#10b8e0", 5)


def voidbreaker():
	"""A black mask broken in two, with the void burning between the halves."""
	c = Crest()
	c.mid([(24, -0.5), (19, 9), (17, 26), (20, 39), (24, 47)], "black_void", 4, 0)
	c.mid([(24, 3), (21.5, 12), (20.5, 26), (22, 37), (24, 43)], "black_void", 5, 0, False)
	c.mid([(24, 8), (23, 16), (22.2, 26), (24, 37)], "black_void", 6, 0, False)
	c.pair([(18, 14), (9, 15), (2, 8), (5, -0.5), (9, 7), (19, 6)], "black_void", 2)
	c.shade([(5, 1), (3, 8), (9, 14), (9, 9)], 1)
	c.pair([(19, 13), (12, 15), (6, 24), (8, 34), (14, 42), (19, 46), (19, 37), (16, 30), (19, 25), (16, 20)], "black_void", 2)
	c.pair([(16.5, 17), (12, 17), (7, 24), (17, 27.5), (15, 21)], "black_void", 3, 1)
	c.pair([(15, 33), (8, 29), (10, 35), (14, 41), (18, 44), (18, 38)], "black_void", 2, 1)
	c.socket(17, 30, "black_void", 9, 5, 3)
	c.line([(10, 27), (14, 30)], "black_void", 6)
	c.pair([(4, 25), (0, 19), (0, 31), (5, 37)], "black_void", 3, 1)
	c.pair([(9, 38), (2, 38), (6, 46), (12, 46)], "black_void", 3, 1)
	return c.image("#d030f0", 5)


def legend():
	"""White wings, a gold crown and the brightest stone of all."""
	c = Crest()
	c.wing([(17, 22), (17, 27), (17, 32), (18, 37)], [(4, 1), (3, 13), (5, 24), (9, 34)], "white", 4, 7)
	c.pair([(20, 42), (13, 43), (9, 37), (19, 36)], "gold", 3)
	c.mid([(24, 14), (15, 17), (14, 28), (18, 39), (24, 47)], "gold", 4)
	c.shade([(24, 14), (24, 47), (31, 39), (35, 17)], -1, False)
	c.mid([(24, 18), (17.5, 20), (17, 28), (20, 36), (24, 42)], "white", 3, 1)
	c.shade([(24, 18), (17, 20), (17, 28), (24, 28)], 1, False)
	c.mid([(24, -0.5), (20, 8), (16, 2), (14.5, 9), (9, 4), (12.5, 17), (24, 20.5)], "gold", 4)
	c.shade([(12, 14), (36, 14), (35, 18), (24, 21), (13, 18)], -1, False)
	c.line([(14, 15), (23, 17)], "gold", 6)
	c.gem(28, 6, 10, "mithril")
	c.gem(10, 2, 3, "crimson")
	return c.image("#ffe48a", 5)


CRESTS = {f.__name__: f for f in (nameless, squire, sellsword, vanguard, knight, griffonheart, banneret, oathsworn, nightwarden, dawnbringer,
	champion, dragonsbane, stormcrown, cinderborn, deathless, doomseer, voidbreaker, legend)}
VERSIONS = {}  # Other ideas for a crest, name -> how it's drawn, until one of them is picked.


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
