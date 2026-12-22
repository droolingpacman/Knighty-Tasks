"""Draws the 16x16 menu icons: the bottom tabs and the top-bar buttons.

Run from the project root:
    python3 tools/art/nav_icons.py [--preview out.png]

Writes to assets/sprites/icons/nav/:
    ledger.png    an open book with a check    (Ledger tab)
    hero.png      a great helm with a plume    (Hero tab)
    gear.png      a sword over a shield        (Gear tab)
    skills.png    a cyan lightning rune        (Skills tab)
    shop.png      a stall with a striped awning (Shop tab)
    journal.png   a leather book with a clasp  (top bar menu: Past pages)
    settings.png  an iron cog                  (top bar menu: Settings)
    menu.png      three steel bars             (top bar: the menu button)
    stat_*.png    Hero growth rows: atk (sword), hp (heart), regen (green cross),
                  crit_rate (bullseye), crit_dmg (starburst), atk_speed (chevrons),
                  power and vitality (the sword and heart with a cyan training arrow)
                  Hero level points: might (war hammer), fortitude (kite shield),
                  fortune (coin pouch)
    alert.png     the red dot on tabs and tiles with something waiting (8x8)
    expand.png    a double chevron up          (give the menu the battle's space)
    collapse.png  a double chevron down        (bring the battle back)
    chest.png, chest_ready.png
                  the daily chest: shut while it fills, thrown open and shining when ready
    edit.png, remove.png, check.png, power.png, trial.png
                  symbols the body font lacks: a quill, a red cross, a green check,
                  crossed swords (Combat Power, bosses) and a gold fleur-de-lis (trials)

16x16 so that shown at 3x they share the menus' pixel size (tools/art/ui.py SCALE).
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, preview

SIZE = 16

PALETTE = {
    "P": "#e6dbbd", "p": "#b4a27a", "q": "#8a7650", "i": "#4a3a2a",   # parchment, ink
    "g": "#6fcf6a", "G": "#3f8a3c",                                   # check
    "s": "#9aa4b2", "S": "#d4dbe4", "d": "#5a6272",                   # steel
    "r": "#b3242a", "R": "#e0484a",                                   # crimson
    "y": "#e0b84a", "Y": "#a07a30",                                   # gold
    "k": "#4fd1e0", "K": "#c8f7fc", "l": "#16707f",                   # rune cyan
    "w": "#6a4022", "W": "#9a6436",                                   # wood
    "b": "#5a2a1c", "B": "#7e3e28",                                   # leather
}


def ledger():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(1, 3, 14, 13, "B")               # cover, showing around the pages
    cv.rect(1, 13, 14, 13, "b")
    cv.rect(2, 2, 7, 11, "P")                # left page
    cv.rect(8, 2, 13, 11, "P")               # right page
    cv.rect(2, 12, 13, 12, "p")              # page edges
    cv.rect(7, 3, 8, 12, "p")                # gutter
    cv.rect(7, 2, 8, 2, "q")
    for y in (4, 6, 8):
        cv.line((3, y), (5, y), "i")
    cv.outline()
    cv.line((8, 8), (10, 10), "g", 2)        # big check over the right page
    cv.line((10, 10), (13, 4), "g", 2)
    cv.outline("G", skip=("O",))
    return cv.image()


def hero():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.polygon([(4, 4), (12, 4), (13, 7), (13, 14), (3, 14), (3, 7)], "s")   # helm
    cv.rect(3, 4, 4, 14, "S")                                                # lit side
    cv.rect(12, 6, 12, 14, "d")                                              # dark side
    cv.rect(8, 4, 8, 14, "d")                                                # ridge
    cv.rect(4, 7, 12, 8, "O")                                                # eye slit
    cv.rect(8, 10, 8, 12, "O")                                               # breaths
    cv.rect(6, 11, 6, 12, "O"); cv.rect(10, 11, 10, 12, "O")
    cv.rect(6, 1, 10, 3, "r")                                                # plume
    cv.rect(7, 1, 8, 1, "R")
    cv.outline()
    return cv.image()


def gear():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((2, 2), (11, 11), "S", 2)        # blade
    cv.line((3, 2), (11, 10), "s")
    cv.line((9, 13), (13, 9), "Y", 2)        # cross guard
    cv.line((12, 12), (14, 14), "w", 2)      # grip
    # small heater shield behind, bottom-left
    cv.polygon([(1, 8), (8, 8), (8, 11), (4.5, 15), (1, 11)], "r")
    cv.rect(1, 8, 8, 8, "y")
    cv.rect(4, 9, 5, 13, "y")
    cv.rect(1, 9, 2, 11, "R")
    cv.outline()
    return cv.image()


def skills():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.polygon([(9, 1), (3, 9), (7, 9), (5, 15), (13, 6), (9, 6), (11, 1)], "k")
    cv.polygon([(9, 1), (4.5, 7.5), (6.5, 7.5), (10, 2)], "K")
    cv.polygon([(13, 6), (6, 14), (11, 7)], "l")
    cv.outline()
    return cv.image()


def shop():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for x in (3, 13):                        # posts
        cv.rect(x, 7, x, 14, "w")
    cv.rect(4, 8, 12, 10, "i")               # the dark inside
    cv.rect(2, 11, 14, 14, "W")              # counter
    cv.rect(2, 13, 14, 14, "w")
    cv.rect(5, 9, 6, 10, "k")                # wares: a vial and a coin
    cv.rect(10, 9, 11, 10, "y")
    for i, x in enumerate(range(1, 15, 2)):  # striped awning with a scalloped hem
        c = "r" if i % 2 == 0 else "P"
        cv.rect(x, 2, x + 1, 6 + (i % 2 == 0), c)
        cv.rect(x, 2, x + 1, 2, "R" if c == "r" else "p")
    cv.outline()
    return cv.image()


def _chest_body(cv):
    cv.rect(2, 8, 14, 14, "W")
    cv.rect(2, 11, 14, 14, "w")
    for x in (2, 14):
        cv.rect(x, 8, x, 14, "Y")
    cv.rect(2, 8, 14, 8, "y")
    cv.rect(7, 8, 9, 11, "y")                # lock
    cv.set(8, 10, "O")


def chest():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.polygon([(2, 7), (4, 4), (12, 4), (14, 7)], "W")
    cv.rect(2, 6, 14, 7, "w")
    for x in (2, 14):
        cv.rect(x, 6, x, 7, "Y")
    _chest_body(cv)
    cv.outline()
    return cv.image()


def chest_ready():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(2, 2, 14, 4, "w")                # lid thrown back
    cv.rect(2, 2, 14, 2, "W")
    for x in (2, 14):
        cv.rect(x, 2, x, 4, "Y")
    cv.rect(3, 5, 13, 7, "y")                # gold heaped inside
    for x in (4, 7, 8, 11):
        cv.set(x, 5, "P")
    _chest_body(cv)
    cv.outline()
    for x, y in ((1, 0), (8, 0), (15, 0), (5, 1), (11, 1)):  # light
        cv.set(x, y, "y")
    return cv.image()


def journal():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(3, 2, 13, 14, "b")               # cover
    cv.rect(3, 2, 4, 14, "B")                # spine
    cv.rect(12, 3, 13, 13, "P")              # page edges
    cv.rect(13, 3, 13, 13, "p")
    cv.rect(6, 5, 10, 7, "B")                # title plate
    cv.rect(7, 6, 9, 6, "y")
    cv.rect(11, 8, 14, 10, "y")              # clasp
    cv.set(14, 9, "Y")
    cv.rect(3, 14, 13, 14, "B")
    cv.outline()
    return cv.image()


def settings():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cx = cy = 7.5
    for n in range(8):                       # teeth
        a = n * math.pi / 4
        x, y = cx + 5.6 * math.cos(a), cy + 5.6 * math.sin(a)
        cv.rect(round(x - 1.2), round(y - 1.2), round(x + 0.6), round(y + 0.6), "s")
    cv.circle(cx, cy, 5, "s")
    cv.recolor_where(lambda x, y, k: "S" if x + y < 12 else ("d" if x + y > 17 else None))
    cv.circle(cx, cy, 2, "O")        # axle hole
    cv.circle(cx, cy, 1.2, "d")
    cv.outline()
    return cv.image()


def stat_atk():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((12, 2), (5, 9), "S", 2)         # blade, tip top-right
    cv.line((13, 2), (6, 9), "s")
    cv.line((3, 8), (8, 13), "y", 2)         # cross guard
    cv.line((4, 11), (2, 13), "w", 2)        # grip
    cv.set(1, 14, "Y")                       # pommel
    cv.outline()
    return cv.image()


def _heart(cv, key="r", hi="R"):
    for y in range(SIZE):
        for x in range(SIZE):
            u, v = (x + 0.5 - 8) / 6.2, -(y + 0.5 - 8.5) / 6.2
            if (u * u + v * v - 1) ** 3 - u * u * v ** 3 <= 0:
                cv.set(x, y, key)
    cv.rect(4, 4, 5, 5, hi)


def stat_hp():
    cv = Canvas(SIZE, SIZE, PALETTE)
    _heart(cv)
    cv.outline()
    return cv.image()


def stat_regen():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(6, 2, 9, 13, "g")                # green cross
    cv.rect(2, 6, 13, 9, "g")
    cv.rect(6, 2, 6, 13, "P"); cv.rect(2, 6, 13, 6, "P")
    cv.rect(9, 7, 9, 13, "G"); cv.rect(7, 9, 13, 9, "G")
    cv.outline()
    return cv.image()


def stat_crit_rate():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.circle(7.5, 7.5, 6.5, "r")            # bullseye
    cv.circle(7.5, 7.5, 4.6, "P")
    cv.circle(7.5, 7.5, 2.8, "r")
    cv.rect(7, 7, 8, 8, "P")
    cv.outline()
    return cv.image()


def stat_crit_dmg():
    cv = Canvas(SIZE, SIZE, PALETTE)
    pts = []
    for n in range(16):                      # jagged starburst
        a = n * math.pi / 8
        r = 7 if n % 2 == 0 else 3.6
        pts.append((7.5 + r * math.cos(a), 7.5 + r * math.sin(a)))
    cv.polygon(pts, "y")
    cv.circle(7.5, 7.5, 3, "R")
    cv.circle(7, 7, 1.4, "P")
    cv.outline()
    return cv.image()


def stat_atk_speed():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for x0, k in ((1, "d"), (5, "s"), (9, "S")):  # three chevrons, faster toward the front
        cv.line((x0, 3), (x0 + 4, 7), k, 2)
        cv.line((x0 + 4, 8), (x0, 12), k, 2)
    cv.outline()
    return cv.image()


def _train_arrow(cv):
    cv.set(12, 1, "K")                       # cyan up-arrow in the corner
    cv.rect(11, 2, 13, 2, "k")
    cv.rect(10, 3, 14, 3, "k")
    cv.rect(11, 4, 13, 7, "k")
    cv.rect(12, 2, 12, 7, "K")


def stat_power():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((9, 5), (4, 10), "S", 2)
    cv.line((2, 9), (6, 13), "y", 2)
    cv.line((3, 12), (1, 14), "w", 2)
    _train_arrow(cv)
    cv.outline()
    return cv.image()


def stat_vitality():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for y in range(SIZE):
        for x in range(SIZE):
            u, v = (x + 0.5 - 6.5) / 5.4, -(y + 0.5 - 10) / 5.4
            if (u * u + v * v - 1) ** 3 - u * u * v ** 3 <= 0:
                cv.set(x, y, "r")
    cv.rect(3, 6, 4, 7, "R")
    _train_arrow(cv)
    cv.outline()
    return cv.image()


def alert():
    cv = Canvas(8, 8, PALETTE)
    cv.blit([
        "..OOOO..",
        ".ORRRRO.",
        "ORPRRRRO",
        "ORRRRRRO",
        "ORRRRRrO",
        "ORRRRRrO",
        ".OrrrrO.",
        "..OOOO..",
    ], 0, 0)
    return cv.image()


def _chevrons(up):
    cv = Canvas(SIZE, SIZE, PALETTE)
    for top, lit in ((3, "S"), (8, "s")):
        for i in range(6):
            y = top + (5 - i if up else i)
            for x in (2 + i, 13 - i):
                cv.set(x, y, lit)
                cv.set(x, y + 1, "d" if lit == "s" else "s")
    cv.outline()
    return cv.image()


def expand():
    return _chevrons(True)


def collapse():
    return _chevrons(False)


def edit():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.polygon([(15, 0), (8, 2), (4, 9), (6, 11), (13, 7)], "P")   # feather vane
    cv.polygon([(15, 0), (13, 7), (6, 11), (10, 5)], "p")          # its shaded half
    cv.line((14, 1), (4, 11), "q")                                 # shaft
    cv.line((4, 11), (2, 13), "i", 2)                              # nib
    cv.set(1, 14, "O")
    cv.outline()
    return cv.image()


def remove():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((3, 3), (12, 12), "R", 3)
    cv.line((12, 3), (3, 12), "R", 3)
    cv.line((4, 3), (12, 11), "r")
    cv.line((11, 3), (3, 11), "r")
    cv.outline()
    return cv.image()


def check():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((2, 8), (6, 12), "g", 3)
    cv.line((6, 12), (13, 3), "g", 3)
    cv.line((3, 9), (6, 12), "G")
    cv.line((6, 12), (12, 4), "G")
    cv.outline()
    return cv.image()


def stat_might():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.line((2, 14), (10, 6), "w", 2)        # haft, from bottom-left
    cv.line((3, 14), (10, 7), "W")
    cv.polygon([(7, 4), (11, 0), (15, 4), (11, 8)], "s")  # square hammer head, turned 45 degrees
    cv.line((8, 4), (11, 1), "S")
    cv.line((11, 7), (14, 4), "d")
    cv.set(1, 15, "Y")                       # butt cap
    cv.outline()
    return cv.image()


def stat_fortitude():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.polygon([(2, 2), (13, 2), (13, 8), (7.5, 14.5), (2, 8)], "s")  # kite shield
    cv.polygon([(2, 2), (7, 2), (7, 13), (2, 8)], "S")                 # lit left half
    cv.rect(7, 3, 8, 12, "r")                                          # crimson cross
    cv.rect(3, 6, 12, 7, "r")
    cv.rect(7, 3, 7, 12, "R"); cv.rect(3, 6, 12, 6, "R")
    cv.outline()
    return cv.image()


def stat_fortune():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.circle(7.5, 10, 5.2, "B")             # leather pouch
    cv.circle(6, 9, 2.2, "W")
    cv.rect(5, 4, 10, 5, "b")                # gathered neck and tie
    cv.rect(4, 2, 11, 3, "B")
    cv.set(12, 3, "b"); cv.set(13, 4, "b")   # string end
    cv.circle(11.5, 12.5, 2.6, "y")          # a coin spilling out
    cv.set(11, 12, "P"); cv.set(12, 14, "Y"); cv.set(13, 13, "Y")
    cv.outline()
    return cv.image()


def power():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for flip in (False, True):               # two swords crossed, tips up
        f = (lambda x: 15 - x) if flip else (lambda x: x)
        cv.line((f(13), 1), (f(4), 10), "S", 2)
        cv.line((f(2), 9), (f(6), 13), "y", 2)
        cv.line((f(3), 12), (f(1), 14), "w", 2)
    cv.outline()
    return cv.image()


def trial():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.blit([                                 # a fleur-de-lis, the trial's mark
        ".......y........",
        "......yYy.......",
        "......yYy.......",
        ".....yyYyy......",
        "..yy..yYy..yy...",
        ".yYYy.yYy.yYYy..",
        ".yY.yyyYyyy.Yy..",
        "..y..yyYyy..y...",
        ".....yyyyy......",
        "...yyyyyyyyy....",
        "...YYYYYYYYY....",
        "......yYy.......",
        ".....yy.yy......",
        "....yy...yy.....",
    ], 0, 1)
    cv.outline()
    return cv.image()


def menu():
    cv = Canvas(SIZE, SIZE, PALETTE)
    for y in (3, 7, 11):                     # three bars, lit along the top
        cv.rect(2, y, 13, y + 1, "s")
        cv.rect(2, y, 13, y, "S")
        cv.set(13, y + 1, "d")
    cv.outline()
    return cv.image()


ICONS = {"ledger": ledger, "hero": hero, "gear": gear, "skills": skills, "shop": shop,
         "chest": chest, "chest_ready": chest_ready,
         "journal": journal, "settings": settings, "menu": menu,
         "stat_atk": stat_atk, "stat_hp": stat_hp, "stat_regen": stat_regen, "stat_crit_rate": stat_crit_rate,
         "stat_crit_dmg": stat_crit_dmg, "stat_atk_speed": stat_atk_speed, "stat_power": stat_power,
         "stat_vitality": stat_vitality, "stat_might": stat_might, "stat_fortitude": stat_fortitude,
         "stat_fortune": stat_fortune, "alert": alert, "expand": expand, "collapse": collapse,
         "edit": edit, "remove": remove, "check": check, "power": power, "trial": trial}


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "nav"
    out.mkdir(parents=True, exist_ok=True)
    images = {name: fn() for name, fn in ICONS.items()}
    for name, img in images.items():
        img.save(out / f"{name}.png")
    print("wrote", ", ".join(images), "to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([list(images.values())], path, scale=10)
        print("wrote", path)


if __name__ == "__main__":
    main()
