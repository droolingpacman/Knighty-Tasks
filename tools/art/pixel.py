"""Shared pixel-art drawing tools for the art scripts in this folder.

A Canvas is a grid of palette keys (single characters). Drawing works in
keys; `image()` turns them into real colors at the end. That keeps every
sprite on a small, consistent palette.
"""

import math

from PIL import Image

# Colors shared by everything. Scripts can add their own on top.
BASE_PALETTE = {
    "O": "#0b0c10",  # outline / darkest
    "c": "#4fd1e0",  # system cyan glow
    "C": "#c8f7fc",  # cyan glint
}

# 4x4 Bayer matrix for ordered dithering (values 0..15).
BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def hex_rgba(h, alpha=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), alpha)


def dither(x, y, t):
    """True if pixel (x, y) should use the 'next' color at blend amount t (0..1)."""
    return t * 16 > BAYER4[y % 4][x % 4] + 0.5


class Canvas:
    def __init__(self, w, h, palette):
        self.w, self.h = w, h
        self.palette = {**BASE_PALETTE, **palette}
        self.px = [[None] * w for _ in range(h)]

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def set(self, x, y, c, wrap=False):
        x, y = int(round(x)), int(round(y))
        if wrap:
            x %= self.w
        if 0 <= x < self.w and 0 <= y < self.h and c:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c, wrap=False):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, c, wrap)

    def line(self, a, b, c, width=1, wrap=False):
        """Bresenham line; width > 1 stamps a small square brush."""
        x0, y0 = int(round(a[0])), int(round(a[1]))
        x1, y1 = int(round(b[0])), int(round(b[1]))
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        lo = -(width // 2)
        while True:
            for oy in range(lo, lo + width):
                for ox in range(lo, lo + width):
                    self.set(x0 + ox, y0 + oy, c, wrap)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def polygon(self, pts, c, wrap=False):
        """Fills pixels whose centers are inside the polygon."""
        ys = [p[1] for p in pts]
        for y in range(int(math.floor(min(ys))), int(math.ceil(max(ys))) + 1):
            cy = y + 0.5
            xs = []
            for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                if (y0 <= cy < y1) or (y1 <= cy < y0):
                    xs.append(x0 + (cy - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[i] - 0.5)), int(math.floor(xs[i + 1] - 0.5)) + 1):
                    self.set(x, y, c, wrap)

    def circle(self, cx, cy, r, c):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.set(x, y, c)

    def blit(self, rows, x, y, flip=False):
        for j, row in enumerate(rows):
            if flip:
                row = row[::-1]
            for i, ch in enumerate(row):
                if ch != ".":
                    self.set(x + i, y + j, ch)

    def outline(self, color="O", skip=()):
        """Adds a 1px outline around every filled shape (4-neighbour)."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        n = self.get(x + dx, y + dy)
                        if n not in (None, color) and n not in skip:
                            add.append((x, y))
                            break
        for x, y in add:
            self.px[y][x] = color

    def recolor_where(self, fn):
        """fn(x, y, key) -> new key or None to keep."""
        for y in range(self.h):
            for x in range(self.w):
                k = self.px[y][x]
                if k is not None:
                    n = fn(x, y, k)
                    if n:
                        self.px[y][x] = n

    def image(self, alpha=None):
        """alpha: optional {key: 0..255} for semi-transparent keys (e.g. fog)."""
        alpha = alpha or {}
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                k = self.px[y][x]
                if k:
                    img.putpixel((x, y), hex_rgba(self.palette[k], alpha.get(k, 255)))
        return img


def sheet(frames):
    w, h = frames[0].size
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f, (i * w, 0))
    return img


def preview(rows, path, scale=6, bg="#2a2530"):
    """Saves a scaled-up grid: one row of frames per entry in `rows`."""
    fw, fh = rows[0][0].size
    w = fw * max(len(r) for r in rows)
    prev = Image.new("RGBA", (w, fh * len(rows)), hex_rgba(bg))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            prev.alpha_composite(f, (i * fw, j * fh))
    prev.resize((prev.width * scale, prev.height * scale), Image.NEAREST).save(path)
