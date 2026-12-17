"""Draws the skill effect sheets used by the battle view.

Run from the project root:
    python3 tools/art/fx.py [--preview out.png]

Writes assets/sprites/fx/{slash,burst,aura,death,spark}.png: one row of 48x48 frames
each. Slash, burst and aura are drawn in white and greys so the game can tint
them to the skill's grade color with `modulate`; death (an enemy bursting into
red bits and spark streaks) is in full color. Spark is the small flash of a
blow that doesn't kill.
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


SPARKS = [(6, 0.0), (14, 0.35), (22, 0.7), (30, 0.15), (38, 0.5), (11, 0.85), (34, 0.25), (26, 0.6)]


def aura_frame(i, n=4):
    """A looping column of rising sparks and a ground ring, for buffs."""
    cv = Canvas(SIZE, SIZE, PAL)
    for y in range(40, 46):              # ground ellipse
        for x in range(2, 46):
            e = ((x + 0.5 - 24) / 22) ** 2 + ((y + 0.5 - 43) / 3) ** 2
            if 0.55 <= e <= 1.0:
                cv.set(x, y, "w" if y > 42 else "g")
    for x, phase in SPARKS:              # sparks rise and loop
        p = (phase + i / n) % 1.0
        y = 42 - p * 40
        key = "W" if p < 0.5 else ("w" if p < 0.8 else "g")
        cv.set(x, y, key)
        cv.set(x, y + 1, key)
        if p < 0.6:
            cv.set(x, y + 2, "g")
    return cv.image()


DEATH_PAL = {"R": "#ff4a3a", "r": "#c0261c", "d": "#6e1410", "Y": "#fff2b0", "y": "#ffc04a"}
# Bits thrown out when an enemy dies: (angle in degrees, speed, size, color). Fixed, so the sheet is stable.
BITS = [(-150, 15, 2, "R"), (-120, 19, 1, "r"), (-100, 13, 2, "R"), (-75, 20, 1, "R"), (-55, 16, 2, "r"),
    (-30, 18, 1, "R"), (-10, 14, 2, "d"), (15, 17, 1, "r"), (165, 18, 1, "R"), (-165, 12, 2, "d"),
    (-135, 22, 1, "R"), (-88, 23, 1, "r"), (-42, 21, 2, "R"), (190, 14, 1, "r"), (-5, 11, 1, "R"),
    (-112, 9, 2, "r")]
STREAKS = [-160, -115, -70, -25, 20, 160]


def death_frame(i, n=6):
    """An enemy bursting: a flash, spark streaks shooting out, then red bits that arc and fall."""
    cv = Canvas(SIZE, SIZE, {**PAL, **DEATH_PAL})
    cx, cy = 24, 26
    t = (i + 1) / n
    if i == 0:                           # the flash
        cv.circle(cx, cy, 6, "Y")
        cv.circle(cx, cy, 3, "W")
    if i < 3:                            # spark streaks: long and fast, gone by frame 3
        for k, a in enumerate(STREAKS):
            r0, r1 = 4 + 9 * i, 10 + 11 * i + 2 * (k % 2)
            c = "W" if i == 0 else ("Y" if i == 1 else "y")
            cv.line((cx + math.cos(math.radians(a)) * r0, cy + math.sin(math.radians(a)) * r0),
                (cx + math.cos(math.radians(a)) * r1, cy + math.sin(math.radians(a)) * r1), c)
    for a, speed, size, c in BITS:       # bits fly out and fall under gravity
        x = cx + math.cos(math.radians(a)) * speed * t * 1.2
        y = cy + math.sin(math.radians(a)) * speed * t * 1.2 + 22 * t * t
        if i >= n - 2 and (int(a) + i) % 3 == 0:
            continue                     # some fade early
        key = "d" if i == n - 1 else c
        cv.rect(int(x), int(y), int(x) + size, int(y) + size, key)  # 2-3 px chunks
    return cv.image()


def spark_frame(i, n=3):
    """A four-point star where a blow lands: bright, then thin, then a few specks."""
    cv = Canvas(SIZE, SIZE, PAL)
    c = 24
    arm = [7, 10, 0][i]
    if i < 2:
        for dx, dy in ((1, 0), (0, 1)):
            cv.line((c - dx * arm, c - dy * arm), (c + dx * arm, c + dy * arm), "W" if i == 0 else "w")
        d = arm // 2
        cv.line((c - d, c - d), (c + d, c + d), "w" if i == 0 else "g")
        cv.line((c - d, c + d), (c + d, c - d), "w" if i == 0 else "g")
        if i == 0:
            cv.rect(c - 1, c - 1, c + 1, c + 1, "W")
    else:
        for x, y in ((c - 9, c - 2), (c + 8, c + 3), (c + 2, c - 9), (c - 3, c + 8)):
            cv.set(x, y, "g")
    return cv.image()


SHEETS = {"slash": (slash_frame, 5), "burst": (burst_frame, 5), "aura": (aura_frame, 4), "death": (death_frame, 6),
          "spark": (spark_frame, 3)}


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
