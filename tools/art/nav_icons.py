"""Makes the menu icons: the bottom tabs, the top-bar buttons and the stats.

Run from the project root:
    python3 tools/art/nav_icons.py [--preview out.png]

Writes to assets/sprites/icons/nav/:
    ledger.png    an open book with a check    (Ledger tab)
    self.png      a figure, a flame in its chest (Self tab)
    gear.png      a sword over a shield        (Gear tab)
    skills.png    a cyan lightning rune        (Skills tab)
    shop.png      a stall with a striped awning (Shop tab)
    journal.png   a leather book with a clasp  (top bar menu: Past pages)
    settings.png  an iron cog                  (top bar menu: Settings)
    menu.png      three steel bars             (top bar: the menu button)
    stat_*.png    growth rows: atk (sword), hp (heart), regen (green cross),
                  crit_rate (bullseye), crit_dmg (starburst), atk_speed (winged dagger),
                  power and vitality (the sword and heart with a cyan training arrow)
                  hero level points: might (war hammer), fortitude (kite shield),
                  fortune (coin pouch)
    alert.png     the red dot on tabs and tiles with something waiting (8x8)
    expand.png    a double chevron up          (give the menu the battle's space)
    collapse.png  a double chevron down        (bring the battle back)
    chest_ready.png
                  the daily chest, thrown open and shining
    edit.png, remove.png, check.png, power.png, trial.png
                  symbols the body font lacks: a quill, a red cross, a green check,
                  crossed swords (Combat Power, bosses) and a gold fleur-de-lis (trials)

16x16 so that shown at 3x they share the menus' pixel size (tools/art/ui.py SCALE). The stats are
PixelLab's (images.json "stats"), 24x24 and shown at 2x; it couldn't beat the others at this size.
"""

import math
import sys
from functools import partial
from pathlib import Path

from PIL import Image

from gear_icons import RAW, centered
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


def self_():
    cv = Canvas(SIZE, SIZE, PALETTE)
    cv.rect(6, 1, 10, 6, "d")                # head
    cv.rect(5, 2, 11, 5, "d")
    cv.rect(7, 7, 9, 7, "d")                 # neck
    cv.polygon([(4, 8), (12, 8), (14, 10), (14, 14), (2, 14), (2, 10)], "d")   # shoulders
    cv.rect(6, 1, 9, 1, "s")                 # light along the left
    cv.rect(5, 2, 5, 5, "s")
    cv.line((2, 10), (4, 8), "s")
    cv.rect(2, 11, 2, 14, "s")
    cv.set(8, 8, "y")                        # the flame in the chest
    cv.rect(7, 9, 8, 9, "y")
    cv.rect(7, 10, 9, 10, "y")
    cv.rect(6, 11, 10, 12, "y")
    cv.rect(7, 13, 9, 13, "y")
    cv.rect(7, 12, 9, 13, "R")
    cv.rect(8, 11, 8, 12, "P")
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


def drawn(name):
    """PixelLab's drawing of a stat, 24x24: shown at 2x it takes the same room as these at 3x."""
    return centered(Image.open(RAW / "stats" / f"{name}.png").convert("RGBA"))


def trained(name):
    """A stat's icon with a cyan up-arrow in the corner, for the Training rows."""
    im = drawn(name)
    cv = Canvas(im.width, im.height, PALETTE)
    cv.rect(18, 2, 18, 9, "K")
    for y, half in ((3, 1), (4, 2), (5, 3)):
        cv.rect(18 - half, y, 18 + half, y, "k")
    cv.rect(17, 6, 19, 10, "k")
    cv.rect(18, 2, 18, 9, "K")
    cv.outline()
    im.alpha_composite(cv.image())
    return im


STATS = ("stat_atk", "stat_hp", "stat_regen", "stat_crit_rate", "stat_crit_dmg", "stat_atk_speed", "stat_might",
         "stat_fortitude", "stat_fortune")
ICONS = {"ledger": ledger, "self": self_, "gear": gear, "skills": skills, "shop": shop, "chest_ready": chest_ready,
         "journal": journal, "settings": settings, "menu": menu, "alert": alert, "expand": expand,
         "collapse": collapse, "edit": edit, "remove": remove, "check": check, "power": power, "trial": trial,
         **{name: partial(drawn, name) for name in STATS},
         "stat_power": partial(trained, "stat_atk"), "stat_vitality": partial(trained, "stat_hp")}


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
