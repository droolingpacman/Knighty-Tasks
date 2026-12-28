"""The forge's kit for lands: skies, hills, peaks, cliffs, trees, walls and light, painted straight into a land's layers.

Everything is lit from the upper left like the rest of the forge's work, in the few hard tones of a `ramp`, and wraps round at the sides so a layer tiles.
Where tones meet they're broken up a little (`dith`), never netted all over. forge_lands.py is what uses it.
"""

import math
from functools import lru_cache

import numpy as np
from PIL import Image

from pixel import BAYER4

SCENE_W = 320  # A land's layers, in art pixels: they tile from left to right...
SKY_H = 137  # ...and the road starts at this row.
GROUND_H = 37
GROUND_TILE_W = 64

BAYER = (np.array(BAYER4) + 0.5) / 16 - 0.5  # -0.5..0.5
SOFT = 0.35  # How much of that breaks up the line between two tones. At 1 the dots spread and everything looks smeared.


def ramp(text, steps=0):
    """"#112233 #445566 ..." -> its colors, darkest first; `steps`: as many, evenly between them."""
    tones = np.array([[int(t[i:i + 2], 16) for i in (1, 3, 5)] for t in text.split()], float)
    if steps:
        at = np.linspace(0, len(tones) - 1, steps)
        tones = np.stack([np.interp(at, range(len(tones)), tones[:, k]) for k in range(3)], 1)
    return tones


def between(a, b, t):
    """The ramp or color `a`, moved `t` of the way to `b`: how far things are dimmed by the air before them."""
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


class Layer:
    def __init__(self, w=SCENE_W, h=SKY_H, seed=0):
        self.w, self.h, self.seed = w, h, seed
        self.c, self.a = np.zeros((h, w, 3)), np.zeros((h, w))
        self.y, self.x = np.mgrid[0:h, 0:w].astype(float)
        self.bayer = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] * SOFT
        self.rng = np.random.default_rng(seed)

    # --- Measuring

    def dx(self, cx):
        """How far each pixel is to the right of `cx`, the short way round."""
        return (self.x - cx + self.w / 2) % self.w - self.w / 2

    def noise(self, sx, sy, seed=0, octaves=1):
        """Soft noise, 0 to 1, in patches about `sx` by `sy` pixels, that tiles across."""
        out, total = 0, 0
        for o in range(octaves):
            nx, ny = max(1, round(self.w * 2 ** o / sx)), int(self.h * 2 ** o / sy) + 2
            grid = np.random.default_rng((self.seed, seed, o)).random((ny + 1, nx))
            fx, fy = self.x * nx / self.w, self.y * 2 ** o / sy
            ix, iy = fx.astype(int), fy.astype(int)
            tx, ty = fx - ix, fy - iy
            tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
            a, b = grid[iy, ix % nx], grid[iy, (ix + 1) % nx]
            c, d = grid[iy + 1, ix % nx], grid[iy + 1, (ix + 1) % nx]
            out = out + ((a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty) * 0.5 ** o
            total += 0.5 ** o
        return out / total

    def wave(self, scale, seed=0, octaves=2):
        """One number a column, 0 to 1: the line of a hill."""
        return self.noise(scale, 1e6, seed, octaves)[0]

    # --- Putting colors down

    def paint(self, mask, color, alpha=1.0):
        alpha = np.where(mask, alpha, 0.0)
        out = alpha + self.a * (1 - alpha)
        some = out > 0
        mixed = (np.asarray(color, float) * alpha[..., None] + self.c * (self.a * (1 - alpha))[..., None]) / np.where(some, out, 1)[..., None]
        self.c = np.where((alpha > 0)[..., None], mixed, self.c)
        self.a = out

    def tone(self, mask, v, tones, dith=0.45, alpha=1.0):
        """`v`, 0 dark to 1 light, in the tones of a ramp."""
        n = len(tones)
        self.paint(mask, tones[np.clip(np.floor(v * n + self.bayer * dith), 0, n - 1).astype(int)], alpha)

    def dot(self, x, y, color, alpha=1.0):
        x, y = int(round(x)) % self.w, int(round(y))
        if 0 <= y < self.h:
            self.c[y, x] = between(self.c[y, x], color, alpha) if self.a[y, x] else color
            self.a[y, x] = max(self.a[y, x], alpha)

    def line(self, a, b, color, alpha=1.0):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1))
        for i in range(n + 1):
            self.dot(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, color, alpha)

    def box(self, x0, y0, x1, y1):
        """A mask: from x0, y0 to x1, y1, both ends in."""
        mid, half = (x0 + x1) / 2, (x1 - x0) / 2
        return (np.abs(self.dx(mid)) <= half + 0.01) & (self.y >= round(y0)) & (self.y <= round(y1))

    def inside(self, points):
        """A mask: the polygon through `points`."""
        cx = sum(p[0] for p in points) / len(points)
        x, y = self.dx(cx), self.y
        out = np.zeros_like(self.a, bool)
        for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
            if y0 != y1:
                out ^= ((y0 <= y) != (y1 <= y)) & (x < x0 - cx + (y - y0) * (x1 - x0) / (y1 - y0))
        return out

    def facets(self, sx, sy, seed=0, u=None, v=None):
        """The faces of broken rock, about `sx` by `sy` pixels: for each pixel its face's own number (0 to 1), how far it is from the crack round it,
        and how much its spot on the face looks up and to the left (-1 to 1)."""
        nx = max(2, round(self.w / sx))
        fx, fy = (self.x if u is None else u) * nx / self.w, (self.y if v is None else v) / sy + 4
        ix, iy = np.floor(fx).astype(int), np.floor(fy).astype(int)
        spots = np.random.default_rng((self.seed, seed, 31)).random((97, nx, 3))
        first, second, own, up = np.full_like(fx, 9.0), np.full_like(fx, 9.0), np.zeros_like(fx), np.zeros_like(fx)
        for j in (-1, 0, 1):
            for i in (-1, 0, 1):
                p = spots[(iy + j) % 97, (ix + i) % nx]
                ox, oy = fx - ix - i - 0.15 - 0.7 * p[..., 0], fy - iy - j - 0.15 - 0.7 * p[..., 1]
                d = np.hypot(ox, oy)
                near = d < first
                second = np.where(near, first, np.minimum(second, d))
                first, own, up = np.where(near, d, first), np.where(near, p[..., 2], own), np.where(near, -(ox * 0.6 + oy), up)
        return own, (second - first) * min(sx, sy), np.clip(up, -1, 1)

    # --- Light and air

    def glow(self, cx, cy, r, color, strength=0.6, squash=1.0, steps=6):
        """Light in the air round something, in soft steps: see-through color, never a net of dots."""
        d = np.hypot(self.dx(cx), (self.y - cy) / squash) / r
        t = strength * np.clip(1 - d, 0, 1) ** 1.6
        steps = max(steps, round(r / 3.5))
        self.paint(d < 1, color, np.clip(np.floor(t * steps / strength + 0.5 + self.bayer / SOFT * 0.4), 0, steps) / steps * strength)

    def lit(self, cx, cy, r, color, strength=0.5, squash=1.0, steps=5):
        """The same light, but only on what's there: a wall by a fire."""
        d = np.hypot(self.dx(cx), (self.y - cy) / squash) / r
        t = np.clip(np.floor(np.clip(1 - d, 0, 1) * steps + 0.5 + self.bayer / SOFT * 0.4), 0, steps) / steps * strength
        self.c = self.c + (np.asarray(color, float) - self.c) * np.where(self.a > 0, t, 0)[..., None]

    def haze(self, color, y0, y1, most=0.6, steps=6):
        """Air that thickens from row y0 to y1, over what's there: it sets a layer back from the next."""
        t = np.clip((self.y - y0) / (y1 - y0), 0, 1)
        t = np.floor(t * steps + 0.5 + self.bayer * 0.8).clip(0, steps) / steps * most
        self.c = np.where((self.a > 0)[..., None], self.c + (np.asarray(color, float) - self.c) * t[..., None], self.c)

    def beam(self, top, foot, wide0, wide1, color, strength=0.25):
        """A shaft of light from `top` down to `foot`."""
        t = np.clip((self.y - top[1]) / (foot[1] - top[1]), 0, 1)
        half = (wide0 + (wide1 - wide0) * t) / 2
        d = np.abs(self.dx(top[0]) - (foot[0] - top[0]) * t)
        self.paint((d < half) & (self.y >= top[1]) & (self.y <= foot[1]), color, np.floor((1 - t * 0.8) * 4 + 0.5 + self.bayer * 0.8).clip(0, 4) / 4 * strength)

    # --- The sky

    def sky(self, tones, curve=1.2, bottom=None, dith=0.7):
        """From the top of the ramp to the row `bottom`. Its tones are many and close, so that they don't show as bands or nets."""
        t = np.clip(self.y / ((bottom or self.h) - 1), 0, 1) ** curve
        at = np.linspace(0, len(tones) - 1, 28)
        self.tone(self.a >= 0, t * 0.9999, np.stack([np.interp(at, range(len(tones)), tones[:, k]) for k in range(3)], 1), dith * 1.6)

    def even(self):
        """The top row all of one color: it fills the screen above the sky on a tall phone."""
        self.c[0] = np.median(self.c[1], 0)
        return self

    def stars(self, count, color, below=45, seed=1):
        """Few bright and many faint; none in the top row, whose color fills taller screens."""
        g = np.random.default_rng((self.seed, seed))
        for i in range(count):
            x, y = int(g.integers(self.w)), int(2 + (below - 2) * g.random() ** 1.3)
            self.dot(x, y, color, 0.35 + 0.65 * (g.random() < 0.3))
            if i % 17 == 0:
                for q in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.dot(x + q[0], y + q[1], color, 0.3)

    def moon(self, cx, cy, r, tones, halo=None, strength=0.3, craters=True, phase=0.0):
        if halo is not None:
            self.glow(cx, cy, r * 3.4, halo, strength)
        dx, dy = self.dx(cx), self.y - cy
        on = np.hypot(dx, dy) <= r - 0.4
        v = 1.0 - 0.3 * np.hypot(dx + 0.45 * r, dy + 0.45 * r) / r + 0.12 * (self.noise(r * 0.4, r * 0.35, 92, 2) - 0.5) - 0.4 * np.clip(np.hypot(dx, dy) / r - 0.8, 0, 1)
        if craters:
            v = v - 0.28 * (self.noise(r * 0.5, r * 0.45, 91, 2) > 0.62) * (np.hypot(dx, dy) < r * 0.8)
        self.tone(on & (np.hypot(dx - phase * r, dy) > r * 0.96 if phase else on), v, tones, 0.3)

    def clouds(self, y0, y1, tones, cover=0.56, sx=60, sy=9, seed=5, under=False, alpha=1.0):
        """Banks of cloud between two rows, each with a flat foot, a heaped top and thin ends, smaller toward the horizon. Light along their tops, or
        on their bellies when it comes from `under` them. The lower `cover`, the more of them; `sx` by `sy` is a large one."""
        g = np.random.default_rng((self.seed, seed, 12))
        count = max(3, round((0.78 - cover) * 60))
        spots = sorted((((i + g.uniform(0.1, 0.9)) / count, (i * 0.618 + g.uniform(0, 0.2)) % 1) for i in range(count)), key=lambda p: -p[0])
        for i, (t, across) in enumerate(spots):
            half, tall = sx * (0.62 - 0.34 * t) * g.uniform(0.6, 1.25), sy * (1.0 - 0.5 * t) * g.uniform(0.6, 1.2)
            dx, dy = self.dx(across * self.w), self.y - round(y0 + (y1 - y0) * t)
            q = np.clip(1 - (dx / half) ** 2, 0, 1)
            heap = self._along(dx, tall * 1.7 + 2, seed + i * 3) * 0.6 + self._along(dx, tall * 0.7 + 1.5, seed + i * 3 + 1) * 0.4
            top, foot = tall * q ** 1.3 * (0.2 + 1.1 * heap), 0.4 + tall * 0.22 * q ** 2 * self._along(dx, 11, seed + i * 3 + 2) * 2
            on = (np.abs(dx) < half) & (dy >= -top) & (dy <= foot)
            deep = (dy + top) / np.maximum(top + foot, 1)
            v = 0.1 + 0.85 * deep if under else 0.95 - 0.8 * deep
            self.tone(on, v + (heap - 0.5) * 0.35 - 0.1 * dx / half, tones, 0.3, alpha)

    def billows(self, balls, tones, seed=0, light=(-0.45, -0.7), v0=0.4, fade=None, edge=0.55, soft=0.3, blend=1.0):
        """Smoke or a thunderhead: round heaps, [(x, y, radius, how near), ...], grown into one another as real ones are.
        `blend`: over how many pixels of depth two of them run together. At 0 a hard crease parts them, and makes stones of them.
        `fade`: a ramp like `tones` for its far end, and (x, y) and (x, y) between which it turns into that."""
        warp = [(self.noise(5, 5, seed + 25, 2) - 0.5) * 4, (self.noise(2.6, 2.6, seed + 27) - 0.5) * 2.4]
        wx, wy = warp[0] + warp[1], np.roll(warp[0], 40, 1) + np.roll(warp[1], 90, 1)
        total, light_on = np.zeros_like(self.a), np.zeros_like(self.a)
        for cx, cy, r, near in balls:
            dx, dy = self.dx(cx) + wx, self.y - cy + wy
            d2 = dx * dx + dy * dy
            on = d2 < r * r
            weight = np.where(on, np.exp((np.sqrt(np.clip(r * r - d2, 0, None)) + near) / max(blend, 0.05)), 0)
            total += weight
            light_on += weight * (0.62 - 0.72 * np.hypot(dx / r - edge * light[0], dy / r - edge * light[1]))  # Round where the light falls, as a ball's is; straight bands would make slabs of them.
        on = total > 0
        wisp = (self.noise(4.5, 3.5, seed + 26, 2) - 0.5) * soft
        v = wisp + v0 + light_on / np.where(on, total, 1)
        if fade is None:
            self.tone(on, v, tones, 0.2)
        else:
            far, (x0, y0), (x1, y1) = fade
            along = np.clip(((self.dx(x0)) * (x1 - x0) + (self.y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
            step = np.floor(along * 9 + wisp * 1.2).clip(0, 9) / 9
            v = v - wisp * along  # Only the near end is rough: farther off, it would be mottled.
            pick = np.clip(np.floor(v * len(tones) + self.bayer * 0.2), 0, len(tones) - 1).astype(int)
            self.paint(on, tones[pick] * (1 - step[..., None]) + far[pick] * step[..., None])

    # --- Land

    def hills(self, height, tones, rough=0.4, seed=11, rim=0.25, light=2.2, fall=0.2):
        """A mass from the line `height` (rows above the bottom, a number a column) down: lit where it slopes to the left, rough all over."""
        height = np.asarray(height, float)
        soft = sum(np.roll(height, k) for k in range(-4, 5)) / 9
        slope = (np.roll(soft, -3) - np.roll(soft, 3)) / 6
        down = self.y - (self.h - height)
        v = 0.42 + light * 0.2 * np.clip(slope, -1, 1) + (self.noise(9, 4, seed, 2) - 0.5) * rough + rim * np.clip(1 - down / 2.5, 0, 1) - fall * np.clip(down / (height.max() + 1), 0, 1)
        self.tone(down >= 0, v, tones)

    def peak(self, cx, tall, wide, rock, snow=None, snowline=0.5, foot=None, seed=0, steep=0.95, lean=0.0):
        """A mountain: one long ridge from its top wandering down, light on the left of it and shade on the right, with smaller ridges running off both.
        `lean`: how far its top stands to the right of its middle (-0.6 to 0.6)."""
        foot = self.h if foot is None else foot
        dx, down = self.dx(cx), self.y - (foot - tall)
        t = np.clip(down / tall, 0, 1.4)
        edge = self.noise(1e6, 5, seed + 1, 2)[:, :1], self.noise(1e6, 5, seed + 2, 2)[:, :1]
        half = wide * np.maximum(t, 0) ** steep
        reach = [half * (1 + side * lean) * (0.86 + 0.28 * e) + 0.6 for side, e in ((1, edge[0]), (-1, edge[1]))]
        on = (down >= 0) & (self.y < foot) & (dx > -reach[0]) & (dx < reach[1])
        ridge = -wide * lean * 0.45 * t + wide * 0.55 * t * (self.noise(1e6, 16, seed + 3, 2)[:, :1] - 0.45)
        left = dx < ridge
        run = np.where(left, dx + down * 0.75, dx - down * 0.75)  # The way its sides fall.
        small = self._along(run, 7, seed + 4) * 0.62 + self._along(run + down * 0.3, 3.4, seed + 5) * 0.38
        v = np.where(left, 0.66, 0.24) + (small - 0.5) * 0.62 + 0.14 * (np.abs(dx - ridge) < 1.1) - 0.1 * t
        self.tone(on, v, rock, 0.35)
        if snow is not None:
            high = t + (small - 0.5) * 0.75 + (self.noise(7, 6, seed + 6) - 0.5) * 0.25 + np.where(left, 0, 0.1)
            self.tone(on & (high < snowline), v + 0.12, snow, 0.35)

    def massif(self, cx, ridge, rock, snow=None, snowline=0.6, seed=0, foot=None, rough=1.0, grain=0.6, stray=1.0, soft=0.3, folds=(1, 0.8), drip=0.0):
        """A mountain with a real skyline: `ridge` is [(x from its middle, height), ...] from left to right. From every summit on it a crest wanders down, light on
        its left and shade on its right, and from every saddle a gully; the snow lies by height, so all its summits share one line of it. `grain`: how strong the folds in its sides are.
        `stray`: how far its crests wander. On a narrow crag that must be little, or its sides break up into blotches.
        `folds`: which way they run, as so much across and so much down: (1, 0.8) slants, (1, 0.1) is upright flutes, (0.2, 1) beds of rock. Crags side by side need their own.
        `drip`: how far its snow runs down in tongues; on a steep, smooth peak it would end in a straight line without."""
        foot = self.h if foot is None else foot
        xs, hs = np.array(ridge, float).T
        dx = self.dx(cx)
        line = np.interp(dx[:1], xs, hs, left=-9, right=-9)[0]
        line = line + ((self._along(dx[:1], 5, seed + 1)[0] - 0.5) * 5 + (self._along(dx[:1], 2.2, seed + 2)[0] - 0.5) * 2.4) * rough * (line > 0)
        down, tall = self.y - (foot - line), hs.max()
        fall = (self.y - (foot - tall)) / tall  # 0 at the highest summit, 1 at the foot.
        turns = [i for i in range(1, len(xs) - 1) if (hs[i] - hs[i - 1]) * (hs[i + 1] - hs[i]) < 0]  # Summits and saddles, turn about.
        passed, near = np.zeros_like(self.a), np.full_like(self.a, 99.0)
        for k, i in enumerate(turns):
            drop = np.maximum(self.y - (foot - hs[i]), 0)
            top = k % 2 == 0
            wander = (self._along(drop + 40 * k, 13, seed + 7 + k) - 0.5) * 13 + (self._along(drop + 9 * k, 4.5, seed + 27 + k) - 0.5) * 5
            at = dx - (xs[i] + (wander - wander[0]) * stray * np.clip(drop / 12, 0, 1) + (0.16 if top else -0.12) * drop)
            passed += at > 0
            near = np.minimum(near, np.abs(at)) if top else near
        lit = passed % 2 < 1
        run = np.where(lit, folds[0] * dx + self.y * folds[1], folds[0] * dx - self.y * folds[1] * 0.875)
        small = self._along(run, 8, seed + 4) * 0.6 + self._along(run + self.y * 0.35, 3.6, seed + 5) * 0.4
        v = np.where(lit, 0.68, 0.22) + (small - 0.5) * grain + 0.12 * (near < 1.1) - 0.1 * fall
        on = (down >= 0) & (self.y < foot) & (dx >= xs[0]) & (dx <= xs[-1])
        self.tone(on, v, rock, soft)
        if snow is not None:
            high = fall + (small - 0.5) * 0.5 + (self.noise(9, 6, seed + 6) - 0.5) * 0.22 + np.where(lit, 0, 0.08) + drip * (self._along(dx, 2.3, seed + 8) - 0.5) * np.clip(fall * 8 - 0.8, 0, 1)
            self.tone(on & (high < snowline), v + 0.12, snow, soft)

    def _along(self, u, scale, seed):
        """Noise along one number a pixel, 0 to 1."""
        grid = np.random.default_rng((self.seed, seed)).random(512)
        f = u / scale + 200
        i = np.floor(f).astype(int)
        t = f - i
        t = t * t * (3 - 2 * t)
        return grid[i % 512] * (1 - t) + grid[(i + 1) % 512] * t

    def cliff(self, x0, x1, tall, tones, seed=0, foot=None, columns=7, strata=9, lean=5, broken=5):
        """A wall of rock: columns that end at their own height, broken into slanting faces, and a ragged top."""
        foot = self.h if foot is None else foot
        mid, half = (x0 + x1) / 2, (x1 - x0) / 2
        dx, down = self.dx(mid), self.y - (foot - tall)
        g = np.random.default_rng((self.seed, seed))
        bend = (self.noise(1e6, 13, seed + 1)[:, :1] - 0.5) * 2.4
        cut = np.cumsum(g.uniform(0.6, 1.5, 60)) * columns - 14 * columns
        which = np.searchsorted(cut, dx + bend + half)
        near = np.min(np.abs((dx + bend + half)[..., None] - cut), -1)
        drop = g.random(62)[which] ** 2 * broken + np.clip(np.abs(dx) - half + lean + 3, 0, 99) * 1.1
        side = half + lean * (np.clip(down / tall, 0, 1) - 0.5) * 2 + (self.noise(1e6, 6, seed + 2)[:, :1] - 0.5) * 3
        on = (np.abs(dx) < side) & (down >= drop) & (self.y < foot)
        own, crack, up = self.facets(strata * 1.25, strata * 2.1, seed + 3, dx + bend * 2 + down * 0.16 + 160, down + 40)
        bit, fine, _ = self.facets(strata * 0.55, strata * 0.8, seed + 5, dx + 160 - down * 0.2, down + 40)
        face = g.uniform(-0.12, 0.12, 62)[which] - 0.2 * dx / half
        v = 0.5 + face + (own - 0.5) * 0.4 + up * 0.16 + (bit - 0.5) * 0.14 - 0.3 * (crack < 0.9) - 0.1 * (fine < 0.5) * (bit > 0.55)
        v = v + 0.3 * np.clip(1 - (down - drop) / 2.4, 0, 1) - 0.14 * down / tall
        self.tone(on, v, tones, 0.35)

    def boulder(self, cx, foot, w, h, tones, seed=0, turn=0.0):
        """A rock of flat faces, half in the ground."""
        g = np.random.default_rng((self.seed, seed))
        dx, dy = self.dx(cx) / (w / 2), (self.y - foot) / h
        best, v = np.full_like(dx, -9.0), np.zeros_like(dx)
        for i in range(8):
            a = math.pi * (i + g.uniform(-0.3, 0.3)) / 7 + turn
            nx, ny = -math.cos(a), -math.sin(a)
            d = dx * nx + dy * ny - g.uniform(0.82, 1.0)
            v = np.where(d > best, 0.5 - 0.34 * nx - 0.36 * ny - 0.1 + g.uniform(-0.12, 0.12), v)
            best = np.maximum(best, d)
        self.tone((best < 0) & (self.y <= foot), v + (self.noise(3, 3, seed + 1) - 0.5) * 0.2, tones, 0.2)

    def block(self, cx, foot, w, h, tones, seed=0):
        """A block broken off a cliff: a crooked, sharp-cornered outline, a light top, a face to the left and a dark one to the right. Where `boulder` is worn round, this is fresh. Returns its mask."""
        g = np.random.default_rng((self.seed, seed, 91))
        at = lambda u, v: (cx + u * w / 2, foot - v * h)
        j = lambda: g.uniform(-0.13, 0.13)
        l0, l1, peak, r1, r0 = at(-1, 0), at(-0.9 + j(), 0.5 + 2 * j()), at(-0.3 + 2 * j(), 1), at(0.6 + j(), 0.8 + j()), at(1, 0)
        nook, base = at(0.12 + j(), 0.52 + j()), at(0.25 + j(), 0)  # Where its three faces meet, and where the edge between the two lower ones comes down.
        whole = self.inside([l0, l1, peak, r1, r0]) & (self.y <= foot)
        near = (self.noise(2.2, 1.8, seed + 92) - 0.5) * 0.34
        self.tone(whole, 0.44 + near - 0.012 * (self.y - foot + h / 2), tones, 0)
        self.tone(whole & self.inside([l1, peak, r1, nook]), 0.88 + near * 0.8, tones, 0)
        self.tone(whole & self.inside([nook, r1, r0, base]), 0.16 + near * 0.6, tones, 0)
        return whole

    # --- Things that grow

    def limb(self, runs, tones, bark=0.4, seed=0, v0=0.46, dith=0.3):
        """Branches: each run is [(x, y, radius), ...], round, with the light on the upper left of it and bark along it."""
        S, V = np.full_like(self.a, 9.0), np.zeros_like(self.a)
        grit = self.noise(1.7, 6, seed + 40)
        for run in runs:
            for (x0, y0, r0), (x1, y1, r1) in zip(run, run[1:]):
                mx, my, reach = (x0 + x1) / 2, (y0 + y1) / 2, math.hypot(x1 - x0, y1 - y0) / 2 + max(r0, r1) + 2
                xs, ys = np.arange(int(mx - reach) - 1, int(mx + reach) + 2), np.arange(max(0, int(my - reach) - 1), min(self.h, int(my + reach) + 2))
                if not len(ys) or len(xs) >= self.w:
                    continue
                at = np.ix_(ys, xs % self.w)
                X, Y = np.meshgrid(xs, ys)
                ax, ay = x1 - x0, y1 - y0
                t = np.clip(((X - x0) * ax + (Y - y0) * ay) / max(ax * ax + ay * ay, 1e-6), 0, 1)
                r = np.maximum(r0 + (r1 - r0) * t, 0.55)
                px, py = (X - x0 - ax * t) / r, (Y - y0 - ay * t) / r
                s = np.hypot(px, py)
                better = s < S[at]
                S[at] = np.where(better, s, S[at])
                V[at] = np.where(better, v0 - 0.38 * px - 0.16 * py + (grit[at] - 0.5) * bark * np.clip(r / 2, 0.2, 1), V[at])
        self.tone(S <= 1, V, tones, dith)

    def trunk(self, path, tones, seed=0, flare=0.9, roots=5, moss=None, plates=3.4):
        """A thick trunk down `path`, [(x, y, radius), ...] from its top to its foot: one smooth line, plates of bark that run down it with cracks
        between them, spreading at the foot into roots that go into the ground. `moss`: tones for the patches on its lit side."""
        g = np.random.default_rng((self.seed, seed, 78))
        rows = np.arange(self.h, dtype=float)
        px, py, pr = (np.array(p, float) for p in zip(*path))
        foot, r1 = py[-1], pr[-1]
        wide = np.ones(9) / 9
        cx, rad = (np.convolve(np.pad(np.interp(rows, py, p), 4, mode="edge"), wide, "valid") for p in (px, pr))
        half = rad * (1 + flare * np.exp(-np.clip(foot - rows, 0, None) / (r1 * 1.25)))
        dx = (self.x - cx[:, None] + self.w / 2) % self.w - self.w / 2
        half = half[:, None]
        on = (np.abs(dx) <= half) & (self.y >= py[0]) & (self.y <= foot)
        turn = np.arcsin(np.clip(dx / half, -1, 1))
        lane = turn * r1 / plates + (self.noise(1e6, 17, seed + 1)[:, :1] - 0.5) * 1.3 + (self.noise(1e6, 5, seed + 2)[:, :1] - 0.5) * 0.3 + 50.3
        col = np.floor(lane).astype(int)
        f = lane - col
        own = g.random((128, 3))
        run = (self.y + own[col % 128, 0] * 30) / (8 + 9 * own[col % 128, 1])
        seg = np.floor(run).astype(int)
        v = 0.06 + 0.62 * np.cos(turn + 0.8) + (own[(col * 7 + seg * 13) % 128, 2] - 0.5) * 0.2
        v = v - 0.24 * (f < 0.24) + 0.1 * ((f >= 0.24) & (f < 0.5)) - 0.16 * (run - seg < 0.13)
        self.tone(on, v, tones, 0.2)
        runs = []
        for k in range(roots):
            q = (k + 0.5) / roots * 2 - 1 + g.uniform(-0.12, 0.12)
            runs.append([(cx[int(foot) - 1] + q * r1 * 0.9, foot - r1 * (1.6 - 0.7 * abs(q)), r1 * 0.3), (cx[int(foot) - 1] + q * r1 * 1.6, foot - r1 * 0.45, r1 * 0.3), (cx[int(foot) - 1] + q * r1 * 2.7, foot + 1.5, r1 * 0.16)])
        self.limb(runs, tones, 0.25, seed + 3)
        if moss is not None:
            soft = self.noise(4.5, 7, seed + 4, 2) + 0.1 * np.clip(1 - (foot - self.y) / 26, 0, 1) - 0.13 * dx / half
            grown = on & (soft > 0.6)
            self.tone(grown, 0.3 + (soft - 0.6) * 2.4 - 0.25 * dx / half + 0.2 * (self.noise(1.6, 1.6, seed + 5) - 0.5), moss, 0.2)

    def bracket(self, x, y, big, tones, gills, glow=None):
        """A shelf of fungus on a trunk: a flat cap rounded off at both ends, its pale rim to the light, gills under it and its shade on the bark."""
        if glow is not None:
            self.glow(x, y, big * 2.6, glow, 0.22)
        dx = self.dx(x)
        q = np.sqrt(np.clip(1 - (dx / big) ** 2, 0, 1))
        top, under = big * 0.62 * q, big * 0.3 * q
        dy = self.y - y
        self.c = np.where(((np.abs(dx - 0.6) < big * 0.8) & (dy > under) & (dy < under + 2.4) & (self.a > 0))[..., None], self.c * 0.55, self.c)
        self.tone((q > 0) & (dy > 0) & (dy <= under), 0.7 - 0.25 * dx / big - 0.4 * (self.x % 2 < 1), gills, 0)
        self.tone((q > 0) & (dy <= 0) & (dy >= -top), 0.3 - 0.3 * dx / big + 0.5 * np.clip(-dy / (big * 0.62), 0, 1) + 0.3 * (np.abs(dy) < 0.5), tones, 0.2)

    def tree(self, x, foot, tall, r, tones, seed=0, spread=0.75, forks=5, lean=0.0, roots=True, tips=None, bark=0.4, bare=0.45):
        """A tree without its leaves: a crooked trunk with roots, boughs that bend up and fork. Returns where its twigs end, for the leaves to hang on."""
        g = np.random.default_rng((self.seed, seed, 77))
        runs, ends = [], []

        def grow(x, y, a, long, r, left):
            run = [(x, y, r)]
            for i in range(3):
                a += g.uniform(-0.28, 0.28) + (math.pi / 2 - a) * 0.08
                x, y, r = x + math.cos(a) * long / 3, y - math.sin(a) * long / 3, r * 0.88
                run.append((x, y, r))
            runs.append(run)
            if left and long > 3:
                side = 1 if g.random() < 0.5 else -1
                grow(x, y, a + side * g.uniform(0.3, spread), long * g.uniform(0.62, 0.8), r * 0.72, left - 1)
                grow(x, y, a - side * g.uniform(0.35, spread * 1.15), long * g.uniform(0.55, 0.75), r * 0.62, left - 1)
            else:
                ends.append((x, y))

        trunk, sway, turn = [], g.uniform(-1, 1) * r * 0.7, g.uniform(0, 6)
        for i in range(10):
            t = i / 9
            up = tall * bare * t
            trunk.append((x + lean * tall / 2 * t + sway * (math.sin(turn + 3 * t) - math.sin(turn)), foot - up, r * (1 - 0.3 * t + 0.55 * math.exp(-up / (r * 1.1)))))
        x1, y1, r1 = trunk[-1]
        runs.append(trunk)
        for side, much in ((-1, 0.62), (1, 0.72), (0, 0.85)):
            grow(x1, y1, math.pi / 2 - side * g.uniform(0.45, 0.85) * spread * 1.3 - lean * 0.6, tall * (1 - bare) * 0.42 * (1.1 if not side else 1), r1 * much, forks - 1)
        if roots:
            for side in (-1, 1):
                for k in (1.7, 2.7):
                    runs.append([(x + side * r * 0.4, foot - r * 1.5, r * 0.5), (x + side * r * k * 0.7, foot - r * 0.4, r * 0.36), (x + side * r * k, foot + 1, r * 0.18)])
        self.limb(runs, tones, bark, seed)
        return ends

    def oak(self, x, foot, tall, r, tones, seed=0, lean=0.0, fork=0.42, spread=1.0):
        """A thick old tree without its leaves, for a `crown` to go on: roots, trunk and boughs in one piece (`timber`). A trunk laid over its boughs jumps
        sideways where they meet, and one column pushed over row by row looks like a picture that slipped. `fork`: how far up it its boughs part.
        Returns where the boughs end."""
        g = np.random.default_rng((self.seed, seed, 79))
        bow, turn = g.uniform(0.5, 1) * r * 0.9 * g.choice((-1, 1)), g.uniform(-0.5, 0.5)
        middle = lambda t: x + lean * tall * t ** 1.3 + bow * (math.sin(math.pi * 1.25 * t + turn) - math.sin(turn))
        thick = lambda t: r * (1 - 0.5 * t ** 0.8 + 0.4 * math.exp(-t * tall / (r * 1.5)))
        runs = [[(middle(t), foot - t * tall, thick(t)) for t in np.linspace(0, 0.86, 16)]]
        side = g.choice((-1, 1))
        for k, up in enumerate((0, 0.09, 0.2, 0.3)):  # One bough after another, never two from one height.
            t = fork - 0.05 + up + g.uniform(-0.02, 0.02)
            long, out = tall * g.uniform(0.26, 0.36) * (1 - 0.45 * up / 0.3), g.uniform(0.75, 1.05) * spread
            run = [(middle(max(t - 0.09, 0)), foot - (t - 0.09) * tall, thick(t) * 0.5)]
            a = 0.25
            bx, by = middle(t) + side * thick(t) * 0.25, foot - t * tall
            for q in range(7):
                run.append((bx, by, thick(t) * (0.62 - 0.07 * q) * (1 - 0.2 * k)))
                a += (out - a) * 0.5 if q < 3 else -0.12
                bx, by = bx + side * math.sin(a) * long / 6, by - math.cos(a) * long / 6
            runs.append(run)
            side = -side
        for q in (-1, -0.35, 0.45, 1):  # Roots, each its own length, going into the ground.
            long = r * g.uniform(1.7, 2.6)
            runs.append([(x + q * r * 0.35, foot - r * 2.4, r * 0.5), (x + q * r * 0.75, foot - r * 1.2, r * 0.46), (x + q * long * 0.75, foot - r * 0.35, r * 0.34), (x + q * long * 1.1, foot + 1.5, r * 0.2)])
        self.timber(runs, tones, seed)
        return [run[-1][:2] for run in runs[1:5]]

    def timber(self, runs, tones, seed=0, plates=2.8):
        """Thick wood in one piece: `runs` as `limb` takes them, with bark that follows each run round its bends, in plates with cracks between, and uneven sides."""
        near, side, long, thick, which = (np.full_like(self.a, v) for v in (9.0, 0.0, 0.0, 1.0, 0.0))
        ax, ay = np.zeros_like(self.a), np.zeros_like(self.a)
        for k, run in enumerate(runs):
            path = np.array(run, float)
            step = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(path[:, :2], axis=0).T))])
            at = np.linspace(0, step[-1], max(4, int(step[-1] / 1.5)))
            path = np.stack([np.convolve(np.pad(np.interp(at, step, p), 3, mode="reflect", reflect_type="odd"), np.ones(7) / 7, "valid") for p in path.T], 1)
            for (x0, y0, r0), (x1, y1, r1), s0 in zip(path, path[1:], at):
                ux, uy = x1 - x0, y1 - y0
                n = max(math.hypot(ux, uy), 1e-6)
                dx, dy = self.dx(x0), self.y - y0
                t = np.clip((dx * ux + dy * uy) / (n * n), 0, 1)
                over = (dx * -uy + dy * ux) / n  # How far to its side, with a sign.
                s = s0 + t * n
                r = r0 + (r1 - r0) * t
                r = np.maximum(r * (1 + 0.3 * (self._along(s + 90 * k + 45 * (over > 0), 5, seed + 60) - 0.5) * (r > 1.6)), 0.6)
                d = np.hypot(dx - ux * t, dy - uy * t) / r
                better = d < near
                near, side, long, thick, which = np.where(better, d, near), np.where(better, over / r, side), np.where(better, s, long), np.where(better, r0, thick), np.where(better, k, which)
                ax, ay = np.where(better, -uy / n, ax), np.where(better, ux / n, ay)
        g = np.random.default_rng((self.seed, seed, 80))
        side = np.clip(side, -1, 1)
        turn = np.arcsin(side)
        first = np.array([max(q[2] for q in run) for run in runs])[which.astype(int)]
        light = -0.62 * side * ax - 0.4 * side * ay + 0.68 * np.cos(turn)
        lane = turn * first / plates + (self._along(long + 70 * which, 15, seed + 61) - 0.5) * 1.1 + 40.3 + which * 7
        col = np.floor(lane).astype(int)
        f, own = lane - col, g.random((256, 3))
        run = (long + own[col % 256, 0] * 30) / (8 + 9 * own[col % 256, 1])
        seg = np.floor(run).astype(int)
        v = 0.1 + 0.72 * light + np.clip((thick - 1.2) / 2, 0, 1) * ((own[(col * 7 + seg * 13) % 256, 2] - 0.5) * 0.2 - 0.24 * (f < 0.25) + 0.08 * ((f >= 0.25) & (f < 0.5)) - 0.14 * (run - seg < 0.13))
        self.tone(near <= 1, v, tones, 0.2)

    def leaves(self, clumps, tones, seed=0, leaf=2.4, ragged=0.5, low=0.25):
        """Cushions of leaves, (x, y, across, high) each, drawn in the order given: light on the upper left of every one, ragged edges, dark where the next lies on it."""
        grit, edge = self.noise(leaf, leaf * 0.8, seed + 21), self.noise(3.2, 3, seed + 22)
        if not clumps:
            return
        top, foot = min(c[1] - c[3] for c in clumps), max(c[1] + c[3] for c in clumps)
        for cx, cy, rx, ry in clumps:
            xs, ys = np.arange(int(cx - rx * 1.3) - 1, int(cx + rx * 1.3) + 2), np.arange(max(0, int(cy - ry * 1.3) - 1), min(self.h, int(cy + ry * 1.3) + 2))
            if not len(ys):
                continue
            at = np.ix_(ys, xs % self.w)
            X, Y = np.meshgrid(xs, ys)
            px, py = (X - cx) / rx, (Y - cy) / ry
            d = np.hypot(px, py) + (edge[at] - 0.5) * ragged
            v = 0.45 - 0.27 * px - 0.36 * py + (grit[at] - 0.5) * 0.42 - low * ((Y - top) / max(foot - top, 1) - 0.4)
            n = len(tones)
            pick = np.clip(np.floor(v * n + self.bayer[at] * 0.25), 0, n - 1).astype(int)
            on = d < 1
            c, a = self.c[at], self.a[at]
            c[on], a[on] = tones[pick[on]], 1
            self.c[at], self.a[at] = c, a

    def crown(self, x, y, wide, tall, tones, seed=0, count=26, size=(0.2, 0.34), leaf=2.4):
        """The head of a broad tree: big cushions behind and low, smaller ones toward the light."""
        g = np.random.default_rng((self.seed, seed, 5))
        clumps = []
        for i in range(count):
            a, q = i * 2.39996, math.sqrt((i + 0.5) / count)
            s = g.uniform(*size) * wide * (1.15 - 0.35 * q)
            clumps.append((x + math.cos(a) * q * wide * 0.78, y + math.sin(a) * q * tall * 0.74, s, s * 0.78))
        clumps.sort(key=lambda c: -c[1] + g.uniform(-4, 4))
        self.leaves(clumps, tones, seed, leaf)

    def treetop(self, x, foot, masses, tones, seed=0, size=(5, 9), leaf=2.4, low=0.25):
        """One full, heavy crown with an outline of its own: `masses` of it, (across, up, half as wide, half as high), run together under one light. `low`: how much darker it gets toward its foot."""
        g = np.random.default_rng((self.seed, seed, 5))
        clumps = []
        for dx, up, wide, tall in masses:
            count = int(wide * tall / 26) + 6
            for i in range(count):
                a, q = i * 2.39996, math.sqrt((i + 0.5) / count)
                s = min(g.uniform(*size) * (1.15 - 0.35 * q), tall * 0.7)
                clumps.append((x + dx + math.cos(a) * q * (wide - s * 0.8), foot - up + math.sin(a) * q * (tall - s * 0.62), s, s * 0.78))
        clumps.sort(key=lambda c: -c[1] + g.uniform(-4, 4))
        self.leaves(clumps, tones, seed, leaf, low=low)

    def woods(self, height, tones, size=5.0, seed=0, rows=4, step=0.75):
        """A far wood: rows of rounded heads down from the line `height`."""
        height = np.asarray(height, float)
        g = np.random.default_rng((self.seed, seed, 6))
        self.tone(self.y >= self.h - height + size * 0.4, np.full_like(self.a, 0.3), tones, 0)
        for row in range(rows):
            clumps = []
            for x in np.arange(0, self.w, size * 1.25):
                x = x + g.uniform(-1, 1) * size * 0.5 + row * size * 0.6
                s = size * g.uniform(0.75, 1.35)
                clumps.append((x, self.h - height[int(x) % self.w] + row * size * step * 1.6 + g.uniform(-1, 1), s, s * 0.85))
            self.leaves(clumps, tones, seed + row, 1.8, 0.4, 0.0)

    def broken(self, tones, y0=0, sx=9, sy=6, seed=0, fall=0.45, seams=None):
        """Solid rock under a road, from row y0 down: broken faces, darker the deeper. `seams`: tones for what glows in some of its cracks, dying out below."""
        own, crack, up = self.facets(sx, sy, seed, None, self.y + 3 * (self.noise(17, 1e6, seed + 1) - 0.5))
        deep = np.clip((self.y - y0) / (self.h - y0), 0, 1)
        on = self.y >= y0
        self.tone(on, 0.62 + (own - 0.5) * 0.4 + up * 0.22 - fall * deep, tones, 0.2)
        gap = on & (crack < 0.75)
        self.paint(gap, tones[0] * 0.7)
        if seams is not None:
            heat = self.noise(15, 9, seed + 2, 2) * 1.25 - 0.62 * deep - 0.12
            self.tone(gap & (heat > 0.28), (heat - 0.2) * 1.7, seams, 0)
            self.paint(on & (crack >= 0.75) & (crack < 1.7) & (heat > 0.42), seams[0], 0.45)

    def island(self, cx, y, wide, deep, tones, top, seed=0):
        """A piece of ground torn loose and hanging in the air: flat above, its rock running down to a few broken points."""
        dx, down = self.dx(cx), self.y - y
        u = np.abs(dx) / (wide / 2)
        ends = deep * np.clip(1 - u, 0, 1) ** 0.75 * (0.55 + 0.75 * self._along(dx, 4.5, seed + 1))
        rock = self._along(dx + down * 0.25, 4, seed + 2) * 0.6 + self._along(dx - down * 0.3, 2.2, seed + 3) * 0.4
        v = 0.5 - 0.24 * dx / (wide / 2) + (rock - 0.5) * 0.6 - 0.3 * down / deep
        self.tone((u <= 1) & (down >= 0) & (down <= ends + 1), v, tones, 0.3)
        self.tone((u <= 1 + 1.5 / wide) & (down >= -1.5) & (down < 1 + 1.5 * self._along(dx, 2.5, seed + 4)), 0.7 - 0.25 * dx / wide - 0.2 * (down > 0), top, 0.3)

    def crystal(self, x, foot, tall, wide, lean, tones):
        """One grown out of the ground: a lit face and a dark one, an edge between them, its point cut aslant. `lean`: how far its tip stands to a side."""
        at = lambda u, t: (x + lean * t + u * wide / 2 * (1 - 0.18 * (1 - t)), foot - tall * t)
        point = tall - wide * 0.9
        left = [at(-1, 0), at(-1, point / tall), at(-0.1, 1), at(0.2, point / tall - 0.06), at(0.2, 0)]
        right = [at(0.2, 0), at(0.2, point / tall - 0.06), at(-0.1, 1), at(1, point / tall - 0.05), at(1, 0)]
        deep = np.clip((foot - self.y) / tall, 0, 1)
        self.tone(self.inside(right), 0.16 + 0.3 * deep, tones, 0)
        self.tone(self.inside(left), 0.42 + 0.34 * deep, tones, 0)
        self.line(at(0.2, 0.12), at(0.2, point / tall - 0.06), tones[-2])
        self.line(at(-1, 0.3), at(-1, point / tall), tones[-1])
        self.line(at(-1, point / tall), at(-0.1, 1), tones[-1])

    def pointed(self, cx, half, spring, foot):
        """A mask: a pointed arch `half` wide each way, whose curve starts at the row `spring`."""
        up = np.clip(spring - self.y, 0, 2 * half)
        return (np.abs(self.dx(cx)) <= np.sqrt(4 * half * half - up * up) - half) & (self.y > spring - 1.74 * half) & (self.y <= foot)

    def bolt(self, points, color, air, seed=0):
        """Lightning through `points`, forking, with its light in the clouds."""
        g = np.random.default_rng((self.seed, seed, 3))
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            self.glow((x0 + x1) / 2, (y0 + y1) / 2, 17, air, 0.28)
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            x, y = x0, y0
            for i in range(1, 6):
                nx, ny = x0 + (x1 - x0) * i / 5 + g.uniform(-2.4, 2.4) * (i < 5), y0 + (y1 - y0) * i / 5
                self.line((x + 1, y), (nx + 1, ny), air)
                self.line((x, y), (nx, ny), color)
                if g.random() < 0.3:
                    side = g.choice((-1, 1))
                    self.line((nx, ny), (nx + side * 5, ny + 5), air)
                    self.line((nx + side * 5, ny + 5), (nx + side * 6, ny + 10), air, 0.6)
                x, y = nx, ny

    def flame(self, cx, foot, w, h, tones, seed=0):
        """A fire of a few tongues, pale at the heart."""
        g = np.random.default_rng((self.seed, seed, 4))
        dx, up = self.dx(cx), foot - self.y
        reach = np.full_like(dx, -9.0)
        for i in range(5):
            x, tall = (i - 2) * w * 0.2, h * (1 - 0.2 * abs(i - 2)) * g.uniform(0.7, 1.05)
            half = w * 0.24 * np.clip(1 - up / tall, 0, 1) ** 0.6 * (1 + 0.25 * np.clip(up, 0, 3))
            reach = np.maximum(reach, half - np.abs(dx - x - 0.8 * np.sin(up / 2.2 + i)))
        self.tone((reach > 0) & (up >= 0), np.clip(reach / (w * 0.26), 0, 0.99) * (1.1 - 0.5 * up / h) + 0.12, tones, 0.2)

    def spruce(self, x, foot, tall, wide, tones, snow=None, seed=0, much=0.5):
        """A fir: boughs that droop in tiers, ragged below, light on their left ends; snow lies on their tops."""
        g = np.random.default_rng((self.seed, seed, 8))
        tiers = max(4, round(tall / 6))
        dx = self.dx(x)
        self.tone((np.abs(dx) <= 1) & (self.y <= foot) & (self.y > foot - tall), 0.2 - dx * 0.1, tones)
        rag, grit = self.noise(2.6, 1e6, seed + 31), self.noise(2, 2, seed + 32)
        for i in reversed(range(tiers)):
            t = (i + 1) / tiers
            y0 = foot - tall + tall * 0.94 * i / tiers
            half, deep = wide / 2 * t ** 0.85 * g.uniform(0.85, 1.12), tall / tiers * 1.75
            u = np.abs(dx + g.uniform(-0.6, 0.6)) / half
            top = y0 + u ** 1.25 * deep * 0.8
            low = y0 + deep * (0.72 + 0.3 * u) + (rag - 0.5) * deep * 0.7
            on = (u <= 1) & (self.y >= top) & (self.y <= low) & (self.y <= foot)
            v = 0.5 - 0.22 * dx / half + (grit - 0.5) * 0.4 - 0.3 * (self.y - top) / deep
            self.tone(on, v, tones, 0.3)
            if snow is not None:
                self.tone(on & (self.y - top < 1 + deep * 0.4 * (grit * 0.5 + rag * 0.7) * much * 2), 0.6 - 0.3 * dx / half + (grit - 0.5) * 0.3, snow, 0.3)

    def grass(self, height, tones, tall=(3, 7), step=2.0, seed=0, lean=0.0):
        """Blades along the line `height`, in tufts."""
        g = np.random.default_rng((self.seed, seed, 9))
        height = np.broadcast_to(np.asarray(height, float), (self.w,))
        thick = self.wave(14, seed + 50)
        for x in np.arange(0, self.w, step):
            if thick[int(x)] < 0.42:
                continue
            h, bend = g.uniform(*tall) * (0.5 + thick[int(x)]), g.uniform(-1.4, 1.4) + lean
            foot = self.h - height[int(x)]
            tone = tones[int(g.integers(len(tones)))]
            self.line((x, foot), (x + bend * 0.4, foot - h * 0.6), tone)
            self.line((x + bend * 0.4, foot - h * 0.6), (x + bend, foot - h), tone)

    # --- What was built

    def bricks(self, w, h, seed=0, shift=None):
        """Courses of stone: how much lighter or darker each pixel is for them."""
        x = self.x if shift is None else shift
        row = np.floor(self.y / h).astype(int)
        u = x + (row % 2) * w / 2 + (np.random.default_rng((self.seed, seed)).random(200)[row % 200] * 2)
        col = np.floor(u / w).astype(int)
        own = np.random.default_rng((self.seed, seed, 1)).random(997)[(row * 131 + col * 17) % 997] - 0.5
        return own * 0.22 - 0.24 * ((self.y % h < 1) | (u % w < 1)) + 0.1 * ((self.y % h >= 1) & (self.y % h < 2))

    def tower(self, cx, w, tall, tones, foot=None, top="cone", roof=None, windows=(), lamp=None, seed=0, stones=(5, 4), flare=0.0):
        """A round tower of cut stone. `top`: "cone", "teeth" (battlements), "broken" or "flat". `windows`: rows down from its top."""
        foot = self.h if foot is None else foot
        dx, down = self.dx(cx), self.y - (foot - tall)
        half = w / 2 * (1 + flare * np.clip(down / tall, 0, 1))
        u = dx / half
        v = 0.5 - 0.42 * u + self.bricks(*stones, seed, dx + 200)
        rise = np.zeros_like(down)
        if top == "broken":
            rise = (self.noise(w * 0.35, 1e6, seed + 3) * 1.1 + 0.55 * (u > 0.1)) * w * 0.55
        on = (np.abs(dx) <= half) & (down >= rise) & (self.y < foot)
        self.tone(on, v + 0.2 * (down - rise < 1), tones, 0.3)
        if top in ("teeth", "cone"):
            lip = (np.abs(dx) <= half + 1.5) & (down >= -1) & (down < 3)
            self.tone(lip, 0.62 - 0.4 * u - 0.25 * (down >= 2), tones, 0.3)
        if top == "teeth":
            self.tone((np.abs(dx) <= half + 1.5) & (down >= -4) & (down < -1) & ((dx + 100) % 4 < 2.4), 0.6 - 0.4 * u, tones, 0.3)
        if top == "cone":
            roof = tones if roof is None else roof
            high = w * 1.35
            k = (down + high) / high
            r = (half + 2.5) * np.clip(k, 0, 1) ** 1.15
            self.tone((np.abs(dx) <= r) & (down >= -high) & (down < 0), 0.56 - 0.45 * dx / np.maximum(r, 0.6) - 0.16 * ((down + 60) % 3 < 1), roof, 0.3)
            self.line((cx, foot - tall - high - 3), (cx, foot - tall - high), roof[1])
        for i, row in enumerate(windows):
            y, x = foot - tall + row, cx + (-1, 1, 0)[i % 3] * w * 0.14
            if lamp is not None:
                self.glow(x, y + 1, 6, lamp, 0.4)
            self.paint(self.box(x - 0.5, y, x + 0.5, y + 2), tones[0] * 0.6 if lamp is None else lamp)

    def put(self, picture, cx, foot, tones=None, own=0.35, keep=0.0, flip=False, low=0.0, high=1.0):
        """A piece of the forge's, set into the land: its light and dark in the land's own tones, `own` of its colors left. `keep`: how bright and
        warm or strongly colored a pixel must be to stay as it is, for what glows; 0 keeps none. `low`, `high`: how much of the ramp it uses."""
        im = picture.convert("RGBA")
        px = np.array(im)
        ink = (px[..., :3].max(-1) < 14) & (px[..., 3] > 0)
        clear = np.pad(px[..., 3] == 0, 1, constant_values=True)
        px[ink & (clear[:-2, 1:-1] | clear[2:, 1:-1] | clear[1:-1, :-2] | clear[1:-1, 2:])] = 0  # Only the fighters have an outline: with one, scenery stands beside them and not behind.
        im = Image.fromarray(px, "RGBA")
        im = im.crop(im.getbbox())
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        px = np.array(im, float)
        on, c = px[..., 3] > 0, px[..., :3]
        if tones is not None:
            lum = (c @ [0.3, 0.55, 0.15]) / 255
            v = low + (high - low) * np.clip((lum - 0.03) / 0.7, 0, 1) ** 0.75
            mapped = tones[np.clip((v * len(tones)).astype(int), 0, len(tones) - 1)]
            new = mapped * (1 - own) + c * own * (0.45 + 0.4 * v[..., None])
            if keep:
                glows = ((c.max(-1) - c.min(-1)) > 120) & (c.max(-1) > 255 * keep)
                new = np.where(glows[..., None], c, new)
            c = new
        h, w = on.shape
        x0, y0 = int(round(cx - w / 2)), int(round(foot)) - h + 1
        for j in range(max(0, -y0), min(h, self.h - y0)):
            xs = (np.arange(w) + x0) % self.w
            row = on[j]
            self.c[y0 + j, xs[row]], self.a[y0 + j, xs[row]] = c[j][row], 1

    def image(self):
        out = np.concatenate([np.clip(np.round(self.c), 0, 255), np.round(self.a * 255)[..., None]], 2).astype(np.uint8)
        out[self.a <= 0] = 0
        return Image.fromarray(out, "RGBA")


def lost(layers, rows=16, dark=1.0):
    """The top of every layer sinks into one color, the sky's top row (times `dark`): a tall phone fills the screen above with it, and smoke, a trunk or a vault
    that ran on to the picture's edge would end there in a straight line."""
    top = np.array(layers["sky"].convert("RGB").getpixel((0, 0)), float) * dark
    for name in ("sky", "far", "mid"):
        px = np.array(layers[name], float)
        y, x = np.mgrid[:rows, :px.shape[1]]
        much = np.clip(1.06 - y / rows + (BAYER[y % 4, x % 4] * 0.12 if name == "sky" else 0), 0, 1)
        much = np.floor(much * 8 + 0.5) / 8
        much[0] = 1
        px[:rows, :, :3] += (top - px[:rows, :, :3]) * much[..., None]
        px[px[..., 3] <= 0] = 0
        layers[name] = Image.fromarray(np.uint8(np.round(px)), "RGBA")
    return layers


def fog(color, alpha=0.32, seed=3, high=30):
    """Banks of mist that drift past the fighters' feet: three soft steps, thicker below."""
    layer = Layer(SCENE_W, high, seed)
    n = layer.noise(46, 11, 1, 3) * 0.75 + 0.62 * layer.y / high - 0.42
    layer.paint(n > 0.12, ramp(color)[0], np.floor(np.clip(n * 5 + layer.bayer * 0.5, 0, 3)) / 3 * alpha)
    return layer.image()


@lru_cache(None)
def piece(name):
    """One of the forge's own pieces, drawn."""
    from forge_pieces import PIECES
    made = PIECES[name]()
    return made if isinstance(made, Image.Image) else made.draw()


def whole(layers):
    """A land in one picture, as wide as its layers are, with nobody there."""
    out = Image.new("RGBA", (SCENE_W, SKY_H + GROUND_H))
    for name in ("sky", "far", "mid"):
        out.alpha_composite(layers[name])
    for x in range(0, SCENE_W, GROUND_TILE_W):
        out.alpha_composite(layers["ground"], (x, SKY_H))
    out.alpha_composite(layers["fog"], (0, SKY_H - 22))
    return out
