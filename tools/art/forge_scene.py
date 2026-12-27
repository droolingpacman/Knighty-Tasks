"""The forge's kit for lands: skies, hills, peaks, cliffs, trees, walls and light, painted straight into a land's layers.

Everything is lit from the upper left like the rest of the forge's work, in the few hard tones of a `ramp`, and wraps round at the sides so a layer tiles.
Where tones meet they're broken up a little (`dith`), never netted all over. forge_lands.py is what uses it.
"""

import math
from functools import lru_cache

import numpy as np
from PIL import Image

from pixel import BAYER4
from world import GROUND_H, GROUND_TILE_W, SCENE_W, SKY_H

BAYER = (np.array(BAYER4) + 0.5) / 16 - 0.5  # -0.5..0.5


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
        self.bayer = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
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

    # --- Light and air

    def glow(self, cx, cy, r, color, strength=0.6, squash=1.0, steps=6):
        """Light in the air round something, in soft steps: see-through color, never a net of dots."""
        d = np.hypot(self.dx(cx), (self.y - cy) / squash) / r
        t = strength * np.clip(1 - d, 0, 1) ** 1.6
        self.paint(d < 1, color, np.clip(np.floor(t * steps / strength + 0.5 + self.bayer * 0.5), 0, steps) / steps * strength)

    def lit(self, cx, cy, r, color, strength=0.5, squash=1.0, steps=5):
        """The same light, but only on what's there: a wall by a fire."""
        d = np.hypot(self.dx(cx), (self.y - cy) / squash) / r
        t = np.clip(np.floor(np.clip(1 - d, 0, 1) * steps + 0.5 + self.bayer * 0.6), 0, steps) / steps * strength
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
        self.tone(self.a >= 0, t * 0.9999, tones, dith)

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
        v = 0.78 - 0.2 * (dx + dy) / r * 0.7 - 0.4 * np.clip(np.hypot(dx, dy) / r - 0.8, 0, 1)
        if craters:
            v = v - 0.28 * (self.noise(r * 0.5, r * 0.45, 91, 2) > 0.62) * (np.hypot(dx, dy) < r * 0.8)
        self.tone(on & (np.hypot(dx - phase * r, dy) > r * 0.96 if phase else on), v, tones, 0.3)

    def clouds(self, y0, y1, tones, cover=0.56, sx=60, sy=9, seed=5, under=False, alpha=1.0):
        """Banks of cloud between two rows, light along their tops, or their bellies when the light is `under` them."""
        n = self.noise(sx, sy, seed, 3)
        n = n - 0.25 * np.clip((y0 + 6 - self.y) / 8, 0, 1) - 0.25 * np.clip((self.y - y1 + 6) / 8, 0, 1)
        k = 3 if not under else -3
        beyond = n[np.clip(np.arange(self.h) - k, 0, self.h - 1)]  # What's above a pixel, or below it.
        v = 0.42 + (n - beyond) * 5.5 + (n - cover) * 0.8
        on = (n > cover) & (self.y > y0 - 6) & (self.y < y1 + 6)
        on &= np.roll(on, 1, 0) | np.roll(on, -1, 0)  # A bank one row thick is a scratch.
        self.tone(on, v, tones, 0.5, alpha)

    # --- Land

    def hills(self, height, tones, rough=0.4, seed=11, rim=0.25, light=2.2, fall=0.2):
        """A mass from the line `height` (rows above the bottom, a number a column) down: lit where it slopes to the left, rough all over."""
        height = np.asarray(height, float)
        soft = sum(np.roll(height, k) for k in range(-4, 5)) / 9
        slope = (np.roll(soft, -3) - np.roll(soft, 3)) / 6
        down = self.y - (self.h - height)
        v = 0.42 + light * 0.2 * np.clip(slope, -1, 1) + (self.noise(9, 4, seed, 2) - 0.5) * rough + rim * np.clip(1 - down / 2.5, 0, 1) - fall * np.clip(down / (height.max() + 1), 0, 1)
        self.tone(down >= 0, v, tones)

    def peak(self, cx, tall, wide, rock, snow=None, snowline=0.5, foot=None, seed=0, steep=0.95):
        """A mountain: one long ridge from its top wandering down, light on the left of it and shade on the right, with smaller ridges running off both."""
        foot = self.h if foot is None else foot
        dx, down = self.dx(cx), self.y - (foot - tall)
        t = np.clip(down / tall, 0, 1.4)
        edge = self.noise(1e6, 5, seed + 1, 2)[:, :1], self.noise(1e6, 5, seed + 2, 2)[:, :1]
        half = wide * np.maximum(t, 0) ** steep
        on = (down >= 0) & (self.y < foot) & (dx > -half * (0.86 + 0.28 * edge[0]) - 0.6) & (dx < half * (0.86 + 0.28 * edge[1]) + 0.6)
        ridge = wide * 0.55 * t * (self.noise(1e6, 16, seed + 3, 2)[:, :1] - 0.45)
        left = dx < ridge
        run = np.where(left, dx + down * 0.75, dx - down * 0.75)  # The way its sides fall.
        small = self._along(run, 7, seed + 4) * 0.62 + self._along(run + down * 0.3, 3.4, seed + 5) * 0.38
        v = np.where(left, 0.66, 0.24) + (small - 0.5) * 0.62 + 0.14 * (np.abs(dx - ridge) < 1.1) - 0.1 * t
        self.tone(on, v, rock, 0.35)
        if snow is not None:
            high = t + (small - 0.5) * 0.75 + (self.noise(7, 6, seed + 6) - 0.5) * 0.25 + np.where(left, 0, 0.1)
            self.tone(on & (high < snowline), v + 0.12, snow, 0.35)

    def _along(self, u, scale, seed):
        """Noise along one number a pixel, 0 to 1."""
        grid = np.random.default_rng((self.seed, seed)).random(512)
        f = u / scale + 200
        i = np.floor(f).astype(int)
        t = f - i
        t = t * t * (3 - 2 * t)
        return grid[i % 512] * (1 - t) + grid[(i + 1) % 512] * t

    def cliff(self, x0, x1, tall, tones, seed=0, foot=None, columns=7, strata=9, lean=5, broken=5):
        """A wall of rock: standing columns each turned its own way, beds running across them, a broken top and rubble at the foot."""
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
        face = g.uniform(-0.17, 0.17, 62)[which] - 0.16 * dx / half
        bed = down + g.uniform(0, 5, 62)[which] + (self.noise(26, 1e6, seed + 3) - 0.5) * 5 + (self.noise(6, 1e6, seed + 4) - 0.5) * 2
        level = np.floor(bed / strata)
        v = 0.55 + face + (np.random.default_rng((self.seed, seed, 9)).random(80)[level.astype(int) % 80] - 0.5) * 0.2
        v = v + 0.2 * (bed % strata < 1) - 0.2 * (bed % strata >= strata - 1) + (self.noise(5, 3, seed + 5, 2) - 0.5) * 0.3
        v = v - 0.28 * (near < 0.55) + 0.28 * np.clip(1 - (down - drop) / 2, 0, 1) - 0.16 * down / tall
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

        trunk, cx = [], x
        for i in range(6):
            t = i / 5
            trunk.append((cx, foot - tall * bare * t, r * (1.0 - 0.32 * t) * (1.3 if i == 0 else 1)))
            cx += lean * tall / 12 + g.uniform(-1, 1) * r * 0.35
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

    def island(self, cx, y, wide, deep, tones, top, seed=0):
        """A piece of ground torn loose and hanging in the air: flat above, its rock running down to a few broken points."""
        dx, down = self.dx(cx), self.y - y
        u = np.abs(dx) / (wide / 2)
        ends = deep * np.clip(1 - u, 0, 1) ** 0.75 * (0.55 + 0.75 * self._along(dx, 4.5, seed + 1))
        rock = self._along(dx + down * 0.25, 4, seed + 2) * 0.6 + self._along(dx - down * 0.3, 2.2, seed + 3) * 0.4
        v = 0.5 - 0.24 * dx / (wide / 2) + (rock - 0.5) * 0.6 - 0.3 * down / deep
        self.tone((u <= 1) & (down >= 0) & (down <= ends + 1), v, tones, 0.3)
        self.tone((u <= 1 + 1.5 / wide) & (down >= -1.5) & (down < 1 + 1.5 * self._along(dx, 2.5, seed + 4)), 0.7 - 0.25 * dx / wide - 0.2 * (down > 0), top, 0.3)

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
