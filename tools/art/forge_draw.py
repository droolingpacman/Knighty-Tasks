"""The forge's pencil: flat planes and ink lines laid down by hand, for what mustn't look sculpted, above all a face.

A Sheet is a small picture in layers. Each plane is an outline filled with one tone of a material, each line a pixel
wide. Edges are broken up a little, as a hand would leave them. Coordinates are pixels, x to the right and y down.
"""

import numpy as np
from PIL import Image

from forge import MATERIALS, OUTLINE, _noise, smooth


def outlined(picture):
    """The heavy dark line round a layer, as the forge gives a sculpture."""
    a = np.array(picture)
    h, w = a.shape[:2]
    full = np.pad(a[..., 3] > 0, 1)
    near = np.max([full[1 + j:h + 1 + j, 1 + i:w + 1 + i] for j in (-1, 0, 1) for i in (-1, 0, 1)], 0)
    a[near & (a[..., 3] == 0)] = (*OUTLINE, 255)
    return Image.fromarray(a)


class Sheet:
    def __init__(self, w, h, material, rough=0.7, seed=0, zoom=1.0):
        self.w, self.h, self.material, self.zoom = w, h, material, zoom  # zoom: the coordinates are for a sheet this much smaller.
        self.color, self.under, self.move = np.zeros((h, w, 3), int), None, (0, 0)
        self.on = np.zeros((h, w), bool)
        n = 4
        yy, xx = np.mgrid[0:h * n, 0:w * n] / n + 0.5 / n
        self.n, self.p = n, np.stack([xx.ravel(), yy.ravel()], 1)
        y, x = np.mgrid[0:h, 0:w]
        q = np.stack([x.ravel(), y.ravel(), np.zeros(w * h)], 1).astype(float)
        off = np.stack([_noise(q, 2.2, seed) - 0.5, _noise(q, 2.2, seed + 7) - 0.5], 1).reshape(h, w, 2)
        self.wander = rough * off.repeat(n, 0).repeat(n, 1).reshape(-1, 2) * 2  # Whole pixels wander, not parts of them.

    @classmethod
    def over(cls, picture, material, on=(), rough=0.7, seed=0, move=(0, 0)):
        """A sheet laid over a finished picture, to ink over a sculpture: it draws only where that has the colors of the
        materials `on` (and their dark lines), so it can't smear what lies in front. `move` shifts all that's drawn."""
        a = np.array(picture.convert("RGBA"))
        self = cls(a.shape[1], a.shape[0], material, rough, seed)
        ramp = np.concatenate([np.array(MATERIALS[m].tones, int) for m in on] + [np.array([OUTLINE], int)])
        self.on = (np.abs(a[..., None, :3].astype(int) - ramp).sum(-1).min(-1) < 10) & (a[..., 3] > 0)
        full = np.pad(a[..., 3] > 0, 1)
        self.on &= full[:-2, 1:-1] & full[2:, 1:-1] & full[1:-1, :-2] & full[1:-1, 2:]  # Never its outline.
        self.color, self.under, self.move = a[..., :3].astype(int), a[..., 3], move
        return self

    def _tone(self, tone, material):
        return OUTLINE if tone == "ink" else MATERIALS[material or self.material].tones[tone]

    def _inside(self, points, rough):
        p = self.p + (self.wander if rough else 0)
        n, (x0, y0), (x1, y1) = self.n, np.min(points, 0) - 3, np.max(points, 0) + 3  # Only the pixels round it.
        box = np.s_[max(0, int(y0)):max(0, int(y1) + 1), max(0, int(x0)):max(0, int(x1) + 1)]
        out = np.zeros((self.h, self.w), bool)
        p = p.reshape(self.h, n, self.w, n, 2)[box[0], :, box[1]]
        rows, columns = p.shape[0], p.shape[2]
        x, y = p.reshape(-1, 2).T
        hit = np.zeros(len(x), bool)
        for (ax, ay), (bx, by) in zip(points, points[-1:] + points[:-1]):
            if ay != by:
                hit ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
        out[box] = hit.reshape(rows, n, columns, n).mean((1, 3)) >= 0.5
        return out

    def _at(self, x, y):
        return x * self.zoom + self.move[0], y * self.zoom + self.move[1]

    def plane(self, points, tone, material=None, round_=False, rough=True, only=True):
        """A flat patch. `only`: not past what's been drawn so far (the first one is the whole shape: only=False)."""
        points = [self._at(x, y) for x, y in points]
        at = self._inside(smooth(points) if round_ else points, rough)
        if only:
            at &= self.on
        self.on |= at
        self.color[at] = self._tone(tone, material)
        return self

    def line(self, points, tone="ink", material=None, under=None):
        """A line a pixel wide, thinner than any plane. `under`: a second one in that tone below it, as light catches the
        lip of a crease."""
        points = [self._at(x, y) for x, y in points]
        for step, t in ((1, under), (0, tone)):
            if t is None:
                continue
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                k = int(max(abs(bx - ax), abs(by - ay))) + 1
                for x, y in zip(np.linspace(ax, bx, k + 1), np.linspace(ay, by, k + 1)):
                    x, y = int(x), int(y) + step
                    if 0 <= x < self.w and 0 <= y < self.h and self.on[y, x]:
                        self.color[y, x] = self._tone(t, material)
        return self

    def shade(self, points, by, material=None, rough=True):
        """Moves what's drawn there `by` tones along its material: one big light or shadow over all the small strokes."""
        ramp = np.array(MATERIALS[material or self.material].tones, int)
        at = self._inside([self._at(x, y) for x, y in points], rough) & self.on
        far = np.abs(self.color[at][:, None] - ramp).sum(-1)
        tone, mine = far.argmin(1), far.min(1) < 10
        self.color[at] = np.where(mine[:, None], ramp[np.clip(tone + by, 0, len(ramp) - 1)], self.color[at])
        return self

    def grit(self, amount=0.3, material=None, seed=0):
        """Breaks up where one tone meets the next, in clusters of a few pixels: the grain of worked pixels, for skin and hide."""
        ramp = np.array(MATERIALS[material or self.material].tones, int)
        far = np.abs(self.color[:, :, None] - ramp).sum(-1)
        tone = np.where((far.min(-1) < 10) & self.on, far.argmin(-1), -1)
        y, x = np.mgrid[0:self.h, 0:self.w]
        chance = _noise(np.stack([x.ravel(), y.ravel(), np.full(x.size, seed)], 1).astype(float), 1.5, seed + 31).reshape(tone.shape)
        for dy, dx, low, high in ((0, 1, 0, 0.5), (0, -1, 0, 0.5), (1, 0, 0.5, 1), (-1, 0, 0.5, 1)):  # Takes the tone of the pixel beside it.
            near = np.roll(tone, (dy, dx), (0, 1))
            some = (chance > low) & (chance < high) if amount >= 1 else np.abs(chance - (low + high) / 2) < amount / 8
            at = some & (tone >= 0) & (near >= 0) & (np.abs(near - tone) == 1)
            self.color[at] = ramp[near[at]]
        return self

    def dots(self, spots, tone, material=None):
        for x, y in [tuple(int(c) for c in self._at(*spot)) for spot in spots]:
            if self.on[y, x]:
                self.color[y, x] = self._tone(tone, material)
        return self

    def image(self):
        seen = self.on * 255 if self.under is None else self.under
        out = np.concatenate([self.color, seen[..., None]], 2).astype(np.uint8)
        return Image.fromarray(out, "RGBA")
