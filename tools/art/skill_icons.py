"""Draws one 32x32 icon per skill in scripts/systems/skill_db.gd.

Run from the project root:
    python3 tools/art/skill_icons.py [--preview out.png]

Writes assets/sprites/icons/skills/<id>.png. Each icon is a dark rune tile
with a border in the skill's grade color and a symbol in the middle. Grade
colors mirror Balance.GRADE_COLORS; keep the two in sync.
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, dither, preview

SIZE = 32

# Balance.GRADE_COLORS (base) plus a light and a dark shade for each.
GRADE = [
    ("#9aa0a8", "#d8dce2", "#5a5e66"),
    ("#5fbf5a", "#b0f0a8", "#2e6a2a"),
    ("#4a8fe0", "#a8d0ff", "#24508a"),
    ("#a95fe0", "#e0b8ff", "#5a2a8a"),
    ("#f0a040", "#ffe0a0", "#8a5418"),
    ("#e03a3a", "#ffb0b0", "#7a1418"),
]

# id -> grade, in SkillDB order.
SKILLS = {
    "cleave": 0, "lunge": 0, "heavy_blow": 0,
    "second_wind": 1, "whirlwind": 1, "vigil": 1,
    "battle_cry": 2, "rend": 2, "riposte": 2,
    "moon_flurry": 3, "frenzy": 3, "moonwell": 3,
    "ember_wave": 4, "bloodrite": 4, "cinderbrand": 4,
    "void_rend": 5, "abyssal_pact": 5, "void_heart": 5,
}


def tile(grade):
    """Dark beveled tile with a grade-colored frame. Symbol keys: m/n/d = grade base/light/dark."""
    base, light, dark = GRADE[grade]
    cv = Canvas(SIZE, SIZE, {"m": base, "n": light, "d": dark,
                             "t": "#1a1b22", "T": "#24262f", "s": "#121318",
                             "w": "#e8e4da", "W": "#ffffff", "r": "#9a1e1e", "R": "#e04848",
                             "f": "#f0a040", "F": "#ffe080", "v": "#2a1830", "V": "#5a3048"})
    cv.rect(1, 1, 30, 30, "t")
    for y in range(2, 30):                     # faint diagonal gradient on the tile
        for x in range(2, 30):
            if dither(x, y, max(0.0, 1.0 - (x + y) / 40.0) * 0.6):
                cv.set(x, y, "T")
    for i in range(1, 31):                     # frame: light top-left, dark bottom-right
        cv.set(i, 1, "n"); cv.set(1, i, "n")
        cv.set(i, 30, "d"); cv.set(30, i, "d")
    for i in range(2, 30):
        cv.set(i, 2, "m"); cv.set(2, i, "m")
        cv.set(i, 29, "m"); cv.set(29, i, "m")
    for x, y in ((3, 3), (28, 3), (3, 28), (28, 28)):  # corner rivets
        cv.set(x, y, "n")
    cv.rect(0, 0, 31, 0, "O"); cv.rect(0, 31, 31, 31, "O")
    cv.rect(0, 0, 0, 31, "O"); cv.rect(31, 0, 31, 31, "O")
    return cv


def arc(cv, cx, cy, r0, r1, a0, a1, key, edge=None):
    """Fills a ring segment between radii r0..r1 and angles a0..a1 (degrees, y down)."""
    for y in range(4, 28):
        for x in range(4, 28):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            r = math.hypot(dx, dy)
            a = math.degrees(math.atan2(dy, dx)) % 360
            inside = (a0 <= a <= a1) if a0 <= a1 else (a >= a0 or a <= a1)
            if inside and r0 <= r <= r1:
                cv.set(x, y, edge if (edge and r > r1 - 1.2) else key)


def cleave(cv):
    arc(cv, 16, 19, 5, 11, 190, 350, "m", "W")       # wide crescent sweep
    arc(cv, 16, 19, 5, 7, 200, 340, "d")
    cv.line((6, 18), (9, 16), "n")


def lunge(cv):
    cv.line((6, 24), (21, 9), "w", width=2)           # spear shaft
    cv.polygon([(19, 7), (26, 6), (25, 13)], "W")      # spear head
    for i in range(3):                                 # speed lines
        cv.line((5 + i * 3, 14 + i * 4), (8 + i * 3, 11 + i * 4), "m")


def second_wind(cv):
    cv.circle(11.5, 12, 5.5, "r")                      # heart: two lobes and a point
    cv.circle(20.5, 12, 5.5, "r")
    cv.polygon([(6, 13), (26, 13), (16, 26)], "r")
    cv.rect(15, 11, 17, 21, "W"); cv.rect(11, 15, 21, 17, "W")  # plus
    cv.set(9, 10, "R"); cv.set(10, 9, "R")


def whirlwind(cv):
    for t in range(0, 200):                            # spiral
        a = t * 0.09
        r = 1.5 + t * 0.055
        cv.set(16 + math.cos(a) * r, 16 + math.sin(a) * r, "n" if t > 120 else "m")
        cv.set(16 + math.cos(a + 0.05) * (r + 0.6), 16 + math.sin(a + 0.05) * (r + 0.6), "m")


def battle_cry(cv):
    # War horn: a quadratic curve from the mouthpiece (bottom left) to the bell.
    p0, p1, p2 = (6, 25), (8, 12), (22, 10)
    left, right = [], []
    for i in range(13):
        t = i / 12
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        dx = 2 * (1 - t) * (p1[0] - p0[0]) + 2 * t * (p2[0] - p1[0])
        dy = 2 * (1 - t) * (p1[1] - p0[1]) + 2 * t * (p2[1] - p1[1])
        n = math.hypot(dx, dy)
        w = 1.0 + 3.5 * t ** 2
        left.append((x - dy / n * w, y + dx / n * w))
        right.append((x + dy / n * w, y - dx / n * w))
    cv.polygon(left + right[::-1], "w")
    for t in (0.35, 0.65):                             # metal bands
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        cv.circle(x, y, 1.0 + 3.5 * t ** 2 + 0.4, "m")
    cv.line((22, 6), (22, 14), "n")                   # bell rim
    for i, r in enumerate((3, 6)):                     # shout waves
        arc(cv, 23, 10, r, r + 1.2, 300, 60, "n" if i else "m")


def rend(cv):
    for i in range(3):                                 # three claw rakes
        x = 9 + i * 6
        cv.line((x, 6), (x - 4, 26), "R", width=2)
        cv.line((x + 1, 6), (x - 3, 26), "W")


def moon_flurry(cv):
    arc(cv, 15, 15, 0, 9, 0, 360, "n")                 # moon
    arc(cv, 19, 12, 0, 8, 0, 360, "t")                 # carve the crescent
    for p in ((21, 18), (24, 13), (19, 24)):           # little slashes
        cv.line((p[0] - 2, p[1] + 2), (p[0] + 2, p[1] - 2), "W")


def frenzy(cv):
    cv.polygon([(18, 4), (8, 18), (15, 18), (12, 28), (24, 13), (17, 13), (21, 4)], "F")
    cv.line((18, 5), (10, 17), "W")


def ember_wave(cv):
    for y in range(6, 27):                             # flame
        w = (y - 6) * 0.45 if y < 20 else (27 - y) * 1.3
        sway = math.sin(y * 0.5) * 1.5
        for x in range(int(16 - w + sway), int(16 + w + sway) + 1):
            core = abs(x - 16 - sway) < w * 0.45 and y > 13
            cv.set(x, y, "F" if core else "f")
    cv.line((6, 26), (26, 26), "m")


def bloodrite(cv):
    for y in range(5, 27):                             # blood drop
        w = (y - 5) * 0.42 if y < 18 else math.sqrt(max(0.0, 64 - (y - 18) ** 2))
        for x in range(int(16 - w), int(16 + w) + 1):
            cv.set(x, y, "r")
    cv.line((12, 18), (13, 15), "R"); cv.set(12, 20, "R")


def void_rend(cv):
    arc(cv, 16, 16, 0, 7, 0, 360, "d")                 # void core
    arc(cv, 16, 16, 0, 4.5, 0, 360, "v")
    arc(cv, 16, 16, 0, 2, 0, 360, "O")
    cv.line((6, 6), (26, 26), "m", width=2)            # crossed slashes
    cv.line((26, 6), (6, 26), "m", width=2)
    cv.line((7, 6), (26, 25), "n"); cv.line((25, 6), (6, 25), "n")


def abyssal_pact(cv):
    for y in range(9, 24):                             # eye
        for x in range(5, 28):
            if abs(y + 0.5 - 16) <= 7 * (1 - ((x + 0.5 - 16) / 11.5) ** 2):
                cv.set(x, y, "w")
    arc(cv, 16, 16, 0, 5, 0, 360, "m")
    cv.rect(15, 12, 16, 20, "O")                       # slit pupil
    cv.set(14, 13, "n")


def heavy_blow(cv):
    cv.line((7, 26), (17, 14), "d", width=3)           # haft
    cv.line((7, 25), (16, 14), "m")
    cv.polygon([(15, 5), (26, 11), (21, 19), (10, 13)], "n")  # hammer head
    cv.polygon([(15, 7), (24, 11), (21, 17), (12, 13)], "w")
    cv.line((15, 7), (12, 13), "W")
    for p0, p1 in (((24, 21), (27, 24)), ((21, 23), (22, 27)), ((26, 18), (28, 18))):  # impact lines
        cv.line(p0, p1, "W")


def vigil(cv):
    cv.rect(13, 14, 18, 26, "w")                       # candle
    cv.rect(13, 14, 13, 26, "W")
    cv.rect(10, 26, 21, 27, "m")                       # holder
    cv.line((16, 13), (16, 11), "s")                   # wick
    cv.circle(16, 8.5, 2.6, "f")                       # flame
    cv.circle(16, 9, 1.3, "F")
    for x, y in ((7, 9), (25, 12), (23, 5)):           # green motes of healing
        cv.set(x, y, "n"); cv.set(x + 1, y, "m"); cv.set(x, y + 1, "m")


def riposte(cv):
    cv.line((6, 26), (24, 8), "w", width=2)            # blade
    cv.line((7, 26), (25, 8), "W")
    cv.line((5, 21), (11, 27), "m", width=2)           # crossguard
    arc(cv, 15, 15, 8, 9.5, 200, 330, "n")             # turning arrow
    cv.polygon([(22, 9), (26, 12), (21, 14)], "n")


def moonwell(cv):
    cv.polygon([(9, 6), (23, 6), (16, 16)], "w")       # hourglass top
    cv.polygon([(16, 16), (9, 26), (23, 26)], "w")
    cv.polygon([(13, 21), (19, 21), (21, 25), (11, 25)], "n")  # sand below
    cv.rect(8, 5, 24, 5, "m"); cv.rect(8, 26, 24, 26, "m")
    arc(cv, 23, 10, 0, 4, 0, 360, "n")                 # small crescent moon
    arc(cv, 25, 9, 0, 3.2, 0, 360, "t")


def cinderbrand(cv):
    cv.line((8, 24), (22, 10), "f", width=2)           # burning blade
    cv.line((9, 23), (23, 9), "F")
    cv.line((6, 20), (12, 26), "m", width=2)           # crossguard
    cv.line((5, 27), (7, 25), "d", width=2)            # grip
    for x, y in ((24, 6), (26, 13), (19, 5), (27, 9), (21, 16), (16, 11)):  # flying cinders
        cv.set(x, y, "f"); cv.set(x, y - 1, "F")


def void_heart(cv):
    cv.circle(11.5, 12, 5.5, "d")                      # heart of the void
    cv.circle(20.5, 12, 5.5, "d")
    cv.polygon([(6, 13), (26, 13), (16, 26)], "d")
    arc(cv, 16, 15, 0, 4.5, 0, 360, "v")
    arc(cv, 16, 15, 0, 2.2, 0, 360, "O")
    cv.set(10, 10, "n"); cv.set(11, 9, "m")


PAINTERS = {name: globals()[name] for name in SKILLS}


def icon(skill_id):
    cv = tile(SKILLS[skill_id])
    PAINTERS[skill_id](cv)
    return cv.image()


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "skills"
    out.mkdir(parents=True, exist_ok=True)
    imgs = []
    for sid in SKILLS:
        img = icon(sid)
        img.save(out / f"{sid}.png")
        imgs.append(img)
    print("wrote", len(imgs), "skill icons to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([imgs[:9], imgs[9:]], path, scale=6)
        print("wrote", path)


if __name__ == "__main__":
    main()
