"""Draws the skill effect sheets used by the battle view.

Run from the project root:
    python3 tools/art/fx.py [--preview out.png]

Writes assets/sprites/fx/{slash,burst,aura}.png: one row of 48x48 frames
each. They are drawn in white and greys so the game can tint them to the
skill's grade color with `modulate`.
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, dither, preview, sheet

SIZE = 48
PAL = {"W": "#ffffff", "w": "#d8d8d8", "g": "#9a9a9a", "G": "#5a5a5a"}


def slash_frame(i, n=5):
    """A crescent swipe that sweeps top to bottom, thinning as it fades."""
    cv = Canvas(SIZE, SIZE, PAL)
    t = (i + 1) / n
    end = min(80.0, -80 + 260 * t)                   # leading edge angle
    start = -80 + 155 * max(0.0, (t - 0.4) / 0.6)    # trailing edge catches up
    thick = 7 * (1 - t) + 2
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x + 0.5 - 12, y + 0.5 - 24
            r = math.hypot(dx, dy)
            a = math.degrees(math.atan2(dy, dx))
            if start <= a <= end and 22 - thick <= r <= 22:
                k = (a - start) / max(1.0, end - start)    # 0 at tail, 1 at head
                if r > 21:
                    cv.set(x, y, "W")
                elif k > 0.55:
                    cv.set(x, y, "w")
                elif dither(x, y, k * 1.6):
                    cv.set(x, y, "g")
    return cv.image()


def burst_frame(i, n=5):
    """An expanding ring with spikes, for area attacks."""
    cv = Canvas(SIZE, SIZE, PAL)
    t = (i + 1) / n
    r_out = 6 + 17 * t
    width = 4 * (1 - t) + 1.2
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x + 0.5 - 24, y + 0.5 - 24
            r = math.hypot(dx, dy)
            if r_out - width <= r <= r_out:
                cv.set(x, y, "W" if r > r_out - 1.2 else "w")
            elif r < r_out - width and i < 2 and dither(x, y, 0.7 - r / r_out):
                cv.set(x, y, "g")        # hot center on the first frames
    for k in range(8):                   # spikes thrown outward
        a = math.radians(k * 45 + 22.5 * (i % 2))
        r0, r1 = r_out * 0.6, r_out + 4 * (1 - t) + 2
        cv.line((24 + math.cos(a) * r0, 24 + math.sin(a) * r0),
                (24 + math.cos(a) * r1, 24 + math.sin(a) * r1), "W" if t < 0.7 else "g")
    return cv.image()


SPARKS = [(11, 0.0), (16, 0.35), (22, 0.7), (28, 0.15), (35, 0.5), (13, 0.85), (32, 0.25), (25, 0.6)]


def aura_frame(i, n=4):
    """A looping column of rising sparks and a ground ring, for buffs."""
    cv = Canvas(SIZE, SIZE, PAL)
    for y in range(40, 46):              # ground ellipse, as wide as the chibi hero
        for x in range(8, 40):
            e = ((x + 0.5 - 24) / 15) ** 2 + ((y + 0.5 - 43) / 3) ** 2
            if 0.55 <= e <= 1.0:
                cv.set(x, y, "w" if y > 42 else "g")
    for x, phase in SPARKS:              # sparks rise and loop
        p = (phase + i / n) % 1.0
        y = 42 - p * 28
        key = "W" if p < 0.5 else ("w" if p < 0.8 else "g")
        cv.set(x, y, key)
        cv.set(x, y + 1, key)
        if p < 0.6:
            cv.set(x, y + 2, "g")
    return cv.image()


SHEETS = {"slash": (slash_frame, 5), "burst": (burst_frame, 5), "aura": (aura_frame, 4)}


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "fx"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, (fn, n) in SHEETS.items():
        frames = [fn(i, n) for i in range(n)]
        sheet(frames).save(out / f"{name}.png")
        rows.append(frames)
    print("wrote", len(rows), "fx sheets to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview(rows, path, scale=4)
        print("wrote", path)


if __name__ == "__main__":
    main()
