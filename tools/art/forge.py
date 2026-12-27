"""The forge: draws pixel art in the game's look from shapes described in code. Free, offline, no PixelLab.

A piece is sculpted from simple solids (balls, boxes, turned and cut-out shapes), each of a material. The forge lights it
from the upper left, turns the light into the few hard tones of each material, darkens the seams between parts and
puts the dark outline round it: the rules the rest of the art follows (docs/FORGE.md).

    python3 tools/art/forge.py [NAME ...]               draws pieces into tools/art/forged/ (no name: all of them)
    python3 tools/art/forge.py --show OUT [NAME ...]    the pieces large, every frame of those that move
    python3 tools/art/forge.py --board OUT [NAME ...]   the pieces shuffled in with library art, large and at phone size
    python3 tools/art/forge.py --pairs OUT [NAME ...]   each piece as last kept beside what the code draws now, shuffled
    python3 tools/art/forge.py --before OUT [NAME ...]  the same not shuffled, for the user: before above, now below
    python3 tools/art/forge.py --screenshot             the picture in docs/FORGE.md
    python3 tools/art/forge.py --check [NAME ...]       measures the pieces, or any .png given, against the library
    python3 tools/art/forge.py --materials OUT          every material, on a ball and a box; prints their names in order

The pieces are in forge_pieces.py. Needs numpy as well as Pillow.

Space is measured in anything you like (a piece is scaled to fill its frame): x to the right, y DOWN, z toward the viewer.
"""

import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = HERE / "forged"
OUTLINE = (6, 5, 9)
SHADE = (25, 18, 21)  # What the deepest shade of every material leans to, so that a piece of many materials holds together.
LIGHT = np.array([-0.52, -0.66, 0.54])  # Toward the light: the upper left, a little in front.
HEAT = [0.08, 0.24, 0.42, 0.6]  # How strong the light of a hot lamp is where each of its four colors begins.
DRAFT = "FORGE_DRAFT" in os.environ  # A rough picture in a fraction of the time, to pose something big.
SAMPLES = 4  # Rays per pixel, each way. A pixel takes the part most of its rays hit, so edges stay hard.


# --- Materials ------------------------------------------------------------------------------------------------------

# Tones from the deepest shade to the glint, read off the library's own pieces. Shades lean cold or red, lights lean
# warm, as there; the last tone is only for glints. `cuts` are the brightnesses (0..1) where one tone gives way to the next.
class Material:
    def __init__(self, tones, gloss=0.0, metal=0.0, glow=0.0, grain=0.0, along=None, wear=0.0, cuts=None, chips=0.0, streak=1.0):
        self.tones = [tuple(int(t[i:i + 2], 16) for i in (1, 3, 5)) for t in tones.split()]
        self.gloss, self.metal, self.glow, self.grain, self.along, self.wear = gloss, metal, glow, grain, along, wear
        self.chips = chips  # How readily its edges chip and its ends split: wood and stone.
        self.streak = streak  # How much longer than wide its worn patches are, along the grain: round ones make a board blotchy.
        n, top = len(self.tones) - 1, 0.92 if gloss >= 0.5 else 0.76
        self.cuts = cuts or [0.2 + (top - 0.2) * i / (n - 1) for i in range(n)]


MATERIALS = {
    "iron": Material("#1b1920 #34323b #545357 #7b8086 #a6abb0 #d2d5d9 #ffffff", gloss=0.6, metal=0.5, wear=0.3),
    "dark_iron": Material("#0f0e14 #1f1e27 #33343f #4a4e5a #6d7480 #a3adba", gloss=0.4, metal=0.5, wear=0.35),
    # For pots: dark iron, whose one step from its middle to its glint makes a slab of the light on anything big and round.
    "cast_iron": Material("#0f0e14 #1f1e27 #33343f #4a4e5a #656b77 #838c98 #a9b3bf", gloss=0.4, metal=0.5, wear=0.25, cuts=[0.2, 0.36, 0.52, 0.68, 0.86, 1.0]),
    "steel": Material("#1c2230 #3a4458 #62708a #93a3b8 #c3d0de #eaf1f8 #ffffff", gloss=0.7, metal=0.6, wear=0.22),
    "gold": Material("#3a1a05 #7a3d06 #b06a10 #e09c1c #f5cc3c #fbe98a #fffbe0", gloss=0.6, metal=0.4, wear=0.15),
    "old_gold": Material("#1e0f06 #452708 #75480f #a5721f #cf9c3a #efd07c", gloss=0.35, metal=0.45, wear=0.35),
    "bronze": Material("#2a0f08 #5a2410 #8c421a #bd6a2a #df9a4c #f7d49a", gloss=0.5, metal=0.5, wear=0.3),
    "verdigris": Material("#0d1a1a #1b3430 #2f5247 #51735a #84905f #b3a566 #ddca8c", gloss=0.5, metal=0.5, wear=0.4),
    "ghost": Material("#0a4a34 #0f7a4c #22b566 #62e68c #b6ffbc #f4fff0", glow=1.0),
    "night": Material("#080920 #14163f #242a6c #3d489c #6f7fd0 #b4c6ff #ffffff", gloss=0.55, metal=0.5, wear=0.12),
    "star": Material("#5a6ae0 #86a0ff #b4ccff #dcecff #ffffff #ffffff", glow=1.0),
    "hex": Material("#3a1078 #6a22c0 #9c48f0 #c88cff #ecd0ff #ffffff", glow=1.0),
    "leather": Material("#1e0c08 #3f1a0d #62311b #86502f #a87650", wear=0.4),
    "wood": Material("#1f0e0a #44251a #6b3f26 #96602f #c78d45 #e8bf74", grain=0.9, along="y", wear=0.3, chips=1.0),
    "old_wood": Material("#1a1115 #30201c #4f3629 #755338 #a0774a #cba36b", grain=0.8, along="y", wear=0.4, chips=1.0),  # Weathered: the camp's.
    "old_pale": Material("#2e1f1a #573a28 #8a5f38 #b27d44 #dba95f #edd08c", grain=0.7, along="y", wear=0.3, chips=1.0),
    "board": Material("#2e1f1a #573a28 #8a5f38 #b27d44 #dba95f #edd08c", grain=0.7, along="y", wear=0.45, chips=1.0, streak=12),  # Old_pale, worn along its grain.
    "crate": Material("#1a1115 #38241b #604028 #8d6239 #b98a4c #dcb572", grain=0.25, along="y", wear=0.2, chips=1.0),
    "moss": Material("#141a17 #28311f #3f4b2a #68713a #96984f", wear=0.3),
    "earth": Material("#1b1416 #30231f #48362a #625039 #80704e", wear=0.4),
    "pale_wood": Material("#3a1d10 #6f3b1e #a4682f #cf9a4a #ebc67a #f8e3a8", grain=0.8, along="y", wear=0.25, chips=1.0),
    "hide_red": Material("#1a0810 #3d101b #6b1a22 #9c2f2a #d3643f", cuts=[0.17, 0.4, 0.6, 0.8]),
    "demon": Material("#1b0711 #3e0f1c #701a23 #a6302a #da6536 #ffc27e", gloss=0.3, cuts=[0.17, 0.38, 0.57, 0.7, 0.83]),
    "plum": Material("#0d0912 #1b1320 #2c1e33 #432e4a #624564 #8d6a86", cuts=[0.17, 0.38, 0.57, 0.72, 0.88]),
    "wing_red": Material("#0d060c #1f0c16 #38121f #561c28 #7c2f33 #a9553f", cuts=[0.17, 0.38, 0.57, 0.72, 0.88]),
    "horn": Material("#0c0a0e #1f1a1e #3a3132 #5f5148 #93806a #d3c09a", gloss=0.35, wear=0.15),
    "fur": Material("#150c10 #2d1a1b #523324 #7d5237 #ab7c52 #d9b27c", cuts=[0.1, 0.28, 0.46, 0.6, 0.76]),
    "tooth": Material("#6b5646 #a8967a #d8caa2 #f6ecd0 #fffdf2"),
    "membrane": Material("#0f0509 #270a14 #451120 #67202a #8c3a36 #b8624c"),
    "bone": Material("#33231f #6b5646 #9c8568 #ccb890 #ebdfba #fffbe8", gloss=0.15, wear=0.3),
    "paper": Material("#5e3218 #a06f35 #cea155 #edd891 #fbf0c4"),
    "stone": Material("#1d1a22 #37333f #55525c #787680 #9d9ca2", wear=0.5, chips=0.6),
    "cut_stone": Material("#1d1a22 #37333f #55525c #787680 #9d9ca2", wear=0.05, chips=0.6),  # For walls: hardly worn, so its joints are what's seen.
    "hearth_stone": Material("#1d1a1e #38322f #5a4f4b #80736a #a89a8a", wear=0.05, chips=0.6),
    "red": Material("#2c060d #5e0f18 #8c1a1f #bb2220 #e2321f #f47a66 #ffffff", gloss=0.7),
    "blood": Material("#30050b #6a0c12 #a01418 #d2241e #f2604a", gloss=0.5),
    "cloth_red": Material("#26070d #4a0f18 #701a22 #96282c #b8443c"),
    "cloth_blue": Material("#0f1530 #1c2a58 #2c4684 #4569ae #7398d2"),
    "canvas": Material("#1d1815 #3a3029 #5d5040 #847459 #a89776 #cabb98", wear=0.02),
    "sail": Material("#2c251e #4a4234 #6a5e4c #898069 #b1a48c #d6ceb5"),  # The canvas, wood and rope of the tent in the camp.
    "tent_floor": Material("#1f0e0a #44251a #68402a #8a5b36 #b07f4c"),
    "rope": Material("#452e22 #724e35 #957250 #c79b74"),
    "lamplit": Material("#170b0b #2c1410 #4d2415 #7a3f1c #ad6828 #dd9c43 #f8d27e"),
    "faded": Material("#1d0b0d #35151a #532025 #713029 #91503c"),
    "wool_red": Material("#2a090d #4d1119 #741d23 #9a2f2d #bd4d3f"),
    "old_red": Material("#1c0809 #360f12 #561a1c #78292a #933a33 #aa5342", wear=0.1),
    "ice": Material("#04303f #01617b #148da5 #32bdd8 #6fe9fb #c9f6fc #ffffff", gloss=0.9),
    "sapphire": Material("#0c1a44 #1b3a86 #2c64c4 #4a94ea #92c8ff #ffffff", gloss=0.9),
    "violet": Material("#1f0a38 #42186a #69309c #9450cc #bb84ec #e6c8ff #ffffff", gloss=0.8),
    "emerald": Material("#06240f #12481c #23702a #3f9c3c #7cc862 #ccf0a4 #ffffff", gloss=0.7),
    "leaf": Material("#0c2414 #1c4220 #33682c #569038 #8ab850 #c4dc84"),
    "ember": Material("#7a1606 #b8300a #e8620e #fa9a1e #fdd548 #fff6c0", glow=1.0),
    "blue_fire": Material("#123a86 #1f66c8 #35a0ee #74d6fc #c8f6ff #ffffff", glow=1.0),
    "straw": Material("#241a13 #46331f #6f5531 #977a49 #bb9f68 #d9c494", grain=0.5, along="y", wear=0.1),
    "sand": Material("#7a4a14 #a87020 #d29a34 #ecc45c #fae69a"),
    "white": Material("#4c4a60 #8683a0 #b9b8cc #e2e2ec #ffffff"),
    "black": Material("#060509 #0d0c12 #17161f #262633 #474a5c", gloss=0.5),
}


# --- Shapes ---------------------------------------------------------------------------------------------------------

def _len(*parts):
    return np.sqrt(sum(p * p for p in parts))


def _hull(a, b):
    """The ball round two balls, each (middle, radius)."""
    (p, r), (q, s) = a, b
    d = np.linalg.norm(q - p)
    if d + s <= r:
        return a
    if d + r <= s:
        return b
    big = (d + r + s) / 2
    return p + (q - p) * (big - r) / d, big


class Shape:
    """A solid, as its distance function: points (N, 3) -> how far each is from the surface, negative inside."""

    def __init__(self, distance, reach, own=lambda p: p):
        self.distance = distance
        self.reach = reach  # A ball it lies in, (middle, radius): what's far from it needn't be worked out.
        self.own = own  # Where a point is on the shape before it was moved, so grain and skins move with it.

    def _moved(self, back, forth, grow=1.0, most=1.0):
        c, r = self.reach
        return Shape(lambda p: self.distance(back(p)) * grow, (forth(c), r * most), lambda p: self.own(back(p)))

    def _changed(self, distance, more=0.0, reach=None):
        c, r = reach or self.reach
        return Shape(distance, (c, r + more), self.own)

    def at(self, x=0, y=0, z=0):
        o = np.array([x, y, z], float)
        return self._moved(lambda p: p - o, lambda c: c + o)

    def turn(self, z=0, x=0, y=0):
        """Turned in degrees: `z` clockwise on the picture, `x` its top away from the viewer, `y` its right side away."""
        a, b, c = np.radians([z, x, y])
        rz = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
        ry = np.array([[np.cos(c), 0, np.sin(c)], [0, 1, 0], [-np.sin(c), 0, np.cos(c)]])
        m = rz @ rx @ ry
        return self._moved(lambda p: p @ m, lambda q: m @ q)

    def size(self, x=1, y=None, z=None):
        """Stretched, evenly with one number."""
        s = np.array([x, x if y is None else y, x if z is None else z], float)
        return self._moved(lambda p: p / s, lambda c: c * s, np.abs(s).min(), np.abs(s).max())

    def mirror(self):
        """And the same again on the other side of x = 0."""
        c, r = self.reach
        return self._changed(lambda p: np.minimum(self.distance(p), self.distance(p * [-1, 1, 1])), reach=(c * [0, 1, 1], r + abs(c[0])))

    def round(self, r):
        return self._changed(lambda p: self.distance(p) - r, r)

    def shell(self, t):
        """Hollowed out to a skin `t` thick on either side."""
        return self._changed(lambda p: np.abs(self.distance(p)) - t, t)

    def bend(self, k):
        """Bent sideways as it goes up, like a horn: `k` is about 1 / the radius."""
        c, r = self.reach
        return self._changed(lambda p: self.distance(np.stack([p[:, 0] - k * p[:, 1] ** 2 / 2, p[:, 1], p[:, 2]], 1)) * 0.7,
            abs(k) * (abs(c[1]) + r) ** 2 / 2)

    def __or__(self, other):
        return self._changed(lambda p: np.minimum(self.distance(p), other.distance(p)), reach=_hull(self.reach, other.reach))

    def __and__(self, other):
        return self._changed(lambda p: np.maximum(self.distance(p), other.distance(p)), reach=min(self.reach, other.reach, key=lambda b: b[1]))

    def __sub__(self, other):
        return self._changed(lambda p: np.maximum(self.distance(p), -other.distance(p)))

    def melt(self, other, k=2.0):
        """Joined with a soft seam `k` wide, like clay."""
        def f(p):
            a, b = self.distance(p), other.distance(p)
            h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
            return b * (1 - h) + a * h - k * h * (1 - h)
        return self._changed(f, k, _hull(self.reach, other.reach))


def _solid(f, middle, radius):
    return Shape(f, (np.array(middle, float), float(radius)))


def ball(r, ry=None, rz=None):
    s = _solid(lambda p: _len(p[:, 0], p[:, 1], p[:, 2]) - 1, (0, 0, 0), 1)
    return s.size(r, ry or r, rz or r)


def box(w, h, d, r=0.0):
    half = np.array([w, h, d]) / 2 - r
    def f(p):
        q = np.abs(p) - half
        return _len(*np.maximum(q, 0).T) + np.minimum(q.max(1), 0) - r
    return _solid(f, (0, 0, 0), np.linalg.norm([w, h, d]) / 2)


def _run(a, b):
    """Where a point is on something that runs from a to b: y along it, so grain and strands do too."""
    y = (b - a) / (np.linalg.norm(b - a) + 1e-9)
    x = np.cross(y, [0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0]) - y * y[0]
    x /= np.linalg.norm(x)
    axes = np.stack([x, y, np.cross(x, y)], 1)
    return lambda p: (p - a) @ axes


def rod(a, b, r, r2=None):
    """A round bar from a to b, `r` thick at a and `r2` at b. Its own y runs from a to b."""
    a, b = (np.array([*q, 0, 0][:3], float) for q in (a, b))
    r2 = r if r2 is None else r2
    def f(p):
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        return _len(*(p - a - t[:, None] * (b - a)).T) - (r + (r2 - r) * t)
    return Shape(f, (np.array((a + b) / 2, float), np.linalg.norm(b - a) / 2 + max(r, r2)), _run(a, b))


def along(points, steps=14):
    """A smooth curve through the points."""
    q = np.array([[*a, 0][:3] for a in points], float)
    pad = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]])
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    return np.vstack([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
        for a, b, c, d in zip(pad, pad[1:], pad[2:], pad[3:])] + [q[-1:]])


def tube(points, r, r2=None, steps=8):
    """A rod along a smooth curve through the points, tapering from `r` to `r2`; or `r` is a list, the thickness at each point."""
    line = along(points, steps)
    n = len(line) - 1
    thick = np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(r)), r) if isinstance(r, (list, tuple)) \
        else np.linspace(r, r if r2 is None else r2, n + 1)
    a, d = line[:-1], np.diff(line, axis=0)
    dd = (d * d).sum(1) + 1e-12
    def f(p):
        w = p[:, None, :] - a
        t = np.clip((w * d).sum(2) / dd, 0, 1)
        w -= t[..., None] * d
        return (np.sqrt((w * w).sum(2)) - (thick[:-1] + np.diff(thick) * t)).min(1)
    middle = (line.min(0) + line.max(0)) / 2
    own = _run(line[0], line[-1]) if np.linalg.norm(line[-1] - line[0]) > 1 else lambda p: p
    return Shape(f, (np.array(middle, float), np.linalg.norm(line - middle, axis=1).max() + thick.max()), own)


def muscle(a, b, r, r2=None, flat=1.0, low=0.5, blunt=0.0):
    """A belly of muscle from a to b, `r` thick at its thickest (`low`: how far along), and `flat` of that toward the
    viewer. Blunt ends make it a slab. Its own y runs from a to b, for `fibers`."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    long = np.linalg.norm(d)
    y = d / long
    x = np.cross(y, [0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0])
    x /= np.linalg.norm(x)
    z = np.cross(x, y)
    axes = np.stack([x, y, z], 1)
    thick = np.array([r, r * flat])
    def f(p):
        q = (p - a) @ axes
        t = q[:, 1] / long
        u = np.where(t < low, (low - t) / low, (t - low) / (1 - low))
        belly = np.sqrt(np.clip(1 - np.clip(u, 0, 1) ** (2 + 2 * blunt), 0.0004, 1))
        side = _len(q[:, 0] / thick[0], q[:, 2] / thick[1])
        inside = (side - belly) * thick.min() / np.sqrt(1 + (2 * np.clip(u, 0, 0.9) * thick.min() / long) ** 2)
        over = np.maximum(0, np.maximum(-t, t - 1)) * long
        return np.where(over > 0, _len(over, np.maximum(0, _len(q[:, 0], q[:, 2]))), inside)
    return Shape(f, ((a + b) / 2, _len(long / 2, r) * 1.0 + 0.1), lambda p: (p - a) @ axes)


def ring(big, small, flat=1.0):
    """A ring facing the viewer; `flat` below 1 makes it a wide hoop, above 1 a flat washer."""
    return _solid(lambda p: (_len(_len(p[:, 0], p[:, 1]) - big, p[:, 2] * flat) - small) * min(1, 1 / flat), (0, 0, 0),
        np.hypot(big + small, small / flat))


def hoop(middle, axis, big, small):
    """A ring round `axis` (a direction): a groove round a horn, the rim of a bracer."""
    c, d = np.array(middle, float), np.array(axis, float)

    def f(p):
        q = p - c
        h = q @ d
        return np.hypot(np.linalg.norm(q - h[:, None] * d, axis=1) - big, h) - small
    return Shape(f, (c, big + small))


def _polygon(points):
    q = np.array(points, float)
    e = np.roll(q, -1, 0) - q
    ee = (e * e).sum(1) + 1e-9
    def f(x, y):
        wx, wy = x[:, None] - q[:, 0], y[:, None] - q[:, 1]
        t = np.clip((wx * e[:, 0] + wy * e[:, 1]) / ee, 0, 1)
        best = _len(wx - e[:, 0] * t, wy - e[:, 1] * t).min(1)
        up = (wy < 0) != (wy - e[:, 1] < 0)
        with np.errstate(divide="ignore", invalid="ignore"):
            inside = (up & (wx < e[:, 0] * wy / e[:, 1])).sum(1) % 2 == 1
        return np.where(inside, -best, best)
    return f


def smooth(points, steps=6):
    """The points of an outline, rounded into a flowing closed curve."""
    q = np.array(points, float)
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    a, b, c, d = np.roll(q, 1, 0), q, np.roll(q, -1, 0), np.roll(q, -2, 0)
    return np.concatenate([0.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t ** 2
        + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ** 3) for i in range(len(q))])


def plate(points, thick=2.0, bevel=0.0, puff=0.0):
    """A cut-out shape facing the viewer. `bevel`: a slanted rim that wide (a blade ground to its middle needs one as wide
    as half of it). `puff`: domed like a cushion, that high."""
    outline = _polygon(points)
    def f(p):
        d = outline(p[:, 0], p[:, 1])
        depth = np.maximum(-d, 0)
        half = np.full(d.shape, thick / 2)
        if bevel:
            half = half * np.clip(depth / bevel, 0.04, 1)
        if puff:
            half = half + puff * np.sqrt(np.clip(depth / max(1e-6, puff * 2), 0, 1))
        side = np.abs(p[:, 2]) - half
        return np.where((d > 0) & (side > 0), _len(d, side), np.maximum(d, side)) * (0.55 if bevel or puff else 1)
    q = np.array(points, float)
    middle = (q.min(0) + q.max(0)) / 2
    return _solid(f, (*middle, 0), np.hypot(np.linalg.norm(q - middle, axis=1).max(), thick / 2 + puff))


def cloth(points, wide, wide2=None, fold=2.4, deep=0.8, torn=1.6, seed=0):
    """A strip of cloth hanging along a curve, `wide` at the top and `wide2` at its torn end, in folds that run down it: a scarf, a rag,
    a pennant. A tube of the same red looks like a pipe. `fold`: how wide one is, `deep`: how far it stands out."""
    line = along(points, 6)
    n = len(line)
    way = np.gradient(line[:, :2], axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None] + 1e-9
    side = np.stack([-way[:, 1], way[:, 0]], 1)
    half = np.interp(np.linspace(0, 1, n), [0, 0.7, 1], [wide / 2, (wide + (wide2 or wide)) / 4 * 1.05, (wide2 or wide) / 2])[:, None]
    chance = np.random.default_rng(seed)
    hem = [line[-1, :2] + side[-1] * half[-1] * t + way[-1] * torn * (chance.uniform(0.3, 1) if i % 2 else -chance.uniform(0.2, 0.8))
        for i, t in enumerate(np.linspace(-1, 1, 5))]
    outline = _polygon(np.concatenate([line[:, :2] - side * half, hem, (line[:, :2] + side * half)[::-1]]))
    def place(p):
        """How far across the strip a point is, how far down it, and how far before it."""
        near = ((p[:, None, :2] - line[None, :, :2]) ** 2).sum(2).argmin(1)
        off = p[:, :2] - line[near, :2]
        return np.stack([(off * side[near]).sum(1), near.astype(float), p[:, 2] - line[near, 2]], 1)
    def f(p):
        across, down, front = place(p).T
        wave = deep * np.sin(across * 2 * np.pi / fold + 0.9 * np.sin(down * 0.35 + seed)) * np.clip(down / 3, 0.3, 1)
        d, z = outline(p[:, 0], p[:, 1]), np.abs(front - wave) - 0.7
        return np.where((d > 0) & (z > 0), _len(d, z), np.maximum(d, z)) * 0.5
    middle = (line.min(0) + line.max(0)) / 2
    return Shape(f, (middle, np.linalg.norm(line - middle, axis=1).max() + wide + torn + deep), place)


def rock(w, h, d, seed=0, faces=11):
    """A broken stone, `w` by `h` by `d`: flat faces that meet in edges, each with one tone. Balls with cracks turn to rubble when small."""
    chance = np.random.default_rng(seed)
    n = chance.normal(size=(faces, 3))
    n[0], n[1] = (-0.3, -1, 0.25), (-0.75, -0.15, 0.65)  # One face to the light and one toward the viewer, so it always reads.
    n /= np.linalg.norm(n, axis=1)[:, None]
    n = np.vstack([n, np.eye(3), -np.eye(3)])
    far = np.concatenate([chance.uniform(0.62, 0.86, faces), np.ones(6)])
    half = np.array([w, h, d]) / 2
    flat = n / half
    long = np.linalg.norm(flat, axis=1)
    return _solid(lambda p: ((p @ flat.T - far) / long).max(1), (0, 0, 0), np.linalg.norm(half))


def tongues(w, h, seed=0, count=4, inner=1.0):
    """The outline of flames standing on y = 0: tongues of unlike height, each bent its own way. `inner` below 1: the same flames, that much
    of them, for the hotter fire within."""
    chance = np.random.default_rng(seed)
    step, best, flames = w / count, count // 2, None
    for i in range(count):
        x = -w / 2 + step * (i + 0.5)
        tall = h if i == best else h * (chance.uniform(0.62, 0.8) if (i - best) % 2 == 0 else chance.uniform(0.42, 0.56))
        bend = step * chance.uniform(0.3, 0.6) * (1 if (i + seed) % 2 else -1)
        r, t = step * 0.62 * inner, tall * (inner if inner == 1 else inner * 0.9)
        curl = [(x - r * 0.7, 0), (x - r - bend * 0.2, -t * 0.25), (x - r * 0.7 - bend * 0.3, -t * 0.55), (x + bend, -t), (x + r * 0.6 - bend * 0.1, -t * 0.5), (x + r, -t * 0.22), (x + r * 0.7, 0)]
        one = plate(curl, 1.6)
        flames = one if flames is None else flames | one
    return flames


def turned(profile):
    """A shape turned on a lathe about the upright axis, from its right-hand outline: [(radius, y), ...] top to bottom."""
    q = [(r, y) for r, y in profile]
    outline = _polygon([(0, q[0][1])] + q + [(0, q[-1][1])] + [(-1, q[-1][1]), (-1, q[0][1])])
    middle = (q[0][1] + q[-1][1]) / 2
    return _solid(lambda p: outline(_len(p[:, 0], p[:, 2]), p[:, 1]), (0, middle, 0), max(np.hypot(r, y - middle) for r, y in q))


def cone(r, h, r2=0.0):
    """Standing on its base, its tip (or `r2` wide top) at y = -h."""
    return turned([(r2, -h), (r, 0)])


def horn(points, r, r2=0.2):
    """A tapering tooth, claw, spike or horn along a curve."""
    return tube(points, r, r2, 5)


def gem(r, h, sides=6, crown=0.35):
    """A cut stone standing on its point: flat faces, a table on top."""
    turns = np.arange(sides) * 2 * np.pi / sides + np.pi / sides
    def f(p):
        around = np.max([p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a) for a in turns], 0)
        low = (around * h * (1 - crown) + p[:, 1] * r - r * h * (1 - crown)) / _len(h * (1 - crown), r)
        up = (around * h * crown - p[:, 1] * r * 0.5 - r * h * crown) / _len(h * crown, r * 0.5)
        return np.max([low, up, -p[:, 1] - h * crown], 0)
    return _solid(f, (0, 0, 0), np.hypot(r * 1.5, h))


def shard(r, h, sides=5):
    """A crystal: a prism with a pointed end, standing on y = 0."""
    turns = np.arange(sides) * 2 * np.pi / sides + 0.35
    def f(p):
        around = np.max([p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a) for a in turns], 0)
        return np.max([around - r, p[:, 1], (around * h * 0.4 - (p[:, 1] + h) * r) / _len(h * 0.4, r)], 0)
    return _solid(f, (0, -h / 2, 0), np.hypot(h / 2, r * 1.5))


# --- Skins ----------------------------------------------------------------------------------------------------------

# What a part's surface is like: a function of points on it (in its own space, before it was moved) that gives how high the
# surface stands there, whether it's a groove to be inked, and how much lighter or darker it is. Sizes are in the piece's units.

def _cells(q, seed=0):
    """Pebbles packed together: how far each point is from the nearest one's middle, from the edge to the next, and which it is."""
    i = np.floor(q).astype(np.int64)
    first, second, which = np.full(len(q), 9.0), np.full(len(q), 9.0), np.zeros(len(q))
    for c in np.ndindex(3, 3, 3):
        k = i + np.array(c) - 1
        h = [_hash(k, seed + n) for n in range(3)]
        d = _len(*(k + np.stack(h, 1) * 0.8 + 0.1 - q).T)
        near = d < first
        second = np.where(near, first, np.minimum(second, d))
        which = np.where(near, _hash(k, seed + 7), which)
        first = np.where(near, d, first)
    return first, second - first, which


def cracks(size, wide=0.1, vary=0.16, high=0.0, stretch=(1, 1, 1)):
    """Broken into stones, scales or plates: each its own shade, with a dark line between. `high` rounds each one."""
    def skin(p):
        first, edge, which = _cells(p / size / np.array(stretch))
        return -first * high * size, edge < wide, (which - 0.5) * 2 * vary
    return skin


def scales(size, long=1.0, around=None, vary=0.1):
    """Rows of overlapping scales pointing down (y); `around`: wrapped round an upright body of that radius."""
    def skin(p):
        u = (np.arctan2(p[:, 0], p[:, 2]) * around if around else p[:, 0]) / size
        v = p[:, 1] / size / long
        best = np.zeros(len(p))
        row = np.floor(v)
        shade = np.zeros(len(p))
        open_ = np.ones(len(p), bool)
        edge = np.zeros(len(p), bool)
        for back in (0, 1):  # The scale of the row above lies over this one's top.
            r = row - 1 + back
            mid = np.floor(u + (r % 2) * 0.5) + 0.5 - (r % 2) * 0.5
            d = _len((u - mid) * 1.1, np.maximum(0, v - r - 0.55) * 1.15)
            on = open_ & (d < 0.56)
            best = np.where(on, (0.56 - d) * 0.5 + (v - r) * 0.5, best)
            edge |= on & (d > 0.43)
            shade = np.where(on, (_hash(np.stack([mid * 2, r, r], 1).astype(np.int64), 3) - 0.5) * 2 * vary, shade)
            open_ &= ~on
        return best * size * 0.6, edge | open_, shade
    return skin


def planks(size, axis="x", wide=0.13, vary=0.13):
    """Boards or bands `size` wide, side by side along the axis, a dark line between."""
    n = "xyz".index(axis)
    def skin(p):
        t = p[:, n] / size + 100.5
        k = np.floor(t).astype(np.int64)
        edge = np.minimum(t - k, 1 - (t - k)) * 2
        return np.sqrt(np.clip(edge, 0, 0.5)) * 0.2 * size, edge < wide * 2, (_hash(np.stack([k, k, k], 1), 5) - 0.5) * 2 * vary
    return skin


def folds(size, along="y", deep=0.5, seed=0):
    """Cloth hanging in folds that run along the axis."""
    stretch = np.where([a == along for a in "xyz"], 12.0, 1.0)
    def skin(p):
        q = p + (_noise(p, size * 4, seed + 1)[:, None] - 0.5) * size * 2
        h = _noise(q / stretch, size, seed) + 0.5 * _noise(q / stretch, size * 0.5, seed + 2)
        return h * size * deep * 2, np.zeros(len(p), bool), np.zeros(len(p))
    return skin


def fibers(size=1.6, deep=0.5, dark=0.0, seed=0, long=7.0, along="y"):
    """Strands that run along the shape's own y, or another axis: muscle, hair, bark. `dark`: how many of them are a black line."""
    def skin(p):
        q = p / np.where([a == along for a in "xyz"], long, 1)
        h = _noise(q, size, seed) * 0.7 + _noise(q, size * 0.5, seed + 1) * 0.3
        return h * size * deep * 2, h < 0.2 + 0.3 * dark if dark else np.zeros(len(p), bool), (h - 0.5) * 0.3
    return skin


def masonry(w, h, vary=0.1, seed=0):
    """A wall of cut stones about `w` by `h`, in courses. The joints are drawn on the finished picture, between one stone and the next, so
    they're always one clean line; at least 5 pixels to a stone. A side wall is too narrow for more than its courses."""
    def skin(p):
        row = np.floor(p[:, 1] / h + 50)
        k = np.stack([row, row * 0, row * 0 + seed], 1).astype(np.int64)
        column = np.floor(p[:, 0] / (w * (0.85 + 0.3 * _hash(k, 5))) + 50 + (row % 2) * 0.5 + 0.3 * _hash(k, 6))
        which = row * 1000 + column
        ids = np.stack([which, which * 0, which * 0 + seed], 1).astype(np.int64)
        return np.zeros(len(p)), np.zeros(len(p), bool), (_hash(ids, 9) - 0.5) * 2 * vary, which
    return skin


def archway(x, wide, top, foot, deep):
    """The hole of an arch, to cut out of a wall: round at `top`, straight down to `foot`. `Piece.arch` sets the stones round it."""
    r = wide / 2
    return plate([(x + r, foot), *((x + r * np.cos(a), top + r - r * np.sin(a)) for a in np.linspace(0, np.pi, 13)), (x - r, foot)], deep)


def gores(n, sag, wide=0.05, start=0.0):
    """Cloth sewn from `n` strips round an upright pole, each sagging between its seams."""
    def skin(p):
        a = (np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) + 1) * n + start
        t = a - np.floor(a)
        return sag * -np.sin(np.pi * t), np.minimum(t, 1 - t) < wide, np.zeros(len(p))
    return skin


def drape(n, deep=0.5, seed=0):
    """Cloth hanging round an upright pole in `n` or so folds, which all run down from the top."""
    def skin(p):
        a = np.arctan2(p[:, 0], p[:, 2]) * n / (2 * np.pi)
        a = a + (_noise(p, 9.0, seed + 1) - 0.5) * 0.7
        q = np.stack([np.cos(a * 2 * np.pi / n) * n / 6, p[:, 1] / 60, np.sin(a * 2 * np.pi / n) * n / 6], 1)
        h = _noise(q, 0.62, seed) + 0.4 * _noise(q, 0.3, seed + 2)
        return h * deep * np.minimum(1, np.hypot(p[:, 0], p[:, 2]) / 7) * 3, np.zeros(len(p), bool), np.zeros(len(p))
    return skin


def wedges(n, start=0.0, far=200):
    """Every other one of `n` slices round the upright axis, to paint stripes with."""
    def f(p):
        a = (np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) + 1) * n + start
        return np.where(np.floor(a) % 2 == 0, -1.0, 1.0)
    return _solid(f, (0, 0, 0), far)


def both(*skins):
    """Several skins at once."""
    def skin(p):
        each = [f(p) for f in skins]
        return sum(e[0] for e in each), np.any([e[1] for e in each], 0), sum(e[2] for e in each)
    return skin


# --- Drawing --------------------------------------------------------------------------------------------------------

def _hash(k, seed=0):
    """A number in 0..1 for each whole point, the same every time."""
    h = (k[:, 0] * 374761393 + k[:, 1] * 668265263 + k[:, 2] * 1274126177 + seed * 9176) & 0x7FFFFFFF
    return (((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF) / 0x7FFFFFFF


def _noise(p, scale, seed=0):
    """Smooth lumps of 0..1, the same every time."""
    q = p / scale + 31.7 + seed * 7.3
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    return sum(_hash(i + c, seed) * np.prod(np.where(np.array(c), f, 1 - f), 1) for c in np.ndindex(2, 2, 2))


BODIES = ("demon", "hide_red", "fur")  # What `facets` and `sinew` work on: living things, not their gear.


class Piece:
    """What gets drawn: solids of a material, paint on them, and dots set by hand.

    size: the frame, a number or (w, h). fit: how much of it to fill (the outline comes on top). pitch, yaw: how far
    the camera looks down and from the right. ground: stands on the frame's bottom edge instead of in the middle.
    kind: the library art it belongs with, for --board and --check (LIBRARY). spot: (x, y, units per pixel) holds the
    camera there instead of fitting the piece to its frame; one that moves needs it, or it would grow and shrink.
    haze: how much darker the far side of it is than the near side, for a big creature or building.
    flesh: 0 to 1, for a body. Each muscle becomes a mass of its own: ink in the creases, most of it in deep shade, the
    light in small hard patches. facets: chisels it into flat planes about that many pixels wide, as a hand would draw
    them, where a sculpture shades off smoothly. sinew: how strongly strokes along the muscles break up the
    borders between its tones (0.1 to 0.25), which would otherwise be the smooth rings of a rendered ball. nicks: use leaves its marks on what's
    worn; off for what moves, where they'd jump about, and for a part drawn on its own for something bigger. fall: how much darker the lower right of the whole piece is than its upper
    left, so that it's lit as one thing and not part by part; its deepest shades are shared too. 0 for neither. stains: how much its
    materials' worn patches show; low for a face with something carved in it, which they'd muddle."""

    def __init__(self, size=32, fit=None, pitch=0, yaw=0, ground=False, kind="icons", spot=None, haze=0.0, outline=True,
            flesh=0.0, facets=0.0, sinew=0.0, nicks=True, fall=0.26, stains=1.0):
        self.w, self.h = (size, size) if isinstance(size, int) else size
        self.fit = fit or min(self.w, self.h) - 2
        self.pitch, self.yaw, self.ground, self.kind, self.spot, self.haze = pitch, yaw, ground, kind, spot, haze
        self.outline, self.flesh, self.facets, self.sinew, self.rim_light = outline, flesh, facets, sinew, None
        self.nicks, self.fall, self.stains, self.growth = nicks, fall, stains, None
        self.solids, self.coats, self.dots, self.lamps, self.lying, self.stamps = [], [], {}, [], {}, []
        self.samples = 1 if DRAFT else SAMPLES if max(self.w, self.h) <= 64 else SAMPLES - 1

    def add(self, shape, material, seam=True, tone=0.0, skin=None, lies=None):
        """`seam`: a dark line where it stands before another part. `tone` makes the whole part lighter or darker.
        `skin`: what its surface is like (cracks, scales, planks, folds...). `lies`: "x" or "z" for a board or beam that is longest
        that way, so the grain of its wood runs along it and not across; "xz" for a box planked all round."""
        if lies:
            self.lying[len(self.solids)] = ["xyz".index(a) for a in lies]
        self.solids.append((shape, MATERIALS[material], seam, tone, skin))
        return self

    def paint(self, region, material, tone=0.0):
        """What of the solids so far lies inside `region` is of another material: stripes, an iris, a stain."""
        self.coats.append((region, MATERIALS[material], len(self.solids), tone))
        return self

    def carve(self, region, deep=True):
        """What of the solids so far lies inside `region` is cut into them: letters, a cross, a crack. Dark where its own edge keeps the light out, with
        light on the lip below and right of it, which is what tells a carving from paint. `deep`: ink to the bottom, or else a wide cut shows its floor.
        Turn it with what it's cut into, and leave its edges worn: ruled straight, it looks stamped on."""
        self.coats.append((region, None, len(self.solids), -0.3 if deep else -0.2))
        return self

    def fire(self, at, w, h, seed=0, count=4, glow=1.0, front=0.0, behind=0.0):
        """Flames `w` wide and `h` high standing at `at`, facing the viewer however the piece is turned: red at the rim, pale in the middle.
        `glow`: how strongly they light what's round them. `front`: how far before them the light stands, in widths: 0 under a pot, so only its
        belly catches it, about 0.6 in a hearth, so its arch does too. `behind`: how high deep red flames stand behind these, of their height: under a pot, where
        what shows between the tongues would else be ink."""
        place = lambda shape: shape.turn(y=self.yaw).at(*at)
        if behind:
            self.add(place(tongues(w * 0.96, h * behind, seed + 1, 3).at(0, 0, -w / 2)), "ember", tone=-0.62, seam=False)
        self.add(place(tongues(w, h, seed, count)), "ember", tone=-0.3, seam=False)
        for inner, tone in ((0.72, -0.02), (0.42, 0.3)):
            self.paint(place(tongues(w, h, seed, count, inner).size(1, 1, 3)), "ember", tone=tone)
        if glow:
            self.lamp((at[0], at[1] - h * 0.45, at[2] + w * front), w * 1.25, "ember", glow, tone=-4)

    def arch(self, x, wide, top, foot, z, material="stone", band=4.4, tone=0.3):
        """The stones round an `archway` in a wall whose face is at `z`: wedges over it, a keystone at the top, blocks down its sides. They
        stand a little proud of the wall with a dark joint between them, so the arch reads before the wall does."""
        r, cy = wide / 2, top + wide / 2
        count = 2 * round(np.pi * (r + band / 2) / 9.6) + 1
        gap = 0.62 / (r + band / 2)
        self.paint((archway(x, wide + band * 2, top - band, foot, 3) - archway(x, wide, top, foot, 9)).at(0, 0, z), material, tone=-0.6)
        for i in range(count):
            a, b, key = np.pi * i / count + gap, np.pi * (i + 1) / count - gap, 0.7 * (i == count // 2)
            ends = [(a, r), (a, r + band + key), ((a + b) / 2, r + band + key), (b, r + band + key), (b, r), ((a + b) / 2, r)]
            self.add(plate([(x + q * np.cos(t), cy - q * np.sin(t)) for t, q in ends], 2.6).at(0, 0, z), material, tone=tone + 0.09 * (i % 2))
        rows = max(1, round((foot - cy) / 5))
        for side in (-1, 1):
            for i in range(rows):
                y, tall = cy + (i + 0.5) * (foot - cy) / rows, (foot - cy) / rows
                self.add(box(band - 0.4 * (i % 2), tall - 0.9, 2.6).at(x + side * (r + band / 2), y, z), material, tone=tone + 0.09 * (i % 2))

    def vessel(self, profile, at, material, fill=None, bits=(), tone=0.0, lean=14, full=0.12, wall=0.9, hot=0.0):
        """A pot, bowl or pan you can see into: `profile` as for `turned`, its rim first. Its mouth tips toward the viewer by `lean` degrees, as a hand
        would draw it, or it shows as a slit. `fill`: what's in it, `full` of its height below the rim; `bits`: what floats there, each a material, or "bubble". `hot`: how much the fill shines by itself."""
        place = lambda shape: shape.turn(x=-lean).at(*at)
        r, y = profile[0]
        deep = (max(b for _, b in profile) - y) * full
        inside = turned([(r - wall, y - 3), (r - wall, y + deep + 0.4)])
        self.add(place(turned(profile) - inside), material, tone=tone)
        self.paint(place(turned([(r - wall + 0.25, y + 0.35), (r - wall + 0.25, y + deep + 1)])), material, tone=-0.45)
        self.add(place(turned([(r - wall, y - 0.5), (r + 0.5, y - 0.5), (r + 0.5, y + 0.9), (r - wall, y + 0.9)]) - inside), material, tone=tone + 0.16, seam=False)
        if fill:
            self.add(place(turned([(r - wall, y + deep), (r - wall, y + deep + 0.8), (0.1, y + deep + 0.8)])), fill, tone=-0.24, seam=False)  # It lies in the pot's own shade.
            self.paint(place(ball(r * 0.42, 9, r * 0.24).at(-r * 0.22, y + deep, r * 0.2)), fill, tone=-0.06)
            if hot:  # Two pools of light, one in the other: brightest where it boils.
                self.paint(place(ball(r * 0.62, 9, r * 0.36).at(r * 0.04, y + deep, r * 0.08)), fill, tone=hot * 0.16 - 0.2)
                self.paint(place(ball(r * 0.34, 9, r * 0.17).at(-r * 0.02, y + deep, r * 0.02)), fill, tone=hot * 0.26 - 0.2)
                self.lamp(place(ball(0.1).at(0, y + deep - 1, 0)).reach[0], r * 1.3, fill, 0.6 + hot, tone=-4)
            within = turned([(r - wall + 0.1, y + deep - 0.2), (r - wall + 0.1, y + deep + 1)])
            self.paint(place(ball(r, 9, r * 0.5).at(0, y + deep, -r * 0.95) & within), fill, tone=-0.42)  # Under the far rim it's darkest.
            for i, bit in enumerate(bits):
                if bit == "bubble":  # A dark ring, light within, a glint: three sizes, or they look like eggs.
                    spot = np.array([(r - wall) * (-0.44, 0.36, 0.06, 0.62, -0.04)[i % 5], y + deep - 0.2, (r - wall) * (-0.06, 0.12, -0.5, -0.3, 0.1)[i % 5]])
                    a = np.radians(-lean)
                    spot = np.array([spot[0], spot[1] * np.cos(a) - spot[2] * np.sin(a), spot[1] * np.sin(a) + spot[2] * np.cos(a)]) + at
                    self.stamp(spot, ((".ddd.", "dgbbd", "dbbcd", ".ddd."), (".dd.", "dgcd", ".dd."), ("gd", "dd"))[(0, 1, 2, 2, 1)[i % 5]],
                        {"d": (fill, 1), "c": (fill, 3), "b": (fill, 4), "g": (fill, 5)}, shade=False)
                    continue
                a, q, big = i * 2.4 + 0.6, (r - wall) * (0.3 + 0.3 * (i % 2)), (r * 0.17 + 0.35) * (1.1, 0.7, 1.35)[i % 3]
                self.add(place(ball(big, big * 0.6, big).at(q * np.sin(a), y + deep - 0.1, q * np.cos(a))), bit, tone=0.08, seam=False)

    def stamp(self, at, rows, inks, shade=True):
        """A thing too small to sculpt (under about 8 pixels wide: a ladle, a key, a sprig), drawn by hand: `rows` of characters, a pixel each, its top
        middle at the point `at`. `inks`: what each character is, (material, tone counted from the darkest). `shade`: a dark edge round it."""
        self.stamps.append((at, rows, inks, shade))
        return self

    def lamp(self, at, reach, material="ember", strength=1.0, tone=-3, hot=False):
        """Something there gives light: what's near and faces it takes on the material's color. `hot`: a fire close under something, whose light
        goes from the material's deep red where it ends to its orange where the flames touch; in one color, it looks like rust."""
        tones = np.array(MATERIALS[material].tones, float)
        self.lamps.append((np.array(at, float), reach, tones[[0, 1, 2, 2]] if hot else tones[tone], strength))
        return self

    def rim(self, material, tone=-3, on=None):
        """A thin line of colored light along the undersides, as if a fire burned below. `on`: only on these materials."""
        self.rim_light = (np.array(MATERIALS[material].tones[tone], float), on and [MATERIALS[m] for m in on])
        return self

    def overgrow(self, much=0.5, seed=0, on="stone", moss="moss"):
        """Moss creeping over the tops of what's made of `on`, in cushions that hang a few pixels down: light on top, dark under."""
        self.growth = much, seed, MATERIALS[on], MATERIALS[moss]
        return self

    def dot(self, x, y, what):
        """The last touch: a pixel of the finished picture set to a color, or its tone moved by +1, -1..., None clears it."""
        self.dots[x, y] = what
        return self

    # The picture's right, down and toward-the-viewer directions, in the piece's own space.
    def _camera(self):
        a, b = np.radians([self.pitch, self.yaw])
        toward = np.array([np.sin(b) * np.cos(a), -np.sin(a), np.cos(b) * np.cos(a)])
        right = np.array([np.cos(b), 0, -np.sin(b)])
        return right, np.cross(toward, right), toward

    def _near(self, points, way=None, far=0.0, pad=0.0):
        """Which solids can matter to these points, or to what lies on from them."""
        c = (points.min(0) + points.max(0)) / 2
        r = np.linalg.norm(points - c, axis=1).max() + pad
        rel = self._middles - c
        t = np.clip(rel @ way, 0, far) if way is not None else np.zeros(len(rel))
        off = rel - (t[:, None] * way if way is not None else 0)
        return np.nonzero(np.linalg.norm(off, axis=1) < self._radii + r)[0]

    def _field(self, p, which):
        return np.array([self.solids[i][0].distance(p) for i in which])

    def _march(self, start, way, far, floor):
        """How far each point can go that way before it hits something."""
        t, hit = np.zeros(len(start)), np.zeros(len(start), bool)
        which = self._near(start, way, far)
        if not len(which):
            return t + far, hit
        idx = np.arange(len(start))
        for _ in range(140):
            d = self._field(start[idx] + way * t[idx, None], which).min(0)
            hit[idx[d < floor]] = True
            t[idx] += np.maximum(d, floor * 0.5) * 0.85
            idx = idx[(d >= floor) & (t[idx] < far)]
            if not len(idx):
                break
        return t, hit

    def _begin(self):
        self._middles = np.array([s[0].reach[0] for s in self.solids])
        self._radii = np.array([s[0].reach[1] for s in self.solids])

    def _bounds(self):
        """The piece's middle and size on the picture."""
        right, down, toward = self._camera()
        lo = np.array([(self._middles @ a - self._radii).min() for a in (right, down)])
        hi = np.array([(self._middles @ a + self._radii).max() for a in (right, down)])
        deep = np.abs(self._middles @ toward).max() + self._radii.max() + 1
        for n in (40, 72):
            step = max(hi - lo) / n
            xs, ys = (np.arange(a - step, b + step * 2, step) for a, b in zip(lo, hi))
            seen = np.zeros((len(ys), len(xs)), bool)
            for j in range(0, len(ys), 12):
                for i in range(0, len(xs), 12):
                    x, y = np.meshgrid(xs[i:i + 12], ys[j:j + 12])
                    start = x.ravel()[:, None] * right + y.ravel()[:, None] * down + toward * deep
                    seen[j:j + 12, i:i + 12] = self._march(start, -toward, 2 * deep, step * 0.1)[1].reshape(x.shape)
            rows, columns = np.nonzero(seen.any(1))[0], np.nonzero(seen.any(0))[0]
            lo, hi = np.array([xs[columns[0]], ys[rows[0]]]), np.array([xs[columns[-1]], ys[rows[-1]]])
        return (lo + hi) / 2, hi - lo + step

    def pixel(self, x, y, z):
        """Where a point lands on the finished picture, to lay a drawing over it (forge_draw.py)."""
        right, down, _ = self._camera()
        (mx, my), scale = self.placed
        p = np.array([x, y, z], float)
        return round((p @ right - mx) / scale + self.w / 2), round((p @ down - my) / scale + self.h / 2)

    def draw(self):
        self._begin()
        right, down, toward = self._camera()
        mid, extent = self._bounds() if self.spot is None else (np.array(self.spot[:2], float), None)
        scale = max(extent) / self.fit if self.spot is None else self.spot[2]  # Units per pixel.
        if self.ground and self.spot is None:
            mid[1] += extent[1] / 2 - (self.h / 2 - 1) * scale
        self.placed = (mid, scale)  # For what has to line up with the picture.
        s, w, h = self.samples, self.w, self.h
        deep = np.abs(self._middles @ toward).max() + self._radii.max() + 1
        part, coat = np.full((h * s, w * s), -1), np.full((h * s, w * s), -1)
        tone, depth, normal = np.zeros((h * s, w * s)), np.full((h * s, w * s), -1e9), np.zeros((h * s, w * s, 3))
        groove, glow = np.zeros((h * s, w * s), bool), np.zeros((h * s, w * s, max(1, len(self.lamps))))
        cell, strokes, stone = np.zeros((h * s, w * s)), np.zeros((h * s, w * s)), np.zeros((h * s, w * s))
        tile = 10
        for ty in range(0, h, tile):
            for tx in range(0, w, tile):
                at = np.s_[ty * s:min(h, ty + tile) * s, tx * s:min(w, tx + tile) * s]
                yy, xx = np.mgrid[at]
                x = ((xx.ravel() + 0.5) / s - w / 2) * scale + mid[0]
                y = ((yy.ravel() + 0.5) / s - h / 2) * scale + mid[1]
                start = x[:, None] * right + y[:, None] * down + toward * deep
                t, hit = self._march(start, -toward, 2 * deep, 0.05 * scale)
                if not hit.any():
                    continue
                on = (yy.ravel()[hit], xx.ravel()[hit])
                p = start[hit] - toward * t[hit, None]
                which = self._near(p, pad=0.5 * scale)
                each = which[self._field(p, which).argmin(0)]
                e = 0.18 * scale
                n = np.stack([self._field(p + e * a, which).min(0) - self._field(p - e * a, which).min(0) for a in np.eye(3)], 1)
                n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
                paint = np.full(len(p), -1)
                for i, (region, _, covers, _) in enumerate(self.coats):
                    if np.linalg.norm(region.reach[0] - p, axis=1).min() < region.reach[1]:
                        paint[(region.distance(p) < 0) & (each < covers)] = i
                lit, n, dug, stone[on] = self._light(p, n, each, paint, scale)
                # Rounded so that no computer's last decimal tips a pixel into another tone.
                part[on], coat[on], tone[on], depth[on], normal[on], groove[on] = each, paint, lit.round(6), -t[hit], n, dug
                if self.facets or self.sinew:
                    own = np.concatenate([self.solids[i][0].own(p[each == i]) for i in np.unique(each)])
                    own = own[np.argsort(np.argsort(each, kind="stable"), kind="stable")]
                    body = np.array([any(self.solids[i][1] is MATERIALS[m] for m in BODIES) for i in range(len(self.solids))])[each]
                    if self.facets:
                        cell[on] = np.where(body, _cells(own / (scale * self.facets) / np.array([1, 1.7, 1]))[2], -1)
                    if self.sinew:  # Strokes a pixel or two wide that run with the muscle, so its tones meet in a ragged comb.
                        strokes[on] = body * (_noise(own / (scale * np.array([1.0, 9.0, 1.0])), 2.2, 7) - 0.5) * 2 * self.sinew
                for i, (spot, reach, _, strength) in enumerate(self.lamps):
                    way = spot - p
                    d = np.linalg.norm(way, axis=1)
                    glow[(*on, i)] = strength * np.clip(1 - d / reach, 0, 1) * np.clip(0.35 + (n * way).sum(1) / (d + 1e-9), 0, 1)
        if self.facets:
            seen = part >= 0
            _, group = np.unique(np.stack([part[seen], coat[seen], cell[seen]], 1), axis=0, return_inverse=True)
            group = group.ravel()
            flat = np.bincount(group, tone[seen]) / np.bincount(group) + (_hash(np.stack([np.arange(group.max() + 1)] * 3, 1), 4) - 0.5) * 0.06
            flat, own = flat[group], cell[seen] < 0
            tone[seen] = np.where(own, tone[seen], 0.25 * tone[seen] + 0.75 * flat)
        tone += strokes
        if self.haze and (part >= 0).any():
            seen = depth[part >= 0]
            near, far = np.percentile(seen, [98, 2])
            tone -= self.haze * np.clip((near - depth) / (near - far + 1e-9), 0, 1)
        if self.fall and (part >= 0).any():
            ys, xs = np.nonzero(part >= 0)
            far = 0.5 * (xs - xs.min()) / (np.ptp(xs) + 1) + 0.5 * (ys - ys.min()) / (np.ptp(ys) + 1)
            own_light = np.array([m[0].glow > 0 for m in (self._made_of(i, -1) for i in range(len(self.solids)))])
            tone[ys, xs] += np.where(own_light[part[ys, xs]], 0, self.fall * (0.45 - far))
        return self._pixels(part, coat, tone, depth, normal, groove, glow, stone, scale)

    def _made_of(self, part, coat):
        """The material and tone shift of a part, or of the paint on it."""
        if coat >= 0 and self.coats[coat][1] is None:  # Carved: the part's own material, in shade.
            return self.solids[part][1], self.solids[part][3] + self.coats[coat][3]
        if coat >= 0:
            return self.coats[coat][1], self.coats[coat][3]
        return self.solids[part][1], self.solids[part][3]

    def _skinned(self, p, n, part, scale):
        """The normals with each part's skin on it, what of it is groove, its shade, and which stone of a wall it's in."""
        n, dug, shade, stone = n.copy(), np.zeros(len(p), bool), np.zeros(len(p)), np.zeros(len(p))
        for i in np.unique(part):
            shape, _, _, _, skin = self.solids[i]
            if skin is None:
                continue
            at = np.nonzero(part == i)[0]
            high, dug[at], shade[at], *which = skin(shape.own(p[at]))
            if which:
                stone[at] = which[0]
                continue
            e = 0.35 * scale
            slope = np.stack([(skin(shape.own(p[at] + e * a))[0] - high) / e for a in np.eye(3)], 1)
            slope -= (slope * n[at]).sum(1)[:, None] * n[at]
            n[at] -= np.clip(slope, -1.5, 1.5)
            n[at] /= np.linalg.norm(n[at], axis=1)[:, None] + 1e-9
        return n, dug, shade, stone

    def _light(self, p, flat, part, coat, scale):
        right, down, toward = self._camera()
        # A body is lit steeply from above, so its lights sit on top of each mass and not in its middle, like a balloon's.
        aim = LIGHT * (1 - self.flesh) + np.array([-0.5, -0.86, 0.16]) * self.flesh
        light = aim[0] * right + aim[1] * down + aim[2] * toward
        light /= np.linalg.norm(light)
        half = light + toward
        half /= np.linalg.norm(half)
        n, dug, shade, stone = self._skinned(p, flat, part, scale)
        facing = n @ light
        tone = 0.31 + 0.53 * facing + shade
        # Corners and folds are darker, and what stands in the light throws a shadow.
        size = max(1.0, max(self.w, self.h) / 64)
        for r in (1.0 * size, 2.2 * size):
            q = p + flat * r * scale
            which = self._near(q, pad=r * scale)
            if len(which):
                tone -= 0.13 * np.clip(1 - self._field(q, which).min(0) / (r * scale), 0, 1)
        shaded = self._march(p + flat * 0.6 * scale, light, 14 * size * scale, 0.05 * scale)[1] & (flat @ light > 0)
        tone -= np.where(shaded, 0.2, 0)
        if self.flesh:  # Wide, soft shade where masses meet, then everything pushed apart: dark bodies, small lights.
            r = 5.5 * size * scale
            q = p + flat * r
            which = self._near(q, pad=r)
            if len(which):
                tone -= self.flesh * 0.24 * np.clip(1 - self._field(q, which).min(0) / r, 0, 1)
            tone = 0.5 + (tone - 0.5) * (1 + 0.34 * self.flesh) - 0.09 * self.flesh
            tone = np.where(tone < 0.36, 0.36 - (0.36 - tone) * (1 - 0.5 * self.flesh), tone)  # Its shade stays a color, not ink.
        glint = np.clip(n @ half, 0, 1)
        away = n @ (-light * 0.6 + toward * 0.2 + right * 0.3)
        for key in {*zip(part.tolist(), coat.tolist())}:
            m, shift = self._made_of(*key)
            at = (part == key[0]) & (coat == key[1])
            own = self.solids[key[0]][0].own(p[at]) / scale
            if m.glow:  # Fire is hottest in its middle, where it faces you.
                tone[at] = 0.1 + 0.72 * np.clip(flat[at] @ toward, 0, 1) ** 2 + shade[at]
            if m.metal:  # Metal throws back a little light from below.
                tone[at] += m.metal * 0.34 * np.clip(away[at], 0, 1) ** 2 + m.metal * 0.12 * np.sign(facing[at]) * np.abs(facing[at])
            if m.gloss:
                tone[at] += m.gloss * 0.9 * glint[at] ** 26
            if m.grain:
                q = own * np.where(np.isin(np.arange(3), self.lying.get(key[0], [1 if m.along == "y" else 0])), 0.13, 1)
                tone[at] += m.grain * 0.34 * (_noise(q, 1.5) - 0.5)
            if m.wear:
                worn = own / np.where(np.isin(np.arange(3), self.lying.get(key[0], [1 if m.along == "y" else 0])), m.streak, 1)
                lumps = _noise(worn, 3.0 if m.streak == 1 else 1.8, 3)
                tone[at] += m.wear * self.stains * (0.35 * (lumps < 0.26) - 0.5 * (lumps > 0.74))
            tone[at] += shift
        return tone, n, dug, stone

    def _pixels(self, part, coat, tone, depth, normal, groove, glow, stone, scale):
        s, w, h = self.samples, self.w, self.h
        def blocks(a):
            return a.reshape(h, s, w, s, -1).swapaxes(1, 2).reshape(h, w, s * s, -1)
        part, coat, tone, depth, groove, stone = (blocks(a)[..., 0] for a in (part, coat, tone, depth, groove, stone))
        normal, glow = blocks(normal), blocks(glow)
        P, C = np.full((h, w), -1), np.full((h, w), -1)
        T, D, N = np.zeros((h, w)), np.full((h, w), -1e9), np.zeros((h, w, 3))
        G, L, B = np.zeros((h, w), bool), np.zeros((h, w, glow.shape[-1])), np.zeros((h, w))
        for y, x in np.argwhere((part >= 0).sum(2) * 2 >= s * s):
            keys = [k for k in zip(part[y, x].tolist(), coat[y, x].tolist()) if k[0] >= 0]
            top = max(sorted(set(keys)), key=keys.count)
            at = (part[y, x] == top[0]) & (coat[y, x] == top[1])
            P[y, x], C[y, x] = top
            T[y, x], D[y, x], N[y, x] = tone[y, x, at].mean(), np.median(depth[y, x, at]), normal[y, x, at].mean(0)
            G[y, x], L[y, x] = groove[y, x, at].mean() > 0.42, glow[y, x, at].mean(0)
            names, times = np.unique(stone[y, x, at], return_counts=True)
            B[y, x] = names[times.argmax()]
        level = np.zeros((h, w), int)
        for y, x in np.argwhere(P >= 0):
            level[y, x] = np.searchsorted(self._made_of(P[y, x], C[y, x])[0].cuts, T[y, x])
        level = self._tidy(P, C, level)
        if self.flesh:
            level = self._flattened(P, C, level)
        level = self._edges(P, C, level, D, N, scale)
        level[G & (P >= 0)] = np.minimum(level[G & (P >= 0)], 0)
        level = self._jointed(P, C, B, level)
        if self.nicks:
            level = self._chipped(P, C, self._nicked(P, C, level))
        level = self._carved(P, C, level)
        img = Image.new("RGBA", (w, h))
        rim = self._rimmed(P, C, level, D, N, scale)
        for y, x in np.argwhere(P >= 0):
            if rim[y, x]:
                img.putpixel((x, y), (*(int(v) for v in self.rim_light[0]), 255))
                continue
            tones = self._made_of(P[y, x], C[y, x])[0].tones
            step = self.dots.get((x, y), 0)
            n = level[y, x] + (step if isinstance(step, int) else 0)
            c = np.array(tones[int(np.clip(n, 0, len(tones) - 1))], float) if n >= 0 else np.array(OUTLINE, float)
            if n == 0 and self.fall and not self._made_of(P[y, x], C[y, x])[0].glow:
                c = c * 0.45 + np.array(SHADE) * 0.55
            lit = [] if self._made_of(P[y, x], C[y, x])[0].glow else self.lamps  # Fire isn't lit by fire.
            for i, (_, _, color, _) in enumerate(lit):  # In three steps, so it stays pixel art; four from what's hot.
                hot = color.ndim > 1
                step = np.searchsorted(HEAT if hot else [0.16, 0.34, 0.56], L[y, x, i])
                if hot:
                    color = color[max(step - 1, 0)]
                mix = ((0, 0.24, 0.42, 0.6, 0.78)[step] if hot else step * 0.17) * (1 if level[y, x] > 0 or not B[y, x] else 0.3)  # Little gets into a joint.
                c = 255 - (255 - c * (1 - mix * 0.35)) * (1 - color / 255 * mix)
            img.putpixel((x, y), (*(int(v) for v in np.clip(c, 0, 255)), 255))
        if self.growth:
            self._overgrown(img, P, C, N)
        if self.outline:
            self._outline(img, P)
        for at, rows, inks, shade in self.stamps:
            x, y = self.pixel(*at)
            drawn = {(x - len(row) // 2 + i, y + j): MATERIALS[inks[c][0]].tones[inks[c][1]] for j, row in enumerate(rows) for i, c in enumerate(row) if c in inks}
            for a, b in drawn if shade else ():
                for i, j in ((a - 1, b), (a + 1, b), (a, b + 1)):
                    if (i, j) not in drawn and 0 <= i < w and 0 <= j < h:
                        img.putpixel((i, j), (*OUTLINE, 255))
            for (i, j), color in drawn.items():
                img.putpixel((i, j), (*(int(v) for v in color), 255))
        for (x, y), what in self.dots.items():
            if what is None or isinstance(what, str):
                img.putpixel((x, y), (0, 0, 0, 0) if what is None else (*(int(what[i:i + 2], 16) for i in (1, 3, 5)), 255))
        return img

    def _carved(self, P, C, level):
        """A cut is ink, or ink along its upper left wall and a little lighter on its floor, and its lower right lip catches the light."""
        h, w = level.shape
        cut = np.isin(C, [i for i, c in enumerate(self.coats) if c[1] is None]) & (P >= 0)
        floor = np.isin(C, [i for i, c in enumerate(self.coats) if c[1] is None and c[3] > -0.3])
        cut, out = np.pad(cut, 1), level.copy()
        for y, x in np.argwhere(P >= 0):
            up, left = cut[y, x + 1], cut[y + 1, x]
            if cut[y + 1, x + 1]:
                out[y, x] = 1 if floor[y, x] and up and left else 0
            elif (up or left) and level[y, x] > 0:
                out[y, x] = min(max(level[y, x] + 1, 3), len(self._made_of(P[y, x], C[y, x])[0].tones) - 1)
        return out

    def _jointed(self, P, C, B, level):
        """The joints of a wall: one dark pixel wherever a stone gives way to the next, right of it or below, and light along the top of each stone."""
        h, w = level.shape
        joint, out = np.zeros((h, w), bool), level.copy()
        for y, x in np.argwhere((P >= 0) & (B != 0) & (C < 0)):
            joint[y, x] = any(j < h and i < w and P[j, i] == P[y, x] and C[j, i] < 0 and B[j, i] != B[y, x] for j, i in ((y, x + 1), (y + 1, x)))
        for y, x in np.argwhere(joint):
            out[y, x] = min(level[y, x], 0)
        for y, x in np.argwhere((P >= 0) & (B != 0) & (C < 0) & ~joint):
            if y and joint[y - 1, x] and y + 1 < h and not joint[y + 1, x] and P[y + 1, x] == P[y, x]:
                out[y, x] = min(level[y, x] + 1, len(self.solids[P[y, x]][1].tones) - 1)
        return out

    def _lengthwise(self, P):
        """Which way on the picture each part's own up and down runs: the grain of wood."""
        right, down, _ = self._camera()
        out = {}
        for i in np.unique(P[P >= 0]):
            c, own = self._middles[i], self.solids[i][0].own
            run = np.array([(own((c + a)[None]) - own((c - a)[None]))[0, self.lying.get(i, [1])[0]] for a in (right, down)])
            step = np.round(run / (np.abs(run).max() + 1e-9)).astype(int) if np.abs(run).max() > 0 else np.array([0, 1])
            out[i] = (int(step[0]), int(step[1])) if step.any() else (0, 1)
        return out

    def _chipped(self, P, C, level):
        """Edges that have seen use: notches of ink cut in from the outline, and ends of wood split along the grain. The outline itself stays."""
        h, w = level.shape
        out, taken, lengthwise = level.copy(), np.zeros((h, w), bool), self._lengthwise(P)
        solid = np.pad(P >= 0, 1)
        room = {i: self.solids[i][1].chips * (P == i).sum() / 85 for i in lengthwise}
        spots = np.argwhere(P >= 0)
        luck = _hash(np.stack([spots[:, 1], spots[:, 0], P[P >= 0]], 1).astype(np.int64), 29)
        for y, x in spots[np.argsort(luck, kind="stable")]:
            i = P[y, x]
            if room[i] < 1 or taken[max(0, y - 4):y + 5, max(0, x - 4):x + 5].any() or C[y, x] >= 0:
                continue
            roll = int(_hash(np.array([[x, y, 7]]), 31)[0] * 997)
            for dx, dy in ((0, 1), (-1, 0), (1, 0), (0, -1)):  # Inward from the outline: the lit upper edges first, where it shows.
                if solid[y + 1 - dy, x + 1 - dx]:
                    continue
                along = abs(dx * lengthwise[i][0] + dy * lengthwise[i][1])
                cut = [(y + dy * k, x + dx * k) for k in range(2 + roll % 2 if along and self.solids[i][1].along else 1 + roll % 3 // 2 + (dy == 1))]
                beside = [(y + k * dx, x + k * dy) for k in (-2, -1, 1, 2)]  # Not on a corner, where it would shave off a sliver.
                if all(0 <= b < h and 0 <= a < w and P[b, a] == i for b, a in cut + beside + [(cut[-1][0] + 2 * dy, cut[-1][1] + 2 * dx)]):
                    room[i] -= 1
                    for b, a in cut:
                        out[b, a], taken[b, a] = -1, True
                    break
        return out

    def _nicked(self, P, C, level):
        """What use has done to it, as a hand would put it: a few nicks and scratches, each a short dark stroke with light on its lower lip, well apart
        from each other. Speckle spread evenly over everything looks like a filter."""
        h, w = level.shape
        out, taken = level.copy(), np.zeros((h, w), bool)
        lengthwise = self._lengthwise(P)
        room = {i: (P == i).sum() / 70 for i in lengthwise}  # A handle or a rim is too small to carry any.
        spots = np.argwhere(P >= 0)
        luck = _hash(np.stack([spots[:, 1], spots[:, 0], P[P >= 0]], 1).astype(np.int64), 17)
        for y, x in spots[np.argsort(luck, kind="stable")]:
            m, key, roll = self._made_of(P[y, x], C[y, x])[0], (P[y, x], C[y, x]), int(_hash(np.array([[x, y, 3]]), 23)[0] * 997)
            if not m.wear or m.glow or room[P[y, x]] < 1:
                continue
            way = lengthwise[P[y, x]] if m.along == "y" else [(1, 1), (1, -1), (1, 1), (1, 0)][roll % 4]
            stroke = [(y + way[1] * i, x + way[0] * i) for i in range(2 + roll % 2 + (m.along == "y"))]
            lip = [(j + (way[0] != 0), i + (way[0] == 0)) for j, i in stroke[:-1]]
            apart = round(1.6 * (1 + m.wear ** -0.5))
            if any(not (0 <= j < h and 0 <= i < w) or (P[j, i], C[j, i]) != key or level[j, i] < 1 for j, i in stroke + lip):
                continue
            if taken[max(0, y - apart):y + apart + 1, max(0, x - apart):x + apart + 1].any():
                continue
            room[P[y, x]] -= 1
            for j, i in stroke:
                out[j, i] = level[j, i] - (2 if level[j, i] > 2 else 1)
                taken[j, i] = True
            for j, i in lip:
                if (j, i) not in stroke:
                    out[j, i] = min(level[j, i] + 1, len(m.tones) - 2)
        return out

    def _flattened(self, P, C, level):
        """Big flat patches with clean edges, as if laid down by hand, where a sculpture would shade off step by step: every
        pixel takes the tone most of the pixels round it have, and a tone that is only a thin band between two others goes."""
        h, w = level.shape
        key = np.pad(P * 1000 + C, 1, constant_values=-9999)
        for _ in range(1 if self.sinew else 3):
            old = np.pad(level, 1)
            votes = np.zeros((level.max() + 1, h, w))
            for j in (-1, 0, 1):
                for i in (-1, 0, 1):
                    a, k = old[1 + j:h + 1 + j, 1 + i:w + 1 + i], key[1 + j:h + 1 + j, 1 + i:w + 1 + i]
                    same = k == key[1:-1, 1:-1]
                    for n in range(len(votes)):
                        votes[n] += same * (a == n) * (1.0 + 0.6 * (i == 0 and j == 0))
            level = np.where(P >= 0, votes.argmax(0), level)
        return level

    def _tidy(self, P, C, level):
        """No lone pixels: one unlike all its neighbors of the same part takes their tone, unless it's a glint."""
        h, w = level.shape
        out = level.copy()
        for y, x in np.argwhere(P >= 0):
            near = [level[j, i] for j, i in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1))
                if 0 <= j < h and 0 <= i < w and P[j, i] == P[y, x] and C[j, i] == C[y, x]]
            if len(near) >= 3 and level[y, x] not in near and level[y, x] < len(self._made_of(P[y, x], C[y, x])[0].tones) - 2:
                out[y, x] = max(sorted(set(near)), key=near.count)
        return out

    def _edges(self, P, C, level, D, N, scale):
        """Dark seams behind overlapping parts, and light along the corners that catch it."""
        h, w = level.shape
        out = level.copy()
        light = LIGHT / np.linalg.norm(LIGHT)
        axes = np.stack(self._camera())
        size = max(1.0, max(w, h) / 96)
        for y, x in np.argwhere(P >= 0):
            m = self._made_of(P[y, x], C[y, x])[0]
            for j, i in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if not (0 <= j < h and 0 <= i < w) or P[j, i] < 0 or m.glow:
                    continue
                gap = (D[j, i] - D[y, x]) / scale
                if gap > 0.9 and P[j, i] != P[y, x] and self.solids[P[j, i]][2]:
                    out[y, x] = -1 if gap > 2.5 * size or self.sinew else 0
                    if gap > 2.5 * size:
                        break
                elif gap > 3.5 * size and P[j, i] == P[y, x]:
                    out[y, x] = 0
                elif self.flesh and P[j, i] != P[y, x] and abs(gap) <= 0.9 and N[y, x] @ N[j, i] < 0.9 and self.solids[P[j, i]][2] and self.solids[P[y, x]][2]:
                    a, b = axes @ N[y, x], axes @ N[j, i]
                    if (a[0] - b[0]) * (x - i) + (a[1] - b[1]) * (y - j) < 0 and (a @ light < b @ light or out[j, i] >= 0 and a @ light == b @ light):
                        out[y, x] = -1 if N[y, x] @ N[j, i] < 0.72 or self.sinew else 0
                elif out[y, x] == level[y, x] and P[j, i] == P[y, x] and N[y, x] @ N[j, i] < 0.8 and abs(gap) < 2:
                    a, b = axes @ N[y, x], axes @ N[j, i]
                    ridge = (a[0] - b[0]) * (x - i) + (a[1] - b[1]) * (y - j) > 0
                    if ridge and a @ light > b @ light:
                        out[y, x] = min(level[y, x] + 1, len(m.tones) - 1)
                    elif not ridge and a @ light < b @ light:
                        out[y, x] = max(level[y, x] - 1, 0)
        return out

    def _rimmed(self, P, C, level, D, N, scale):
        """Where the rim light falls: the last pixels of a mass before what's under or right of it."""
        h, w = P.shape
        out = np.zeros((h, w), bool)
        if self.rim_light is None:
            return out
        axes, way = np.stack(self._camera()), np.array([0.5, 0.86])
        for y, x in np.argwhere((P >= 0) & (level >= 0)):
            m = self._made_of(P[y, x], C[y, x])[0]
            if m.glow or self.rim_light[1] and m not in self.rim_light[1] or (axes @ N[y, x])[:2] @ way < 0.62:
                continue
            for j, i in ((y + 1, x), (y, x + 1)):
                if 0 <= j < h and 0 <= i < w and P[j, i] >= 0 and P[j, i] != P[y, x] and (D[y, x] - D[j, i]) / scale > 1.2:
                    out[y, x] = True
        full = np.pad(out, 1)  # Broken lines, no dots.
        near = sum(full[1 + j:h + 1 + j, 1 + i:w + 1 + i].astype(int) for j in (-1, 0, 1) for i in (-1, 0, 1)) - out
        return out & (near > 0)

    def _overgrown(self, img, P, C, N):
        much, seed, on, moss = self.growth
        h, w = P.shape
        up = N @ -self._camera()[1]
        for y, x in np.argwhere(P >= 0):
            if self.solids[P[y, x]][1] is not on or y and P[y - 1, x] == P[y, x] and up[y - 1, x] - up[y, x] < 0.35:
                continue  # Only where a top begins, or turns down into a side.
            thick = _noise(np.array([[x, P[y, x] * 40.0, 0.0]]), 7.0, seed + 11)[0] - (1 - much)
            if thick < 0 or up[max(0, y - 1):y + 2, x].max() < 0.1:
                continue
            long = 1 + int(thick * 9 + 1.6 * _hash(np.array([[x, y, seed]]), 41)[0])
            for k in range(long):
                if y + k >= h or P[y + k, x] != P[y, x]:
                    break
                step = 1 if k == long - 1 and long > 1 else 4 if k == 0 and _hash(np.array([[x, y, seed]]), 43)[0] < 0.6 else 3 if k < 2 else 2
                img.putpixel((x, y + k), (*(int(v) for v in moss.tones[step]), 255))

    def _outline(self, img, P):
        h, w = P.shape
        full = np.pad(P >= 0, 1)
        near = np.max([full[1 + j:h + 1 + j, 1 + i:w + 1 + i] for j in (-1, 0, 1) for i in (-1, 0, 1)], 0)  # Corners too: a heavy line.
        for y, x in np.argwhere(near & (P < 0)):
            img.putpixel((x, y), (*OUTLINE, 255))


if __name__ == "__main__":
    import forge_tools
    forge_tools.main(sys.argv[1:])
