"""The forge: draws pixel art in the game's look from shapes described in code. Free, offline, no PixelLab.

A piece is sculpted from simple solids (balls, boxes, turned and cut-out shapes), each of a material. The forge lights it
from the upper left, turns the light into the few hard tones of each material, darkens the seams between parts and
puts the dark outline round it: the rules the rest of the art follows (docs/ART_DIRECTION.md, "The forge").

    python3 tools/art/forge.py [NAME ...]               draws pieces into tools/art/forged/ (no name: all of them)
    python3 tools/art/forge.py --show OUT [NAME ...]    the pieces large, every frame of those that move
    python3 tools/art/forge.py --board OUT [NAME ...]   the pieces shuffled in with library art, large and at phone size
    python3 tools/art/forge.py --check [NAME ...]       measures the pieces, or any .png given, against the library
    python3 tools/art/forge.py --materials OUT          every material, on a ball and a box; prints their names in order

The pieces are in forge_pieces.py. Needs numpy as well as Pillow.

Space is measured in anything you like (a piece is scaled to fill its frame): x to the right, y DOWN, z toward the viewer.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = HERE / "forged"
OUTLINE = (6, 5, 9)
LIGHT = np.array([-0.52, -0.66, 0.54])  # Toward the light: the upper left, a little in front.
SAMPLES = 4  # Rays per pixel, each way. A pixel takes the part most of its rays hit, so edges stay hard.


# --- Materials ------------------------------------------------------------------------------------------------------

# Tones from the deepest shade to the glint, read off the library's own pieces. Shades lean cold or red, lights lean
# warm, as there; the last tone is only for glints. `cuts` are the brightnesses (0..1) where one tone gives way to the next.
class Material:
    def __init__(self, tones, gloss=0.0, metal=0.0, glow=0.0, grain=0.0, along=None, wear=0.0, cuts=None):
        self.tones = [tuple(int(t[i:i + 2], 16) for i in (1, 3, 5)) for t in tones.split()]
        self.gloss, self.metal, self.glow, self.grain, self.along, self.wear = gloss, metal, glow, grain, along, wear
        n, top = len(self.tones) - 1, 0.92 if gloss >= 0.5 else 0.76
        self.cuts = cuts or [0.2 + (top - 0.2) * i / (n - 1) for i in range(n)]


MATERIALS = {
    "iron": Material("#1b1920 #34323b #545357 #7b8086 #a6abb0 #d2d5d9 #ffffff", gloss=0.6, metal=0.5, wear=0.3),
    "dark_iron": Material("#0f0e14 #1f1e27 #33343f #4a4e5a #6d7480 #a3adba", gloss=0.4, metal=0.5, wear=0.35),
    "steel": Material("#1c2230 #3a4458 #62708a #93a3b8 #c3d0de #eaf1f8 #ffffff", gloss=0.7, metal=0.6, wear=0.22),
    "gold": Material("#3a1a05 #7a3d06 #b06a10 #e09c1c #f5cc3c #fbe98a #fffbe0", gloss=0.6, metal=0.4, wear=0.15),
    "old_gold": Material("#1e0f06 #452708 #75480f #a5721f #cf9c3a #efd07c", gloss=0.35, metal=0.45, wear=0.35),
    "bronze": Material("#2a0f08 #5a2410 #8c421a #bd6a2a #df9a4c #f7d49a", gloss=0.5, metal=0.5, wear=0.3),
    "leather": Material("#1e0c08 #3f1a0d #62311b #86502f #a87650", wear=0.4),
    "wood": Material("#1f0e0a #44251a #68402a #8a5b36 #b07f4c", grain=0.9, along="y", wear=0.3),
    "pale_wood": Material("#3a1d10 #6f3b1e #a06a34 #c79452 #e6c280", grain=0.8, along="y", wear=0.25),
    "bone": Material("#33231f #6b5646 #9c8568 #ccb890 #ebdfba #fffbe8", gloss=0.15, wear=0.3),
    "paper": Material("#5e3218 #a06f35 #cea155 #edd891 #fbf0c4"),
    "stone": Material("#1d1a22 #37333f #55525c #787680 #9d9ca2", wear=0.5),
    "red": Material("#2c060d #5e0f18 #8c1a1f #bb2220 #e2321f #f47a66 #ffffff", gloss=0.7),
    "blood": Material("#30050b #6a0c12 #a01418 #d2241e #f2604a", gloss=0.5),
    "cloth_red": Material("#26070d #4a0f18 #701a22 #96282c #b8443c"),
    "cloth_blue": Material("#0f1530 #1c2a58 #2c4684 #4569ae #7398d2"),
    "ice": Material("#04303f #01617b #148da5 #32bdd8 #6fe9fb #c9f6fc #ffffff", gloss=0.9),
    "sapphire": Material("#0c1a44 #1b3a86 #2c64c4 #4a94ea #92c8ff #ffffff", gloss=0.9),
    "violet": Material("#1f0a38 #42186a #69309c #9450cc #bb84ec #e6c8ff #ffffff", gloss=0.8),
    "emerald": Material("#06240f #12481c #23702a #3f9c3c #7cc862 #ccf0a4 #ffffff", gloss=0.7),
    "leaf": Material("#0c2414 #1c4220 #33682c #569038 #8ab850 #c4dc84"),
    "ember": Material("#7a1606 #b8300a #e8620e #fa9a1e #fdd548 #fff6c0", glow=1.0),
    "blue_fire": Material("#123a86 #1f66c8 #35a0ee #74d6fc #c8f6ff #ffffff", glow=1.0),
    "sand": Material("#7a4a14 #a87020 #d29a34 #ecc45c #fae69a"),
    "white": Material("#4c4a60 #8683a0 #b9b8cc #e2e2ec #ffffff"),
    "black": Material("#060509 #0d0c12 #17161f #262633 #474a5c", gloss=0.5),
}


# --- Shapes ---------------------------------------------------------------------------------------------------------

def _len(*parts):
    return np.sqrt(sum(p * p for p in parts))


class Shape:
    """A solid, as its distance function: points (N, 3) -> how far each is from the surface, negative inside."""

    def __init__(self, distance, own=lambda p: p):
        self.distance = distance
        self.own = own  # Where a point is on the shape before it was moved, so grain and wear move with it.

    def moved(self, back, grow=1.0):
        return Shape(lambda p: self.distance(back(p)) * grow, lambda p: self.own(back(p)))

    def at(self, x=0, y=0, z=0):
        return self.moved(lambda p: p - np.array([x, y, z], float))

    def turn(self, z=0, x=0, y=0):
        """Turned in degrees: `z` clockwise on the picture, `x` its top away from the viewer, `y` its right side away."""
        a, b, c = np.radians([z, x, y])
        rz = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
        ry = np.array([[np.cos(c), 0, np.sin(c)], [0, 1, 0], [-np.sin(c), 0, np.cos(c)]])
        m = rz @ rx @ ry
        return self.moved(lambda p: p @ m)

    def size(self, x=1, y=None, z=None):
        """Stretched, evenly with one number."""
        s = np.array([x, x if y is None else y, x if z is None else z], float)
        return self.moved(lambda p: p / s, np.abs(s).min())

    def mirror(self):
        """And the same again on the other side of x = 0."""
        return Shape(lambda p: np.minimum(self.distance(p), self.distance(p * [-1, 1, 1])), self.own)

    def round(self, r):
        return Shape(lambda p: self.distance(p) - r, self.own)

    def shell(self, t):
        """Hollowed out to a skin `t` thick on either side."""
        return Shape(lambda p: np.abs(self.distance(p)) - t, self.own)

    def bend(self, k):
        """Bent sideways as it goes up, like a horn: `k` is about 1 / the radius."""
        return Shape(lambda p: self.distance(np.stack([p[:, 0] - k * p[:, 1] ** 2 / 2, p[:, 1], p[:, 2]], 1)) * 0.7)

    def __or__(self, other):
        return Shape(lambda p: np.minimum(self.distance(p), other.distance(p)), self.own)

    def __and__(self, other):
        return Shape(lambda p: np.maximum(self.distance(p), other.distance(p)), self.own)

    def __sub__(self, other):
        return Shape(lambda p: np.maximum(self.distance(p), -other.distance(p)), self.own)

    def melt(self, other, k=2.0):
        """Joined with a soft seam `k` wide, like clay."""
        def f(p):
            a, b = self.distance(p), other.distance(p)
            h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
            return b * (1 - h) + a * h - k * h * (1 - h)
        return Shape(f, self.own)


def ball(r, ry=None, rz=None):
    s = Shape(lambda p: _len(p[:, 0], p[:, 1], p[:, 2]) - 1)
    return s.size(r, ry or r, rz or r)


def box(w, h, d, r=0.0):
    half = np.array([w, h, d]) / 2 - r
    def f(p):
        q = np.abs(p) - half
        return _len(*np.maximum(q, 0).T) + np.minimum(q.max(1), 0) - r
    return Shape(f)


def rod(a, b, r, r2=None):
    """A round bar from a to b, `r` thick at a and `r2` at b."""
    a, b = (np.array([*q, 0, 0][:3], float) for q in (a, b))
    r2 = r if r2 is None else r2
    def f(p):
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        return _len(*(p - a - t[:, None] * (b - a)).T) - (r + (r2 - r) * t)
    return Shape(f)


def tube(points, r, r2=None, steps=14):
    """A rod along a smooth curve through the points, tapering from `r` to `r2`."""
    q = np.array([[*a, 0][:3] for a in points], float)
    pad = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]])
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    line = np.vstack([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
        for a, b, c, d in zip(pad, pad[1:], pad[2:], pad[3:])] + [q[-1:]])
    r2 = r if r2 is None else r2
    n = len(line) - 1
    rods = [rod(line[i], line[i + 1], r + (r2 - r) * i / n, r + (r2 - r) * (i + 1) / n) for i in range(n)]
    return Shape(lambda p: np.min([s.distance(p) for s in rods], 0))


def ring(big, small, flat=1.0):
    """A ring facing the viewer; `flat` below 1 makes it a thinner band seen from the front."""
    return Shape(lambda p: (_len(_len(p[:, 0], p[:, 1]) - big, p[:, 2] * flat) - small) * min(1, 1 / flat))


def _polygon(points):
    q = np.array(points, float)
    e = np.roll(q, -1, 0) - q
    def f(x, y):
        best, inside = np.full(x.shape, np.inf), np.zeros(x.shape, bool)
        for (ax, ay), (ex, ey) in zip(q, e):
            wx, wy = x - ax, y - ay
            t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey + 1e-9), 0, 1)
            best = np.minimum(best, _len(wx - ex * t, wy - ey * t))
            if ey:
                inside ^= ((ay > y) != (ay + ey > y)) & (wx < ex * wy / ey)
        return np.where(inside, -best, best)
    return f


def smooth(points, steps=8):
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
    return Shape(f)


def turned(profile):
    """A shape turned on a lathe about the upright axis, from its right-hand outline: [(radius, y), ...] top to bottom."""
    q = [(r, y) for r, y in profile]
    outline = _polygon([(0, q[0][1])] + q + [(0, q[-1][1])] + [(-1, q[-1][1]), (-1, q[0][1])])
    return Shape(lambda p: outline(_len(p[:, 0], p[:, 2]), p[:, 1]))


def cone(r, h, r2=0.0):
    """Standing on its base, its tip (or `r2` wide top) at y = -h."""
    return turned([(r2, -h), (r, 0)])


def gem(r, h, sides=6, crown=0.35):
    """A cut stone standing on its point: flat faces, a table on top."""
    turns = np.arange(sides) * 2 * np.pi / sides + np.pi / sides
    def f(p):
        around = np.max([p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a) for a in turns], 0)
        low = (around * h * (1 - crown) + p[:, 1] * r - r * h * (1 - crown)) / _len(h * (1 - crown), r)
        up = (around * h * crown - p[:, 1] * r * 0.5 - r * h * crown) / _len(h * crown, r * 0.5)
        return np.max([low, up, -p[:, 1] - h * crown], 0)
    return Shape(f)


def shard(r, h, sides=5):
    """A crystal: a prism with a pointed end, standing on y = 0."""
    turns = np.arange(sides) * 2 * np.pi / sides + 0.35
    def f(p):
        around = np.max([p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a) for a in turns], 0)
        return np.max([around - r, p[:, 1], (around * h * 0.4 - (p[:, 1] + h) * r) / _len(h * 0.4, r)], 0)
    return Shape(f)


# --- Drawing --------------------------------------------------------------------------------------------------------

def _noise(p, scale, seed=0):
    """Smooth lumps of 0..1, the same every time."""
    q = p / scale + 31.7 + seed * 7.3
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    total = np.zeros(len(p))
    for c in np.ndindex(2, 2, 2):
        k = i + c
        h = (k[:, 0] * 374761393 + k[:, 1] * 668265263 + k[:, 2] * 1274126177 + seed * 9176) & 0x7FFFFFFF
        h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF
        total += (h / 0x7FFFFFFF) * np.prod(np.where(np.array(c), f, 1 - f), 1)
    return total


class Piece:
    """What gets drawn: solids of a material, paint on them, and dots set by hand.

    size: the frame, a number or (w, h). fit: how much of it to fill (the outline comes on top). pitch, yaw: how far
    the camera looks down and from the right. ground: stands on the frame's bottom edge instead of in the middle.
    kind: the library art it belongs with, for --board and --check (LIBRARY). spot: (x, y, units per pixel) holds the
    camera there instead of fitting the piece to its frame; one that moves needs it, or it would grow and shrink."""

    def __init__(self, size=32, fit=None, pitch=0, yaw=0, ground=False, kind="icons", spot=None):
        self.w, self.h = (size, size) if isinstance(size, int) else size
        self.fit = fit or min(self.w, self.h) - 2
        self.pitch, self.yaw, self.ground, self.kind, self.spot = pitch, yaw, ground, kind, spot
        self.solids, self.coats, self.dots = [], [], {}

    def add(self, shape, material, seam=True, tone=0.0):
        """`seam`: a dark line where it stands before another part. `tone` makes the whole part lighter or darker."""
        self.solids.append((shape, MATERIALS[material], seam, tone))
        return self

    def paint(self, region, material, tone=0.0):
        """What of the solids so far lies inside `region` is of another material: stripes, an iris, a stain."""
        self.coats.append((region, MATERIALS[material], len(self.solids), tone))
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

    def _field(self, p):
        return np.array([s.distance(p) for s, *_ in self.solids])

    def _march(self, start, way, far, floor=0.004):
        t, live = np.zeros(len(start)), np.ones(len(start), bool)
        hit = np.zeros(len(start), bool)
        for _ in range(140):
            idx = np.nonzero(live)[0]
            if not len(idx):
                break
            d = self._field(start[idx] + way * t[idx, None]).min(0)
            hit[idx[d < floor * far]] = True
            t[idx] += np.maximum(d, floor * far * 0.5) * 0.85
            live[idx] = (d >= floor * far) & (t[idx] < far)
        return t, hit

    def _bounds(self):
        """The piece's middle and size on the picture, by looking from far off and then closer."""
        right, down, toward = self._camera()
        mid, reach = np.zeros(2), 64.0
        for _ in range(3):
            g = np.linspace(-reach, reach, 72)
            x, y = (v.ravel() for v in np.meshgrid(g + mid[0], g + mid[1]))
            start = x[:, None] * right + y[:, None] * down + toward * 100
            hit = self._march(start, -toward, 200, 0.001)[1]
            lo, hi = np.array([x[hit].min(), y[hit].min()]), np.array([x[hit].max(), y[hit].max()])
            mid, reach = (lo + hi) / 2, max(hi - lo) / 2 * 1.08 + reach * 0.03
        return mid, hi - lo

    def draw(self):
        right, down, toward = self._camera()
        mid, extent = self._bounds() if self.spot is None else (np.array(self.spot[:2], float), None)
        scale = max(extent) / self.fit if self.spot is None else self.spot[2]  # Units per pixel.
        if self.ground and self.spot is None:
            mid[1] += extent[1] / 2 - (self.h / 2 - 1) * scale
        s, w, h = SAMPLES, self.w, self.h
        gx = ((np.arange(w * s) + 0.5) / s - w / 2) * scale + mid[0]
        gy = ((np.arange(h * s) + 0.5) / s - h / 2) * scale + mid[1]
        x, y = (v.ravel() for v in np.meshgrid(gx, gy))
        far = 4 * max(w, h) * scale
        start = x[:, None] * right + y[:, None] * down + toward * far / 2
        t, hit = self._march(start, -toward, far, 0.0004)
        n = len(x)
        part, coat = np.full(n, -1), np.full(n, -1)
        tone, depth, normal = np.zeros(n), np.full(n, -1e9), np.zeros((n, 3))
        idx = np.nonzero(hit)[0]
        p = start[idx] - toward * t[idx, None]
        part[idx] = self._field(p).argmin(0)
        depth[idx] = -t[idx]
        e = 0.18 * scale
        normal[idx] = np.stack([self._field(p + e * a).min(0) - self._field(p - e * a).min(0) for a in np.eye(3)], 1)
        normal[idx] /= np.linalg.norm(normal[idx], axis=1)[:, None] + 1e-9
        for i, (region, _, covers, _) in enumerate(self.coats):
            inside = (region.distance(p) < 0) & (part[idx] < covers)
            coat[idx[inside]] = i
        # Rounded so that no computer's last decimal tips a pixel into another tone.
        tone[idx] = self._light(p, normal[idx], part[idx], coat[idx], scale).round(6)
        return self._pixels(part, coat, tone, depth, normal, scale)

    def _made_of(self, part, coat):
        """The material and tone shift of a part, or of the paint on it."""
        if coat >= 0:
            return self.coats[coat][1], self.coats[coat][3]
        return self.solids[part][1], self.solids[part][3]

    def _light(self, p, n, part, coat, scale):
        right, down, toward = self._camera()
        light = LIGHT[0] * right + LIGHT[1] * down + LIGHT[2] * toward
        light /= np.linalg.norm(light)
        half = light + toward
        half /= np.linalg.norm(half)
        facing = n @ light
        tone = 0.31 + 0.53 * facing
        # Corners and folds are darker, and what stands in the light throws a shadow.
        near = sum(np.clip(1 - self._field(p + n * r * scale).min(0) / (r * scale), 0, 1) for r in (1.0, 2.2)) / 2
        shade = self._march(p + n * 0.6 * scale, light, 14 * scale, 0.002)[1] & (facing > 0)
        tone -= 0.26 * near + np.where(shade, 0.2, 0)
        glint = np.clip(n @ half, 0, 1)
        away = n @ (-light * 0.6 + toward * 0.2 + right * 0.3)
        for key in {*zip(part.tolist(), coat.tolist())}:
            m, shift = self._made_of(*key)
            at = (part == key[0]) & (coat == key[1])
            if m.glow:  # Fire is hottest in its middle, where it faces you.
                tone[at] = 0.1 + 0.72 * np.clip(n[at] @ toward, 0, 1) ** 2
            if m.metal:  # Metal throws back a little light from below.
                tone[at] += m.metal * 0.34 * np.clip(away[at], 0, 1) ** 2 + m.metal * 0.12 * np.sign(facing[at]) * np.abs(facing[at])
            if m.gloss:
                tone[at] += m.gloss * 0.9 * glint[at] ** 26
            if m.grain:
                q = self.solids[key[0]][0].own(p[at]) / scale * (np.array([1, 0.13, 1]) if m.along == "y" else np.array([0.13, 1, 1]))
                tone[at] += m.grain * 0.34 * (_noise(q, 1.5) - 0.5)
            if m.wear:
                q = self.solids[key[0]][0].own(p[at]) / scale
                lumps, pits = _noise(q, 2.1, 3), _noise(q, 0.9, 5)
                tone[at] -= m.wear * (0.6 * (lumps > 0.72) + 0.8 * (pits > 0.78))
                tone[at] += m.wear * 0.4 * (lumps < 0.24)
            tone[at] += shift
        return tone

    def _pixels(self, part, coat, tone, depth, normal, scale):
        s, w, h = SAMPLES, self.w, self.h
        def blocks(a):
            return a.reshape(h, s, w, s, -1).swapaxes(1, 2).reshape(h, w, s * s, -1)
        part, coat, tone, depth, normal = blocks(part)[..., 0], blocks(coat)[..., 0], blocks(tone)[..., 0], blocks(depth)[..., 0], blocks(normal)
        P, C = np.full((h, w), -1), np.full((h, w), -1)
        T, D, N = np.zeros((h, w)), np.full((h, w), -1e9), np.zeros((h, w, 3))
        for y, x in np.argwhere((part >= 0).sum(2) * 2 >= s * s):
            keys = [k for k in zip(part[y, x].tolist(), coat[y, x].tolist()) if k[0] >= 0]
            top = max(sorted(set(keys)), key=keys.count)
            at = (part[y, x] == top[0]) & (coat[y, x] == top[1])
            P[y, x], C[y, x] = top
            T[y, x], D[y, x], N[y, x] = tone[y, x, at].mean(), np.median(depth[y, x, at]), normal[y, x, at].mean(0)
        level = np.zeros((h, w), int)
        for y, x in np.argwhere(P >= 0):
            level[y, x] = np.searchsorted(self._made_of(P[y, x], C[y, x])[0].cuts, T[y, x])
        level = self._tidy(P, C, level)
        level = self._edges(P, C, level, D, N, scale)
        img = Image.new("RGBA", (w, h))
        for y, x in np.argwhere(P >= 0):
            tones = self._made_of(P[y, x], C[y, x])[0].tones
            step = self.dots.get((x, y), 0)
            img.putpixel((x, y), (*tones[int(np.clip(level[y, x] + (step if isinstance(step, int) else 0), 0, len(tones) - 1))], 255))
        self._outline(img, P)
        for (x, y), what in self.dots.items():
            if what is None or isinstance(what, str):
                img.putpixel((x, y), (0, 0, 0, 0) if what is None else (*(int(what[i:i + 2], 16) for i in (1, 3, 5)), 255))
        return img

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
        for y, x in np.argwhere(P >= 0):
            m = self._made_of(P[y, x], C[y, x])[0]
            for j, i in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if not (0 <= j < h and 0 <= i < w) or P[j, i] < 0 or m.glow:
                    continue
                behind = D[j, i] - D[y, x] > 0.9 * scale
                if behind and P[j, i] != P[y, x] and self.solids[P[j, i]][2]:
                    out[y, x] = 0
                    break
                if P[j, i] == P[y, x] and N[y, x] @ N[j, i] < 0.8 and abs(D[j, i] - D[y, x]) < 2 * scale:
                    a, b = axes @ N[y, x], axes @ N[j, i]
                    ridge = (a[0] - b[0]) * (x - i) + (a[1] - b[1]) * (y - j) > 0
                    if ridge and a @ light > b @ light:
                        out[y, x] = min(level[y, x] + 1, len(m.tones) - 1)
                    elif not ridge and a @ light < b @ light:
                        out[y, x] = max(level[y, x] - 1, 0)
        return out

    def _outline(self, img, P):
        h, w = P.shape
        full = np.pad(P >= 0, 1)
        near = np.max([full[1 + j:h + 1 + j, 1 + i:w + 1 + i] for j in (-1, 0, 1) for i in (-1, 0, 1)], 0)  # Corners too: a heavy line.
        for y, x in np.argwhere(near & (P < 0)):
            img.putpixel((x, y), (*OUTLINE, 255))


if __name__ == "__main__":
    import forge_tools
    forge_tools.main(sys.argv[1:])
