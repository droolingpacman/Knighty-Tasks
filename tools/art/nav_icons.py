"""Makes the menu icons: the bottom tabs, the top-bar buttons and the stats.

Run from the project root:
    python3 tools/art/nav_icons.py [--preview out.png]

Writes to assets/sprites/icons/nav/:
    ledger.png    an open book with a check    (Ledger tab)
    self.png      a helmeted knight, a flame in his chest (Self tab)
    gear.png      a sword over a shield        (Gear tab)
    skills.png    a lightning bolt in a violet rune circle (Skills tab)
    shop.png      a stall with a striped awning (Shop tab)
    journal.png   a closed book, a gem on its clasp  (top bar menu: Past pages)
    settings.png  an iron cog                  (top bar menu: Settings)
    spoils.png    a sack of coins with an EXP orb on top (over the battle: earned while away)
    auto.png      a small plain cog            (the AUTO button, where it turns)
    menu.png      three steel bars             (top bar: the menu button)
    stat_*.png    growth rows: atk (sword), hp (heart), regen (green cross),
                  crit_rate (bullseye), crit_dmg (starburst), atk_speed (winged dagger),
                  power and vitality (the sword and heart with a cyan training arrow)
                  hero level points: might (war hammer), fortitude (kite shield),
                  fortune (coin pouch)
    alert.png     the red dot on tabs and tiles with something waiting (8x8)
    event.png     a violet pennant on a pole   (Past pages: a day with an event, 8x8, shown at 2x)
    expand.png    a double chevron up          (give the menu the battle's space)
    collapse.png  a double chevron down        (bring the battle back)
    previous.png, next.png
                  a chevron to either side     (Past pages: the month before and after)
    chest_ready.png
                  the daily chest, thrown open and shining
    edit.png, remove.png, check.png, power.png, trial.png
                  symbols the body font lacks: a quill, a red cross, a green check,
                  crossed swords (Combat Power, bosses) and a gold fleur-de-lis (trials)
    streak.png, pin.png
                  the Ledger's marks: a flame and a push pin, from the forge (forged/), shown at 2x
    lock.png      the padlock on what isn't open yet, from the forge too; 2x in a line or a button, 3x in a Form's slot

Drawn 16x16 so that shown at 3x they share the menus' pixel size (tools/art/ui.py SCALE), except PixelLab's, shown
at 2x: the bottom tabs, Past pages and Settings, 32x32 (images.json "nav"), and the stats, 24x24 ("stats").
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
    "v": "#7a5fd0", "V": "#a890ff",                                   # violet
    "w": "#6a4022", "W": "#9a6436",                                   # wood
}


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


def auto():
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


def event():
    cv = Canvas(8, 8, PALETTE)
    cv.blit([
        "OOOO....",
        "OPVVOO..",
        "OPVVVVO.",
        "OPvvvvvO",
        "OPvvvOO.",
        "OPOOO...",
        "OPO.....",
        "OOO.....",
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


def _turn(right):
    cv = Canvas(SIZE, SIZE, PALETTE)
    for i in range(6):                       # one bold chevron on its side, lit from above
        x = 5 + i if right else 10 - i
        for y, tone in ((2 + i, "S"), (13 - i, "s")):
            cv.rect(min(x, x + (1 if right else -1)), y, max(x, x + (1 if right else -1)), y, tone)
    cv.outline()
    return cv.image()


def previous():
    return _turn(False)


def following():
    return _turn(True)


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


def tab(name):
    """PixelLab's drawing of a bottom tab, 32x32: shown at 2x, standing on the bottom edge so all five share a line."""
    im = centered(Image.open(RAW / "nav" / f"{name}.png").convert("RGBA"))
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, im.height - im.getbbox()[3]))
    return out


def drawn(name, folder="stats"):
    """PixelLab's drawing, shown at 2x: a stat (24x24, the same room as these at 3x) or one of the menu's (32x32)."""
    return centered(Image.open(RAW / folder / f"{name}.png").convert("RGBA"))


def forged(name):
    """The forge's drawing (forge_pieces.py)."""
    return Image.open(RAW.parent / "forged" / f"{name}.png").convert("RGBA")


def lantern():
    """Vesper's lantern, for her Favors. The drawing's blue iron turns the near-black grey of the one she holds."""
    im = drawn("favors", "nav")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and b > r:
                grey = round(0.3 * r + 0.5 * g + 0.2 * b)
                px[x, y] = (grey + 3, grey, grey, a)
    return im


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
TABS = ("ledger", "self", "gear", "skills", "camp")
ICONS = {**{name: partial(tab, name) for name in TABS}, "chest_ready": chest_ready,
         **{name: partial(drawn, name, "nav") for name in ("journal", "settings", "fireside", "spoils")}, "favors": lantern, "auto": auto, "menu": menu, "alert": alert, "event": event, "expand": expand,
         "collapse": collapse, "previous": previous, "next": following, "edit": edit, "remove": remove, "check": check, "power": power, "trial": trial,
         **{name: partial(drawn, name) for name in STATS},
         **{name: partial(forged, name) for name in ("streak", "pin", "lock")},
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
