"""Draws one effect sheet per skill, and the status markers shown on enemies.

Run from the project root:
    python3 tools/art/skill_fx.py [--preview out.png]

Writes assets/sprites/fx/skills/<id>.png (one row of square frames: 48x48, 64x64
for the big ones, 96x96 for Cleave's long arc, 128x128 for Battle Cry's, 32x32 for Void Heart's, 24x24 for the dagger) and assets/sprites/fx/status.png (8x8 markers: bleed, burn,
stun, armor break, two frames each). Every sheet is in full color, built on the
skill's grade color (Balance.GRADE_COLORS: Rusted grey, Iron green, Steel blue,
Moonsteel violet, Ashen amber, Abyssal red) with an accent of its own, so the
game plays them untinted. Where each plays (on the target, on the knight, under
him) is decided by BattleView.SKILL_FX.
"""

import math
import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, dither, hex_rgba, sheet

# Shared keys: white, and a dark outline-ish shade. Each sheet adds its own.
WHITE = {"W": "#ffffff"}


def polar(cx, cy, r, deg):
    a = math.radians(deg)
    return cx + math.cos(a) * r, cy + math.sin(a) * r


def band(cv, cx, cy, r0, r1, a0, a1, key_fn, sy=1.0):
    """Fills the ring between radii r0..r1 and angles a0..a1 (degrees, may wrap past 180).
    key_fn(k, r) gets k = 0 at a0 .. 1 at a1 and returns a key or None. `sy` squashes it."""
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = x + 0.5 - cx, (y + 0.5 - cy) / sy
            r = math.hypot(dx, dy)
            if not r0 <= r <= r1:
                continue
            a = math.degrees(math.atan2(dy, dx))
            while a < a0:
                a += 360
            if a <= a1:
                key = key_fn((a - a0) / max(a1 - a0, 1e-6), (r - r0) / max(r1 - r0, 1e-6), x, y)
                if key:
                    cv.set(x, y, key)


def ring(cv, cx, cy, r, w, key, sy=1.0):
    band(cv, cx, cy, r - w, r, -180, 180, lambda k, q, x, y: key, sy)


def spark4(cv, x, y, arm, key, core="W"):
    cv.line((x - arm, y), (x + arm, y), key)
    cv.line((x, y - arm), (x, y + arm), key)
    cv.set(x, y, core)


# --- Rusted (grey steel, rust and blood) --------------------------------------

RUST = {**WHITE, "s": "#d8dce2", "m": "#9aa0a8", "d": "#5a5e66", "r": "#d0402c", "R": "#7a1418"}


def cleave(i, n):
    """A plain steel arc from overhead round to the ground, long enough for two enemies in line, a few drops of blood after it."""
    cv = Canvas(96, 96, RUST)
    t = (i + 1) / n
    head = -100 + 165 * min(1.0, t * 1.7)
    tail = -100 + 165 * max(0.0, (t - 0.3) / 0.7)
    thick = 11 * (1 - t) + 2

    def key(k, q, x, y):
        edge = 4 * k * (1 - k)                       # tapers to a point at both ends
        if q < 1 - 0.95 * edge:
            return None
        if q > 0.8:
            return "W" if k > 0.4 else "s"
        return "s" if k > 0.6 else ("m" if dither(x, y, 0.3 + k) else None)
    band(cv, 14, 50, 66 - thick, 66, tail, head, key, sy=0.55)
    if 2 <= i < n - 1:
        for a, r in ((8, 40), (22, 56), (34, 48)):
            x, y = polar(14, 50, r, a)
            y = 50 + (y - 50) * 0.6 + (i - 2) * 4
            cv.rect(x, y, x + 1, y + 1, "r" if i < 4 else "R")
    return cv.image()


def lunge(i, n):
    """A thrust: a long point of light shooting forward on speed lines, a flash at the tip."""
    cv = Canvas(48, 48, RUST)
    t = (i + 1) / n
    tip = 10 + 34 * min(1.0, t * 1.6)
    back = max(2, tip - 26 + 18 * t)
    cv.polygon([(back, 21.5), (tip - 5, 20.5), (tip, 24), (tip - 5, 27.5), (back, 26.5)], "s")
    cv.line((back + 2, 24), (tip - 1, 24), "W")
    for k, y in enumerate((15, 19, 29, 33)):         # speed lines trailing behind
        x1 = tip - 8 - 6 * (k % 2)
        cv.line((max(0, x1 - 14 * (1 - t) - 6), y), (x1, y), "m" if k % 2 else "d")
    if i in (1, 2):
        spark4(cv, int(tip), 24, 5 if i == 1 else 3, "s")
    if i >= 3:
        for k in range(5):
            x, y = polar(tip, 24, 3 + 6 * (t - 0.5), -60 + k * 30)
            cv.set(x, y, "m")
    return cv.image()


def heavy_blow(i, n):
    """A ground-shaking smash: a star of impact, cracks running out, dust thrown up."""
    cv = Canvas(48, 48, {**RUST, "b": "#8a7a68", "B": "#5a4c40"})
    t = (i + 1) / n
    cx, cy = 24, 30
    if i == 0:
        cv.circle(cx, cy, 7, "s")
        cv.circle(cx, cy, 4, "W")
    for k, a in enumerate((-160, -125, -90, -55, -20)):   # impact rays upward
        if i < 3:
            r0, r1 = 4 + 6 * i, 10 + 8 * i + 3 * (k % 2)
            cv.line(polar(cx, cy, r0, a), polar(cx, cy, r1, a), "W" if i == 0 else "s")
    for side in (-1, 1):                 # cracks along the ground
        x, y = cx, 40
        for s in range(int(2 + 5 * min(1.0, t * 1.5))):
            nx, ny = x + side * 3, y + (1 if s % 2 else -1) * 0.6
            cv.line((x, y), (nx, ny), "d")
            x, y = nx, ny
    for k in range(7):                   # dust puffs rolling out
        side = -1 if k % 2 else 1
        x = cx + side * (6 + 14 * t + k)
        y = 40 - 3 * math.sin(math.pi * min(1.0, t + k * 0.05)) - k % 3
        if i >= 1:
            cv.circle(x, y, 2.4 * (1 - t) + 1, "b" if t < 0.7 else "B")
    return cv.image()


def thrown_dagger(i, n):
    """A small dagger turning over in flight, a short streak behind it."""
    cv = Canvas(24, 24, {**RUST, "b": "#6a4a30"})
    a = -40 + 40 * i / (n - 1)
    cv.line(polar(12, 12, 8, a), polar(12, 12, -1, a), "s", width=2)
    cv.line(polar(12, 12, 9, a), polar(12, 12, 2, a), "W")
    cv.line(polar(12, 12, -2, a), polar(12, 12, -6, a), "b", width=2)
    cv.line(polar(12, 12, -1, a - 60), polar(12, 12, -3, a + 60), "d")
    cv.line((0, 9), (3, 9), "m")
    cv.line((0, 14), (2, 14), "d")
    return cv.image()


# --- Iron (green) -------------------------------------------------------------

IRON = {**WHITE, "l": "#b0f0a8", "g": "#5fbf5a", "G": "#2e6a2a", "y": "#e8f8a0"}


def second_wind(i, n):
    """Gusts of green wind spiralling up around the knight, leaves riding them."""
    cv = Canvas(48, 48, IRON)
    t = i / n
    for k in range(3):
        ph = t * 360 + k * 120
        for s in range(26):
            a = ph + s * 13
            y = 44 - s * 1.5
            r = 15 - s * 0.25
            x = 24 + math.cos(math.radians(a)) * r
            front = math.sin(math.radians(a)) > 0
            if s < 22 and (s + i) % 9 != 0:
                key = ("W" if s > 14 else "l") if front else ("g" if s > 6 else "G")
                cv.rect(x, y, x + 1, y, key)
        lx, ly = 24 + math.cos(math.radians(ph + 300)) * 9, 40 - ((t * 40 + k * 13) % 36)
        cv.rect(lx, ly, lx + 1, ly, "y")
        cv.set(lx + 1, ly - 1, "g")
    return cv.image()


def whirlwind(i, n):
    """Two steel arcs chasing round him, two enemies wide, bolder as he gathers speed; a faint green wind inside."""
    cv = Canvas(136, 136, {**IRON, "s": "#d8dce2", "m": "#9aa0a8"})
    t = i / (n - 1)
    rot = i * 360 * 4 / n                            # four turns, one to a round of hits
    for k in range(2):
        a0 = rot + k * 180

        def key(kk, q, x, y):
            back = y < 68                            # the far side of the ring is behind him: fainter
            if q < 1 - (0.35 + 0.65 * t) * kk:
                return None
            if back and not dither(x, y, 0.35 + 0.3 * t):
                return None
            return "W" if kk > 0.75 and not back else ("s" if kk > 0.4 else "m")
        band(cv, 68, 68, 44, 65, a0, a0 + 100 + 40 * t, key, sy=0.32)
    for k in range(3):
        a0 = rot * 0.8 + k * 120
        band(cv, 68, 68, 34, 40, a0, a0 + 60, lambda kk, q, x, y: "g" if dither(x, y, kk * 0.7) else None, sy=0.32)
    return cv.image()


def vigil(i, n):
    """A steady watch: a ring on the ground, a light going round it like a sentry on his rounds (loops)."""
    cv = Canvas(48, 48, IRON)
    band(cv, 24, 42, 16, 20, -180, 180, lambda k, q, x, y: "g" if y >= 42 else "G", sy=0.25)
    for k in range(2):                               # two lights, half a round apart, each with a tail
        a = 180 * k + 180 * i / n
        band(cv, 24, 42, 15, 20, a - 50, a, lambda kk, q, x, y: "W" if kk > 0.7 else "l", sy=0.25)
        x, y = polar(24, 42, 18, a)
        y = 42 + (y - 42) * 0.25
        cv.line((x, y - 4), (x, y), "l")
        cv.set(x, y - 5, "W")
    return cv.image()


def shoulder_bash(i, n):
    """A blunt impact: a short burst, a ring of pushed air and a little dust. No blade in it."""
    cv = Canvas(48, 48, {**IRON, "s": "#d8dce2", "m": "#9aa0a8", "b": "#8a7a68"})
    t = (i + 1) / n
    if i < 2:
        cv.circle(20, 24, 6 - 2 * i, "s")
        cv.circle(20, 24, 3 - i, "W")
    band(cv, 14, 24, 8 + 16 * t - 2, 8 + 16 * t, -55, 55,
         lambda k, q, x, y: ("W" if i < 2 else "m") if t < 0.7 or dither(x, y, 0.5) else None)
    for k, a in enumerate((-50, -18, 18, 50)):
        if i < 3:
            cv.line(polar(20, 24, 7 + 5 * i, a), polar(20, 24, 11 + 6 * i, a), "s")
    for k in range(4):
        if i >= 1:
            cv.circle(18 + 7 * k * t, 41 - 2 * t - k % 2, 2 * (1 - t) + 0.6, "b")
    return cv.image()


def recovery(i, n):
    """Second Wind still healing: a faint ring at the feet and motes of green light drifting up (loops)."""
    cv = Canvas(48, 48, IRON)
    for x in range(8, 40):
        for y in range(41, 46):
            e = ((x + 0.5 - 24) / 15) ** 2 + ((y + 0.5 - 43) / 2.2) ** 2
            if 0.6 <= e <= 1.0 and (x + i) % 4:
                cv.set(x, y, "l" if y > 42 else "g")
    for x, ph in ((12, 0.1), (17, 0.6), (22, 0.3), (27, 0.85), (32, 0.45), (36, 0.7)):
        p = (ph + i / n) % 1.0
        y = 42 - p * 30
        key = "W" if p < 0.25 else ("l" if p < 0.6 else "g")
        mx = x + math.sin(p * 6) * 1.2
        cv.rect(mx, y, mx + 1, y + 1, key)
        if p < 0.5:
            cv.set(mx, y + 2, "g")
    return cv.image()


# --- Steel (blue) -------------------------------------------------------------

STEEL = {**WHITE, "l": "#a8d0ff", "b": "#4a8fe0", "B": "#24508a", "y": "#ffe070"}


def battle_cry(i, n):
    """A shout: thin arcs of sound rolling low along the road, three enemies far, fading as they go."""
    cv = Canvas(128, 128, STEEL)
    t = (i + 1) / n
    for k in range(3):
        r = 14 + 94 * t - k * 15
        if r < 8:
            continue
        fade = max(0.0, r / 108 - 0.45) * 1.3

        def key(kk, q, x, y):
            edge = abs(kk - 0.5) * 2                  # the ends of an arc thin out first
            if dither(x, y, min(1.0, fade + edge * edge * 0.7)):
                return None
            return "W" if k == 0 and t < 0.5 else ("l" if k < 2 else "b")
        band(cv, 14, 64, r - 3, r, -38, 38, key, sy=0.8)
    if i < 2:
        cv.circle(16, 60, 4 - 2 * i, "l")
    return cv.image()


def rend(i, n):
    """One heavy blow from overhead: a broad falling edge, then the armor split down the middle, its halves falling apart."""
    cv = Canvas(64, 64, STEEL)
    t = i / (n - 1)
    if i < 3:                                         # the edge coming down
        head = -95 + 150 * min(1.0, (i + 1) / 2)
        tail = -95 + 150 * max(0.0, (i - 0.6) / 2)
        band(cv, 2, 38, 24 + 3 * i, 38, tail, head,
             lambda k, q, x, y: "W" if q > 0.72 else ("l" if q > 0.35 or dither(x, y, k) else None))
    if i >= 1:                                        # the split, opening
        gap = min(1.6, 0.6 * i)
        jag = (0, 2, -1, 2, -2, 1, 0)
        pts = [(33 + jag[k], 14 + 7 * k) for k in range(7)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if i < n - 1:
                cv.line((x0, y0), (x1, y1), "b", width=int(2 * gap) + 1)
            cv.line((x0, y0), (x1, y1), "W" if i < 4 else "l", width=2 if i < 4 else 1)
    if i == 1:
        cv.circle(33, 34, 6, "W")
    if i >= 2:                                        # plates thrown off either side
        for k in range(8):
            side = -1 if k % 2 else 1
            x = 33 + side * (6 + (10 + 2 * k) * t)
            y = 18 + 4 * k - 8 * t + 26 * t * t
            if y < 62:
                cv.rect(x, y, x + 2 - k % 2, y + 1, "l" if k % 3 else "B")
    return cv.image()


def riposte(i, n):
    """A parry: blades clash in a sharp spark, then a quick counter-thrust forward."""
    cv = Canvas(48, 48, STEEL)
    if i < 2:
        cv.line((14, 12), (30, 34), "l", width=2)
        cv.line((14, 34), (30, 12), "l", width=2)
        cv.line((14, 12), (30, 34), "W")
        spark4(cv, 22, 23, 9 if i == 0 else 6, "y" if i == 0 else "l")
        if i == 0:
            cv.circle(22, 23, 3, "W")
    else:
        t = (i - 1) / (n - 1)
        tip = 20 + 26 * t
        cv.line((tip - 18, 24), (tip, 24), "b", width=3)
        cv.line((tip - 14, 24), (tip, 24), "W")
        for k, y in enumerate((19, 29)):
            cv.line((tip - 24, y), (tip - 10, y), "B")
        if i == 2:
            spark4(cv, int(tip), 24, 4, "l")
    return cv.image()


def break_rush(i, n):
    """Breakthrough on its way (loops): air pushed ahead of his shoulder in two steel-white bows, speed lines and dust behind."""
    cv = Canvas(96, 96, {**STEEL, "s": "#d8dce2", "m": "#9aa0a8", "b": "#8a7a68", "B": "#5e5246"})
    for k, (r, w) in enumerate(((22, 3), (27, 1.6))):
        r += (i % 2) * 1.0
        band(cv, 48, 66, r - w, r, -58 + 8 * k, 58 - 8 * k,
             lambda a, q, x, y, k=k: ("W" if k == 0 and 0.25 < a < 0.75 else "s" if k == 0 else "l")
             if k == 0 or dither(x, y, 0.75) else None, 1.05)
    for k in range(6):                   # speed lines streaming past him
        x = 44 - ((i * 13 + k * 23) % 40)
        y = 46 + k * 7
        cv.line((max(1, x - 14 - 3 * (k % 3)), y), (x, y), "s" if k % 2 else "m")
    for k in range(6):                   # dust kicked up at his heels
        u = (i / n + k / 6) % 1.0
        cv.circle(38 - 32 * u, 84 - 9 * math.sin(math.pi * u * 0.8), 3.2 * (1 - u) + 0.6, "b" if k % 2 else "B")
    return cv.image()


def breakthrough(i, n):
    """The charge goes through an enemy: a hard flat star, and splinters thrown forward."""
    cv = Canvas(48, 48, {**STEEL, "s": "#d8dce2", "m": "#9aa0a8"})
    t = (i + 1) / n
    if i < 3:
        r = 13 - 3 * i
        for a in (-150, -90, -35, 0, 35, 90, 150):
            far = r * (1.6 if a == 0 else 1.0)
            cv.line(polar(20, 25, 3 + 4 * i, a), polar(20, 25, 3 + 4 * i + far * (1 - t), a), "W" if i < 2 else "s")
    if i < 2:
        cv.circle(20, 25, 5 - 2 * i, "W")
    for k, a in enumerate((-48, -26, -9, 10, 27, 46)):
        x, y = polar(18, 25, 8 + 24 * t, a)
        cv.line((x, y + 5 * t * t), (x + 3 * (1 - t), y + 5 * t * t), "s" if k % 2 else "l")
    return cv.image()


def battle_tempo(i, n):
    """A beat: one low ring struck out from his feet, like a stamp in time."""
    cv = Canvas(48, 48, STEEL)
    t = (i + 1) / n
    band(cv, 24, 42, 6 + 15 * t - 2.5, 6 + 15 * t, -180, 180,
         lambda k, q, x, y: ("l" if t < 0.6 else "b") if t < 0.7 or dither(x, y, 0.5) else None, sy=0.28)
    if i < 3:
        for x in (10, 38):
            cv.line((x, 40 - 3 * i), (x, 36 - 3 * i), "W" if i == 0 else "l")
    return cv.image()


def full_tempo(i, n):
    """At full tempo: a thin ring at his feet and short strokes of light rising in turn beside him, left and right (loops)."""
    cv = Canvas(48, 48, STEEL)
    band(cv, 24, 42, 17, 20, -180, 180, lambda k, q, x, y: "b" if dither(x, y, 0.7) else None, sy=0.25)
    for k, x in enumerate((6, 41, 11, 36)):
        t = (i / n + k / 4) % 1.0
        y = 41 - 26 * t
        cv.line((x, y), (x, y - 5 * (1 - t) - 1), "W" if t < 0.35 else ("l" if t < 0.7 else "b"))
    return cv.image()


# --- Moonsteel (violet and moonlight) -----------------------------------------

MOON = {**WHITE, "l": "#e0b8ff", "v": "#a95fe0", "V": "#5a2a8a", "c": "#c8f0ff"}


def moon_flurry(i, n):
    """One cut opening: a slim crescent of moonlight slashed down through the enemy, a star left behind it."""
    cv = Canvas(48, 48, MOON)
    head = (0.6, 1.0, 1.0, 1.0)[i]
    thick = (2.2, 2.6, 1.5, 0.7)[i]
    for k in range(200):
        q = k / 199
        if q > head or (i == 3 and k % 3 == 0):
            continue
        bow = 5 * math.sin(math.pi * q)                # a straight cut from corner to corner, bowed a little
        x, y = 7 + 34 * q + bow * 0.7, 6 + 36 * q - bow * 0.7
        w = thick * math.sin(math.pi * min(1.0, q / head * 0.96 + 0.02))
        for j in range(-3, 4):
            if abs(j) <= w:
                cv.set(x + j * 0.7, y - j * 0.7, "W" if abs(j) < 1.2 and i < 3 else ("c" if j > 0 else "l"))
    if i >= 1:
        spark4(cv, 34, 13, 3 - i if i < 3 else 1, "l", "c")
    return cv.image()


def moon_draw(i, n):
    """One draw: a long, thin crescent of moonlight across the road ahead, gone from the hand outward."""
    cv = Canvas(112, 112, MOON)
    head = min(1.0, (i + 1) / 2)
    tail = max(0.0, (i - 1) / (n - 1)) ** 0.7
    for x in range(4, 108):
        q = (x - 4) / 104
        if not tail <= q <= head:
            continue
        thick = 2.6 * math.sin(math.pi * q) * (1.0 if i < 3 else 0.6)
        mid = 72 - 9 * math.sin(math.pi * q)           # bowed upward, like a flat moon
        for y in range(int(mid - thick), int(mid + thick) + 1):
            if i >= 4 and dither(x, y, 0.45):
                continue
            cv.set(x, y, "W" if abs(y - mid) < 1.2 and i < 4 else ("c" if y < mid else "l"))
    if 1 <= i < n - 1:                                 # motes left hanging along the cut
        for k, x in enumerate((22, 41, 63, 84, 98)):
            if (k + i) % 2:
                spark4(cv, x, 60 + (k * 7) % 12 + i, 1, "l", "c")
    return cv.image()


def frenzy_swing(i, n):
    """A Frenzy swing: a wide, rough violet arc that carries through to the enemy behind."""
    cv = Canvas(80, 80, {**MOON, "r": "#e04a6a"})
    head = -80 + 150 * min(1.0, (i + 1) / 2)
    tail = -80 + 150 * max(0.0, (i - 0.7) / (n - 1.2))
    if head > tail:
        def key(k, q, x, y):
            if q < abs(k - 0.6) * 1.3 or (i >= 2 and dither(x, y, 0.2 * (i - 1))):  # thin at both ends
                return None
            return "W" if q > 0.8 and i < 3 else ("l" if q > 0.55 else ("v" if q > 0.25 else "r"))
        band(cv, 18, 44, 38, 52 - 2 * i, tail, head, key, sy=0.62)
    return cv.image()


def frenzy(i, n):
    """Blood-violet streaks racing up around the knight: speed, fury."""
    cv = Canvas(48, 48, {**MOON, "r": "#e04a6a"})
    t = (i + 1) / n
    for k, (x, ph) in enumerate(((10, 0.0), (15, 0.5), (20, 0.25), (28, 0.75), (33, 0.1), (38, 0.6))):
        p = (ph + t) % 1.0
        y1 = 44 - p * 44
        ln = 6 + (k % 3) * 3
        key = "W" if p < 0.3 else ("l" if k % 2 else "r")
        cv.line((x, y1), (x, min(46, y1 + ln)), key, width=2)
    if i < 2:
        ring(cv, 24, 42, 18 * t + 6, 2, "v", sy=0.25)
    for side in (-1, 1):
        a = 24 + side * (14 + 3 * math.sin(t * 6))
        cv.line((a, 18), (a + side * 2, 30), "v", width=2)
    return cv.image()


def moonwell(i, n):
    """A crescent rising over the knight and pouring light into a pool at his feet."""
    cv = Canvas(48, 48, MOON)
    t = (i + 1) / n
    my = 18 - 8 * min(1.0, t * 1.5)
    cv.circle(24, my, 7, "c")
    for y in range(48):
        for x in range(48):
            if (x + 0.5 - 27) ** 2 + (y + 0.5 - my + 2) ** 2 <= 6.5 ** 2 and cv.get(x, y) == "c":
                cv.px[y][x] = None
    cv.circle(21, my + 1, 1.5, "W")
    for k in range(4):                   # drops falling to the pool
        y = my + 8 + ((t * 30 + k * 8) % 26)
        cv.rect(23 + (k % 2) * 2, y, 23 + (k % 2) * 2, y + 1, "l")
    ring(cv, 24, 43, 8 + 10 * t, 2, "v", sy=0.3)
    if i >= 2:
        ring(cv, 24, 43, 4 + 8 * t, 1.5, "l", sy=0.3)
    return cv.image()


def moon(cv, cx, cy, r, lit):
    """A small moon, `lit` of it (0 to 1) in the light, waxing from the right."""
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            if dx * dx + dy * dy > r * r:
                continue
            edge = math.sqrt(max(r * r - dy * dy, 0)) * (1 - 2 * lit)  # the line between light and dark
            shade = "c" if dx > edge else "V"
            if shade == "c" and (dx + 1.5) ** 2 + (dy + 1) ** 2 < 2.5:
                shade = "l"
            cv.set(x, y, shade)


def moon_phase(i, n):
    """Full Moon's moon over him: a quarter, a half, three quarters, then full with a halo that breathes (frames 3 on)."""
    cv = Canvas(24, 24, MOON)
    if i >= 3:
        halo = 8 + (i - 3)
        for k in range(16):
            a = math.radians(k * 22.5)
            if (k + i) % 2 == 0:
                cv.set(12 + halo * math.cos(a), 12 + halo * math.sin(a), "l" if i < 5 else "v")
    moon(cv, 12, 12, 6, min(1.0, (i + 1) / 4))
    cv.outline("V")
    return cv.image()


def full_moon(i, n):
    """The moon is full, or its light goes into a blow: one ring of light opens from it, with a few stars."""
    cv = Canvas(48, 48, MOON)
    t = (i + 1) / n
    band(cv, 24, 24, 5 + 15 * t - 2.5 * (1.2 - t), 5 + 15 * t, -180, 180,
         lambda k, q, x, y: ("W" if t < 0.4 else "c" if t < 0.7 else "l") if t < 0.75 or dither(x, y, 0.5) else None)
    for k in range(6):
        a = math.radians(30 + 60 * k)
        if i < n - 1:
            spark4(cv, int(24 + (8 + 13 * t) * math.cos(a)), int(24 + (8 + 13 * t) * math.sin(a)),
                   2 if t < 0.6 else 1, "l", "c")
    return cv.image()


# --- Ashen (amber and fire) ---------------------------------------------------

ASH = {**WHITE, "y": "#ffe0a0", "o": "#f0a040", "O": "#c8501c", "D": "#6a2410", "k": "#3a2a26"}


def flame(cv, x, y, h, w, phase):
    """A tongue of flame from (x, y) upward."""
    for s in range(int(h)):
        f = s / h
        half = w * (1 - f) * (0.7 + 0.3 * math.sin(phase + s * 0.8))
        xc = x + math.sin(phase + f * 4) * f * 2
        key = "W" if f < 0.15 and half > 2 else ("y" if f < 0.4 else ("o" if f < 0.7 else "O"))
        cv.line((xc - half, y - s), (xc + half, y - s), key)


def ember_wave(i, n):
    """The wave reaches an enemy: a few flames leap up round it and die into embers."""
    cv = Canvas(48, 48, ASH)
    t = (i + 1) / n
    h = 20 * math.sin(math.pi * min(1.0, t * 1.15)) + 2
    if i < n - 2:
        for k, dx in enumerate((-10, -4, 4, 10)):
            flame(cv, 24 + dx, 42, h * (1.0 - abs(dx) / 24), 3.5, i * 1.3 + k)
    for k in range(5):                   # embers thrown up
        y = 38 - (t * 34 + k * 9) % 34
        cv.set(13 + k * 5 + math.sin(k * 2.1 + i) * 2, y, "y" if k % 2 else "o")
    return cv.image()


def ember_roll(i, n):
    """Ember Wave on the road (loops): a low bank of flames leaning forward, highest at its front, dying down behind."""
    cv = Canvas(64, 64, ASH)
    turn = i * 2 * math.pi / n
    for x in range(4, 52):
        u = (x - 4) / 47
        tongues = 0.62 + 0.24 * math.sin(x * 0.85 + turn) + 0.14 * math.sin(x * 0.37 - turn)
        h = (2 + 24 * u ** 1.7) * tongues * min(1.0, (52 - x) / 4)
        for s in range(int(h) + 1):
            f = s / 24
            q = s / max(h, 1)            # 0 at the road, 1 at the tip of the flame
            key = "O" if q > 0.78 else "o" if q > 0.5 else "y"
            if u > 0.75 and q < 0.3:
                key = "W"
            cv.set(int(x + 9 * f ** 1.4), 57 - s, key)
            cv.set(int(x + 9 * f ** 1.4) + 1, 57 - s, key)
    for k in range(5):                   # embers off the top
        u = (i / n + k / 5) % 1.0
        cv.set(50 - 26 * u - k * 2, 38 - 10 * math.sin(math.pi * u) + k, "y" if u < 0.4 else "o")
    return cv.image()


def cinder_rush(i, n):
    """Cinder Step on its way (loops): he's a streak of embers, a hot head leaning into the run and a long tail of fire torn off behind."""
    cv = Canvas(96, 96, ASH)
    turn = i * 2 * math.pi / n
    for x in range(2, 66):
        u = (x - 2) / 63                 # 0 at the end of the tail, 1 at the front
        mid = 66 - 6 * u + 3 * math.sin(x * 0.22 - turn) * (1 - u)
        nose = math.sqrt(max(0.0, 1 - (max(0, x - 50) / 16) ** 2))
        half = (2 + 15 * u ** 1.4) * nose
        ragged = 1 - (0.3 + 0.3 * math.sin(x * 0.9 + turn) * math.sin(x * 0.41 - turn)) * (1 - u ** 3)
        for y in range(96):
            q = abs(y + 0.5 - mid) / max(half * ragged, 0.6)
            if q > 1 or (u < 0.45 and not dither(x, y, 0.35 + 1.3 * u)):
                continue
            heat = q + (1 - u) * 0.75
            cv.set(x, y, "W" if heat < 0.42 else "y" if heat < 0.75 else "o" if heat < 1.15 else "O")
    for k in range(9):                   # embers left in the air
        u = (i / n + k / 9) % 1.0
        x, y = 58 - 54 * u, 44 + (k * 17) % 38 - 5 * math.sin(math.pi * u)
        cv.rect(x, y, x + (k % 2), y, "y" if u < 0.4 else "o")
    return cv.image()


def cinder_step(i, n):
    """He goes through an enemy: a slash of fire along his way, falling apart into cinders."""
    cv = Canvas(48, 48, ASH)
    t = (i + 1) / n
    for x in range(2, 46):
        u = (x - 2) / 43
        half = 4.5 * math.sin(math.pi * u) * (1 - t) + 0.4
        if u < t * 1.8 and u > t * 1.5 - 0.75:
            for y in range(48):
                q = abs(y + 0.5 - (26 - 6 * u)) / max(half, 0.5)
                if q <= 1:
                    cv.set(x, y, "W" if q < 0.4 and t < 0.6 else "y" if q < 0.7 else "o")
    for k in range(8):
        x, y = 8 + k * 5 + 6 * t, 25 - k * 0.7 + (k % 3 - 1) * 12 * t + 10 * t * t
        if t > 0.25:
            cv.set(x, y, "o" if k % 2 or t > 0.7 else "y")
    return cv.image()


def cinder_burst(i, n):
    """Where he stops: a low fan of fire thrown forward along the road, then smoke and cinders coming down."""
    cv = Canvas(96, 96, ASH)
    t = (i + 1) / n
    if t < 0.8:
        for k in range(15):              # tongues thrown out low, the longest ahead of him
            a = -174 + k * 12 + 5 * math.sin(k * 2.7)
            ahead = 0.62 + 0.38 * (k / 14)
            far = (14 + 40 * min(1.0, t * 1.5)) * ahead * (0.7 + 0.3 * math.sin(k * 4.1 + 1))
            near = far * max(0.0, t - 0.25) * 1.5
            for s in range(int(near), int(far) + 1):
                q = (s - near) / max(far - near, 1)
                x, y = polar(40, 84, s, a + 10 * q * math.sin(k * 1.9 + i * 0.7))
                y = 84 - (84 - y) * 0.8  # flattened along the road
                cv.circle(x, y, (3.6 * (1 - q) + 0.7) * (1.15 - t * 0.7),
                          "W" if q + t < 0.55 else "y" if q + t * 0.8 < 0.85 else "o" if q + t * 0.5 < 1.1 else "O")
        if i < 2:
            cv.circle(40, 80, 8 - 3 * i, "W")
    else:
        for k in range(8):
            x, y = polar(40, 84, 26 + 9 * math.sin(k * 2.3), -165 + k * 21)
            cv.circle(x + 6, y - 6 * t, 2.4 if i < n - 1 else 1.2, "k")
    for k in range(12):
        x, y = polar(40, 84, 14 + 36 * t, -170 + k * 15)
        cv.set(x, min(y + 16 * t * t, 86), "y" if t < 0.5 else "o")
    return cv.image()


def bloodrite(i, n):
    """A blood sigil under the knight, its runes lighting and drops of red rising."""
    cv = Canvas(48, 48, {**ASH, "r": "#e03a3a", "R": "#7a1418", "p": "#ffb0b0"})
    t = (i + 1) / n
    ring(cv, 24, 42, 19, 2, "r", sy=0.3)
    ring(cv, 24, 42, 13, 1, "o", sy=0.3)
    lit = int(t * 6)
    for k in range(6):                   # rune marks round the circle
        x, y = polar(24, 42, 15.5, k * 60 + i * 10)
        y = 42 + (y - 42) * 0.3
        cv.rect(x, y - 1, x, y, "y" if k < lit else "R")
    for k, x in enumerate((10, 14, 19, 24, 29, 34, 38)):
        y = 40 - ((t * 36 + k * 9) % 34)
        cv.rect(x, y, x + 1, y + 2, "r")
        cv.set(x, y, "p")
        cv.set(x, y + 3, "R")
    if i == n // 2:
        cv.circle(24, 20, 3, "r")
        cv.set(23, 19, "W")
    return cv.image()


def cinderbrand(i, n):
    """The blade takes one more heat: a small flare ahead of him and a few cinders drifting up."""
    cv = Canvas(48, 48, ASH)
    t = (i + 1) / n
    if i < 3:
        spark4(cv, 34, 22, 4 - i, "o", "W" if i < 2 else "y")
    for k in range(6):
        cv.set(28 + k * 2.4 + math.sin(k * 2 + i) * 1.5, 28 - k % 3 * 3 - 14 * t, "y" if t < 0.5 else ("o" if t < 0.8 else "O"))
    return cv.image()


def heartfire(i, n):
    """The thrust goes home: one hot line drawn into the enemy's chest, and sparks thrown back from it."""
    cv = Canvas(48, 48, ASH)
    t = (i + 1) / n
    tail = 24 * max(0.0, (t - 0.3) / 0.7)
    if i < n - 1:
        cv.line((tail, 24), (24, 24), "y" if i < 2 else "o", width=2 if i < 2 else 1)
    if i < 3:
        cv.circle(24, 24, 4 - i, "W")
        ring(cv, 24, 24, 5 + 2 * i, 1, "o")
    for k in range(7):                   # back toward him, and falling
        x, y = polar(24, 24, 4 + 17 * t, 120 + k * 20)
        cv.set(x, y + 9 * t * t, "W" if t < 0.35 else "y" if t < 0.6 else "o")
    return cv.image()


def ember_glow(i, n):
    """The ember in an enemy's chest, growing as its time runs out: five sizes, two frames of flicker each."""
    cv = Canvas(24, 24, ASH)
    size, f = i // 2, i % 2
    r = 1.5 + size * 0.9 + 0.5 * f
    cv.circle(12, 12, r + 1, "O")
    cv.circle(12, 12, r, "o")
    cv.circle(12, 12, max(r - 1.5, 0.6), "y")
    if size >= 2:
        cv.circle(12, 12, max(r - 3, 0.5), "W")
    for k in range(size):                # cracks of light opening round it
        x, y = polar(12, 12, r + 3 + f, k * 90 + 45)
        cv.set(x, y, "o")
    return cv.image()


def ember_burst(i, n):
    """The ember goes off: a white core, tongues of fire out of it on every side, then smoke and falling embers."""
    cv = Canvas(64, 64, ASH)
    t = (i + 1) / n
    if t < 0.75:
        for y in range(64):
            for x in range(64):
                dx, dy = x + 0.5 - 32, y + 0.5 - 32
                a = math.atan2(dy, dx)
                edge = (8 + 26 * t) * (0.72 + 0.28 * math.sin(a * 7 + i * 0.6) * math.sin(a * 3 + 1))
                hole = 26 * max(0.0, t - 0.35) / 0.4
                r = math.hypot(dx, dy)
                if hole <= r <= edge:
                    q = (r - hole) / max(edge - hole, 1)
                    q = q * 0.7 + t * 0.55
                    cv.set(x, y, "W" if q < 0.35 else "y" if q < 0.55 else "o" if q < 0.85 else "O")
    else:
        for k in range(7):
            x, y = polar(32, 30, 17, k * 51)
            cv.circle(x, y - 5 * t, 2 if i < n - 1 else 1, "k")
    for k in range(10):
        x, y = polar(32, 32, 8 + 22 * t, k * 36 + 12)
        cv.set(x, y + 10 * t * t, "y" if t < 0.5 else "o")
    return cv.image()


# --- Abyssal (red and the void) -----------------------------------------------

VOID = {**WHITE, "p": "#ffb0b0", "r": "#e03a3a", "R": "#7a1418", "K": "#14060c", "m": "#ff5ad2", "M": "#8a1a6a"}


def rift(cv, wide, shake, glow="r"):
    """A tear in the air, up to `wide` px to each side of its slanting middle line: black inside, a red edge."""
    for y in range(5, 59):
        f = (y - 5) / 53
        w = wide * math.sin(math.pi * f) ** 0.8 + math.sin(y * 1.7 + shake) * 0.8
        mid = 32 - (f - 0.5) * 12
        if w <= 0.5:
            continue
        cv.line((mid - w, y), (mid + w, y), "K")
        cv.set(mid - w - 1, y, glow)
        cv.set(mid + w + 1, y, glow)
        if (y * 3 + int(shake)) % 7 == 0:       # cracks run out of it
            side = -1 if y % 2 else 1
            cv.set(mid + side * (w + 2), y, "R")
            cv.set(mid + side * (w + 3), y - 1, "R")


def void_rend(i, n):
    """The cut: one line of light from top to bottom, and the air begins to part along it."""
    cv = Canvas(64, 64, VOID)
    if i < 2:
        end = 34 if i == 0 else 59
        cv.line((38, 4), (38 - 12 * (end - 4) / 55, end), "p", width=3)
        cv.line((38, 4), (38 - 12 * (end - 4) / 55, end), "W", width=1)
        return cv.image()
    rift(cv, [1.5, 2.5, 3.0][i - 2], i, "p" if i == 2 else "r")
    for k in range(6):                   # splinters of the air fall away
        r = 5 + 5 * (i - 2) + k % 3 * 2
        x, y = polar(32, 32, r + 4, k * 60 + 25)
        cv.set(x, y, "p" if i == 2 else "R")
    return cv.image()


def void_tear(i, n):
    """The tear left open, breathing, with dust drifting into it. Narrow, so that the enemy behind it still shows."""
    cv = Canvas(64, 64, VOID)
    rift(cv, 3 + 0.6 * math.sin(math.tau * i / n), i * 2)
    for k in range(7):
        r = 22 - ((i / n + k * 0.37) % 1.0) * 16
        x, y = polar(32, 32, r, k * 51 + 15)
        cv.set(x, y, "p" if r < 13 else "R")
    return cv.image()


def void_close(i, n):
    """The tear slams shut: it gapes, closes to a white line, and the air cracks out from it."""
    cv = Canvas(64, 64, VOID)
    if i == 0:
        rift(cv, 7, 3, "p")
        return cv.image()
    if i in (1, 2):
        cv.line((38, 4), (26, 59), "r", width=5 if i == 1 else 3)
        cv.line((38, 4), (26, 59), "W", width=3 if i == 1 else 1)
    out = (i - 1) / (n - 1)
    for k in range(12):                  # shards thrown to both sides
        a = (-40 + k % 6 * 16) + (180 if k >= 6 else 0)
        r = 8 + (24 + k % 3 * 4) * out ** 0.6
        x, y = polar(32, 32, r, a)
        x0, y0 = polar(32, 32, max(r - 7 * (1 - out), 5), a)
        cv.line((x0, y0), (x, y), "p" if i < 3 else "r" if i < 4 else "R")
    if i in (1, 2, 3):
        for k in range(4):
            y = 14 + k * 12
            x = 38 - 12 * (y - 4) / 55
            cv.line((x, y), (x + (9 if k % 2 else -9), y - 4), "K")
    return cv.image()


def sun_disc(cv, cx, cy, r, turn, sy=1.0):
    """A black sun: an ink disc in a thin crimson rim, with short flames that lick round it."""
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = x + 0.5 - cx, (y + 0.5 - cy) / sy
            d = math.hypot(dx, dy)
            a = math.atan2(dy, dx)
            flame = 1.6 + 1.5 * math.sin(a * 7 + turn) + 1.2 * math.sin(a * 11 - turn * 2)
            if d <= r:
                cv.set(x, y, "K")
            elif d <= r + 1.2:
                cv.set(x, y, "p" if math.sin(a * 2 - turn) > 0.55 else "r")
            elif d <= r + 1.2 + max(flame, 0) * r / 14:
                cv.set(x, y, "r" if d < r + 2.4 else "R")


def sun_hang(i, n):
    """The black sun over the road: it opens (the first four frames), then hangs there drawing the light in (a loop)."""
    cv = Canvas(64, 64, VOID)
    r = [3, 8, 14, 12][i] if i < 4 else 12.5 + 0.5 * math.sin(math.tau * (i - 4) / (n - 4))
    if i >= 4:
        for k in range(9):               # streaks fall into it, turning as they come
            t = ((i - 4) / (n - 4) + k * 0.41) % 1.0
            for s in range(3):
                x, y = polar(32, 32, 31 - 15 * t + s, k * 40 + 50 * t - s * 5)
                cv.set(x, y, "R" if s else "r")
    sun_disc(cv, 32, 32, r, math.tau * max(i - 4, 0) / (n - 4))
    return cv.image()


def black_sun(i, n):
    """The sun comes down on them: it swells over the road, holds, and shuts to nothing with a crack of red light."""
    cv = Canvas(96, 96, VOID)
    if i < 4:
        sun_disc(cv, 48, 48, [18, 29, 32, 22][i], i * 1.3)
        if i < 2:
            ring(cv, 48, 48, 24 + 18 * i, 2, "p" if i == 0 else "r")
    elif i == 4:
        sun_disc(cv, 48, 48, 9, 0)
    else:
        cv.line((48 - 40 // (i - 4), 48), (48 + 40 // (i - 4), 48), "p" if i == 5 else "R")
        spark4(cv, 48, 48, 8 if i == 5 else 3, "r")
    if i >= 3:                           # splinters of its rim fly off
        t = (i - 2) / (n - 2)
        for k in range(12):
            x, y = polar(48, 48, 20 + 24 * t, k * 30 + 9)
            x0, y0 = polar(48, 48, 20 + 24 * t - 5 * (1 - t), k * 30 + 9)
            cv.line((x0, y0), (x, y), "r" if i < 5 else "R")
    return cv.image()


def abyssal_pact(i, n):
    """A pact sealed in blood: a dark sigil under the knight, tendrils rising round him."""
    cv = Canvas(64, 64, VOID)
    t = (i + 1) / n
    ring(cv, 32, 56, 26 * min(1.0, t * 1.6), 2, "r", sy=0.3)
    if i >= 1:
        ring(cv, 32, 56, 19 * min(1.0, t * 1.6), 1, "M", sy=0.3)
        pts = [polar(32, 56, 22, -90 + k * 144) for k in range(6)]
        pts = [(x, 56 + (y - 56) * 0.3) for x, y in pts]
        for a, b in zip(pts, pts[1:]):
            cv.line(a, b, "R")
    for k, x in enumerate((12, 20, 44, 52)):         # tendrils
        h = 40 * math.sin(math.pi * min(1.0, t * 1.1)) * (0.7 + 0.3 * (k % 2))
        for s in range(int(h)):
            xx = x + math.sin(s * 0.3 + i + k) * 2.5
            cv.set(xx, 55 - s, "K" if s < h - 3 else "m")
            if s % 4 == 0:
                cv.set(xx + 1, 55 - s, "R")
    if i >= 2:                           # blood drawn up from the knight
        for k in range(5):
            cv.rect(26 + k * 3, 40 - ((t * 40 + k * 7) % 30), 26 + k * 3, 41 - ((t * 40 + k * 7) % 30), "r")
    return cv.image()


def void_heart(i, n):
    """One quiet beat of the dark heart in his chest: a small black heart that lights dim red at the edge and goes."""
    cv = Canvas(32, 32, VOID)
    s = [0.8, 1.15, 0.9, 1.05, 0.75][i]

    def heart(scale, key):
        for y in range(32):
            for x in range(32):
                px, py = (x + 0.5 - 16) / (4.6 * scale), -(y + 0.5 - 15) / (4.6 * scale)
                if (px * px + py * py - 1) ** 3 - px * px * py ** 3 <= 0:
                    cv.set(x, y, key)
    heart(s * 1.3, "r" if i in (1, 3) else "R")
    heart(s, "K")
    return cv.image()


SKILL_SHEETS = {
    "cleave": (cleave, 6), "lunge": (lunge, 5), "heavy_blow": (heavy_blow, 6),
    "thrown_dagger": (thrown_dagger, 4),
    "second_wind": (second_wind, 8), "whirlwind": (whirlwind, 12), "vigil": (vigil, 6),
    "shoulder_bash": (shoulder_bash, 5),
    "recovery": (recovery, 6),  # Second Wind goes on healing
    "battle_cry": (battle_cry, 7), "rend": (rend, 7), "riposte": (riposte, 5),
    "battle_tempo": (battle_tempo, 5), "breakthrough": (breakthrough, 5),
    "break_rush": (break_rush, 4),  # Breakthrough while it carries him
    "full_tempo": (full_tempo, 8),  # Battle Tempo has all its stacks
    "moon_flurry": (moon_flurry, 4), "frenzy": (frenzy, 6), "moonwell": (moonwell, 8),
    "full_moon": (full_moon, 6),
    "moon_draw": (moon_draw, 7),  # the draw before Moonlit Flurry's cuts
    "frenzy_swing": (frenzy_swing, 5),  # each swing in a Frenzy
    "moon_phase": (moon_phase, 6),  # how full Full Moon's moon is
    "ember_wave": (ember_wave, 6), "bloodrite": (bloodrite, 8), "cinderbrand": (cinderbrand, 5),
    "ember_roll": (ember_roll, 6),  # Ember Wave on its way down the road
    "heartfire": (heartfire, 6), "cinder_step": (cinder_step, 5),
    "cinder_rush": (cinder_rush, 6), "cinder_burst": (cinder_burst, 8),  # Cinder Step while it carries him, and where he stops
    "ember_glow": (ember_glow, 10), "ember_burst": (ember_burst, 8),  # Heartfire's ember in an enemy, and going off
    "void_rend": (void_rend, 5), "abyssal_pact": (abyssal_pact, 8), "black_sun": (black_sun, 7),
    "void_heart": (void_heart, 5),
    "void_tear": (void_tear, 6),  # the tear Void Rend leaves open...
    "void_close": (void_close, 6),  # ...and how it shuts
    "sun_hang": (sun_hang, 12),  # Black Sun, opening and hanging over the road
}


# --- Status markers (8x8, two frames each) ------------------------------------

STATUS_PAL = {**WHITE, "r": "#e03a3a", "R": "#7a1418", "p": "#ffb0b0", "y": "#ffe070", "o": "#f0a040",
              "O": "#c8501c", "s": "#c8ccd4", "d": "#5a5e66"}
STATUS = ["bleed", "burn", "stun", "armor_break"]


def status_frame(kind, f):
    cv = Canvas(8, 8, STATUS_PAL)
    if kind == "bleed":                  # a drop of blood
        cv.blit(["...r....", "...r....", "..rrr...", ".rrprr..", ".rrrrr..", ".rrrrr..", "..rRr...",
                 "........"], 1, f)
    elif kind == "burn":                 # a flickering flame
        rows = ["...o....", "..oo.o..", "..oyo...", ".ooyyo..", ".oyWyo..", ".oyyyo..", "..OOO...", "........"]
        cv.blit(rows, 1 if f == 0 else 0, 0, flip=f == 1)
    elif kind == "stun":                 # a star, turning
        if f == 0:
            cv.blit(["...y....", "...y....", "yyyWyyy.", ".yyyyy..", "..yyy...", ".yy.yy..", ".y...y..",
                     "........"], 0, 0)
        else:
            cv.blit([".y...y..", "..yyy...", ".yyWyy..", "yyyyyyy.", ".yyyyy..", "..y.y...", "........",
                     "........"], 0, 0)
    elif kind == "armor_break":          # a cracked shield
        cv.blit(["sssssss.", "ssdsssd.", "sssdsss.", "ssdssss.", ".sssdss.", ".ssdss..", "..sss...",
                 "...s...."], 0, 0)
        if f == 1:
            cv.set(3, 2, "W")
    cv.outline("O")
    return cv.image()


def status_sheet():
    frames = [status_frame(k, f) for k in STATUS for f in range(2)]
    return sheet(frames)


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "fx" / "skills"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, (fn, n) in SKILL_SHEETS.items():
        frames = [fn(i, n) for i in range(n)]
        sheet(frames).save(out / f"{name}.png")
        rows.append(frames)
    status_sheet().save(root / "assets" / "sprites" / "fx" / "status.png")
    print("wrote", len(rows), "skill fx sheets to", out, "and status.png")
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        cell = 64
        prev = Image.new("RGBA", (cell * max(len(r) for r in rows), cell * (len(rows) + 1)), hex_rgba("#2a2530"))
        for j, r in enumerate(rows):
            for k, f in enumerate(r):
                prev.alpha_composite(f, (k * cell + (cell - f.width) // 2, j * cell + (cell - f.height) // 2))
        st = status_sheet()
        for k in range(st.width // 8):
            prev.alpha_composite(st.crop((k * 8, 0, k * 8 + 8, 8)).resize((32, 32), Image.NEAREST),
                                 (k * cell + 16, len(rows) * cell + 16))
        prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
