"""Medieval UI kit: forged-iron buttons, framed panels, banner tabs, sliders,
toggles and bars -> assets/sprites/ui/*.png

Drawn at 1 pixel per art pixel, then scaled x3 (SCALE) so the menus have the
same chunky pixels as the sprites. Each piece is a nine-patch: corners stay
put, edges and centers stretch, and MARGINS (in art pixels) says where the
cuts are; scripts/ui/ui_theme.gd uses the same numbers.

Look: dark iron with small rivets on a stone wall, old gold trim on what is picked or
in use, and crimson with bright rivets only for the main action and the open bottom tab.
"""
import json
import random
from pathlib import Path

from PIL import Image

SCALE = 3
OUT = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "ui"

INK = "#0b0c10"
IRON = {"face": "#343943", "light": "#59606d", "hi": "#8a93a3", "dark": "#1d2026", "scratch": "#2a2e36"}
IRON_HOVER = {"face": "#3d434e", "light": "#69717f", "hi": "#a3adba", "dark": "#22262d", "scratch": "#323742"}
IRON_DOWN = {"face": "#262a31", "light": "#1d2026", "hi": "#3a404c", "dark": "#4a515d", "scratch": "#20232a"}
IRON_OFF = {"face": "#24272d", "light": "#2e3239", "hi": "#3a3e46", "dark": "#191b1f", "scratch": "#212429"}
BLOOD = {"face": "#6e1a1a", "light": "#9a2a24", "hi": "#c8483a", "dark": "#3e0c0c", "scratch": "#5a1414"}
BLOOD_HOVER = {"face": "#7e2020", "light": "#ad3329", "hi": "#dc5a44", "dark": "#460e0e", "scratch": "#681818"}
BLOOD_DOWN = {"face": "#521212", "light": "#3e0c0c", "hi": "#6e1a1a", "dark": "#8a2420", "scratch": "#481010"}
# Ordinary buttons and tabs: darker than the frames, with small dull rivets, so a full page stays calm.
QUIET = {"face": "#2b2f37", "light": "#474d59", "hi": "#5b6270", "dark": "#1a1c21", "scratch": "#262a31"}
QUIET_HOVER = {"face": "#333842", "light": "#565d6a", "hi": "#6c7484", "dark": "#1f2228", "scratch": "#2d313a"}
QUIET_DOWN = {"face": "#1f2228", "light": "#15171b", "hi": "#2a2e36", "dark": "#3a404c", "scratch": "#1b1d22"}
QUIET_OFF = {"face": "#1d1f24", "light": "#292c33", "hi": None, "dark": "#16181c", "scratch": None}
TAB = {"face": "#1f2127", "light": "#343841", "hi": "#434852", "dark": "#141519", "scratch": "#1b1d22"}
DULL_RIVET = {"rivet": "#3e444f", "rivet_hi": "#828b9a"}
GOLD = {"rivet": "#a08040", "rivet_hi": "#f0d890", "trim": "#8a6a2a", "trim_hi": "#e0b84a"}
STEEL_RIVET = {"rivet": "#5a6272", "rivet_hi": "#c8d0da"}
SLATE = {"face": "#1a1c21", "dot": "#202329", "dot2": "#16181c"}

MARGINS = {}


def rgba(h, a=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)


class Px:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), rgba(c) if isinstance(c, str) else c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)

    def hline(self, x0, x1, y, c):
        self.rect(x0, y, x1, y, c)

    def vline(self, x, y0, y1, c):
        self.rect(x, y0, x, y1, c)

    def save(self, name, margin):
        OUT.mkdir(parents=True, exist_ok=True)
        self.img.resize((self.w * SCALE, self.h * SCALE), Image.NEAREST).save(OUT / f"{name}.png")
        MARGINS[name] = margin


def scratches(p, x0, y0, x1, y1, col, n, seed):
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randint(x0, x1), r.randint(y0, y1)
        for k in range(r.randint(1, 3)):
            p.set(x + k, y + (k if r.random() < 0.3 else 0), col)


def rivet(p, x, y, col):
    p.set(x, y, col["rivet"])
    p.set(x - 1, y - 1, col["rivet_hi"]) if False else None
    p.set(x, y, col["rivet_hi"])
    p.set(x + 1, y, col["rivet"])
    p.set(x, y + 1, col["rivet"])
    p.set(x + 1, y + 1, INK)


def plate(w, h, c, rivets=None, notch=True, seed=1):
    """A beveled metal plate: ink outline, light top-left, dark bottom-right."""
    p = Px(w, h)
    p.rect(1, 1, w - 2, h - 2, c["face"])
    if c["scratch"]:
        scratches(p, 3, 3, w - 5, h - 5, c["scratch"], (w * h) // 40, seed)
    p.hline(1, w - 2, 1, c["light"])
    p.vline(1, 1, h - 2, c["light"])
    p.hline(2, w - 3, 2, c["hi"]) if c["hi"] else None
    p.hline(1, w - 2, h - 2, c["dark"])
    p.vline(w - 2, 1, h - 2, c["dark"])
    # outline
    p.hline(1, w - 2, 0, INK)
    p.hline(1, w - 2, h - 1, INK)
    p.vline(0, 1, h - 2, INK)
    p.vline(w - 1, 1, h - 2, INK)
    if not notch:
        for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
            p.set(x, y, INK)
    if rivets:
        for x, y in ((3, 3), (w - 5, 3), (3, h - 5), (w - 5, h - 5)):
            rivet(p, x, y, rivets)
    return p


def buttons():
    for name, c, riv in (("button", QUIET, DULL_RIVET), ("button_hover", QUIET_HOVER, DULL_RIVET),
                         ("button_pressed", QUIET_DOWN, DULL_RIVET), ("button_disabled", QUIET_OFF, None),
                         ("accent", BLOOD, GOLD), ("accent_hover", BLOOD_HOVER, GOLD),
                         ("accent_pressed", BLOOD_DOWN, GOLD)):
        p = plate(18, 16, c, riv, seed=len(name))
        if name.startswith("accent"):  # old gold trim inside the bevel
            p.hline(3, 14, 1, GOLD["trim_hi"] if "pressed" not in name else GOLD["trim"])
            p.hline(3, 14, 14, GOLD["trim"])
        p.save(name, 6)


def panels():
    # Main frame: slate field, iron border, gold-riveted corner brackets.
    w = h = 26
    p = Px(w, h)
    p.rect(1, 1, w - 2, h - 2, SLATE["face"])
    r = random.Random(3)
    for y in range(4, h - 4):
        for x in range(4, w - 4):
            v = r.random()
            if v < 0.08:
                p.set(x, y, SLATE["dot"])
            elif v < 0.14:
                p.set(x, y, SLATE["dot2"])
    for i, col in ((1, IRON["light"]), (2, IRON["face"]), (3, IRON["dark"])):
        p.hline(i, w - 1 - i, i, col)
        p.vline(i, i, h - 1 - i, col if i != 3 else IRON["dark"])
        p.hline(i, w - 1 - i, h - 1 - i, IRON["dark"] if i != 1 else IRON["face"])
        p.vline(w - 1 - i, i, h - 1 - i, IRON["dark"] if i != 1 else IRON["face"])
    p.hline(1, w - 2, 0, INK); p.hline(1, w - 2, h - 1, INK)
    p.vline(0, 1, h - 2, INK); p.vline(w - 1, 1, h - 2, INK)
    for cx, cy, sx, sy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        for k in range(7):  # L-shaped bracket
            p.set(cx + sx * k, cy, INK); p.set(cx, cy + sy * k, INK)
            p.set(cx + sx * k, cy + sy, IRON["hi"] if k < 6 else INK)
            p.set(cx + sx, cy + sy * k, IRON["hi"] if k < 6 else INK)
            p.set(cx + sx * k, cy + sy * 2, IRON["light"] if k < 5 else INK)
            p.set(cx + sx * 2, cy + sy * k, IRON["light"] if k < 5 else INK)
        rivet(p, cx + sx * 3 - (1 if sx < 0 else 0), cy + sy * 3 - (1 if sy < 0 else 0), GOLD)
    p.save("panel", 8)

    # Inset slot: recessed, for list rows and fields.
    w = h = 14
    p = Px(w, h)
    p.rect(1, 1, w - 2, h - 2, "#15171b")
    p.hline(1, w - 2, 1, "#0e0f12"); p.vline(1, 1, h - 2, "#0e0f12")
    p.hline(2, w - 3, 2, "#121418")
    p.hline(1, w - 2, h - 2, "#2a2e36"); p.vline(w - 2, 2, h - 2, "#2a2e36")
    p.hline(1, w - 2, 0, INK); p.hline(1, w - 2, h - 1, INK)
    p.vline(0, 1, h - 2, INK); p.vline(w - 1, 1, h - 2, INK)
    p.save("inset", 4)

    # Top bar strip: dark iron with a riveted lower edge.
    p = Px(16, 12)
    p.rect(0, 0, 15, 11, "#101216")
    p.hline(0, 15, 8, IRON["dark"]); p.hline(0, 15, 9, IRON["face"]); p.hline(0, 15, 10, IRON["dark"])
    p.hline(0, 15, 11, INK)
    rivet(p, 7, 9, STEEL_RIVET)
    p.save("topbar", 4)


def tabs():
    # Bottom tabs: dark iron plates; the selected one is a crimson banner with a gold top edge.
    for name, c, top in (("tab", TAB, None), ("tab_hover", QUIET, None), ("tab_selected", BLOOD, GOLD)):
        p = plate(16, 16, c, None, seed=7)
        if not top:
            for x in (3, 11):
                rivet(p, x, 3, DULL_RIVET)
        if top:
            p.hline(1, 14, 1, top["trim_hi"]); p.hline(1, 14, 2, top["trim"])
            p.set(7, 14, top["trim_hi"]); p.set(8, 14, top["trim_hi"]); p.set(7, 13, top["trim"]); p.set(8, 13, top["trim"])
        p.save(name, 5)


def pages():
    """What menu pages are built on: the wall, the band across the top, its tabs, slots and plates."""
    # The wall behind every page: courses of dark dressed stone, faint enough to read text over.
    w, h = 40, 24
    p = Px(w, h)
    r = random.Random(11)
    for row in range(2):
        y0 = row * 12
        off = 0 if row == 0 else 10
        for k in range(2):
            face = ["#131419", "#15161b", "#121318", "#14151a"][row * 2 + k]
            for y in range(y0, y0 + 12):
                for x in range(20):
                    px = (off + k * 20 + x) % w
                    c = face
                    if y == y0 + 11 or x == 19:
                        c = "#0c0d10"  # mortar
                    elif y == y0 or x == 0:
                        c = "#1a1b21"  # lit edge
                    elif r.random() < 0.05:
                        c = "#17181e" if r.random() < 0.5 else "#101115"
                    p.set(px, y, c)
    p.save("stone", 0)

    # The band across the top of a page: iron, a light upper edge, rivets along the lower one.
    p = Px(24, 14)
    p.rect(0, 0, 23, 13, "#1c1e24")
    p.hline(0, 23, 0, INK); p.hline(0, 23, 1, IRON["light"]); p.hline(0, 23, 2, "#262a31")
    p.hline(0, 23, 10, IRON["dark"]); p.hline(0, 23, 11, IRON["face"]); p.hline(0, 23, 12, IRON["dark"])
    p.hline(0, 23, 13, INK)
    rivet(p, 11, 11, GOLD)
    p.save("band", 4)

    # Page tabs: a sunken plate, and the open page's raised one with gold trim and a pointed gold drop.
    p = Px(17, 16)
    p.rect(1, 1, 15, 14, "#17191d")
    p.hline(1, 15, 1, "#101115"); p.hline(1, 15, 14, "#2a2e36")
    p.hline(1, 15, 0, INK); p.hline(1, 15, 15, INK); p.vline(0, 1, 14, INK); p.vline(16, 1, 14, INK)
    p.save("page_tab", 5)
    p = Px(17, 16)
    p.rect(1, 1, 15, 14, "#2b2620")
    p.rect(2, 9, 14, 13, "#241f1b")
    p.hline(1, 15, 1, GOLD["trim_hi"]); p.hline(1, 15, 2, GOLD["trim"]); p.hline(1, 15, 14, GOLD["trim"])
    p.vline(1, 2, 13, GOLD["trim"]); p.vline(15, 2, 13, GOLD["trim"])
    p.hline(1, 15, 0, INK); p.hline(1, 15, 15, INK); p.vline(0, 1, 14, INK); p.vline(16, 1, 14, INK)
    for x, y in ((2, 3), (14, 3), (2, 13), (14, 13)):
        p.set(x, y, GOLD["rivet_hi"])
    p.save("page_tab_on", 5)

    # A socket in the wall for a skill: an iron ring with a gold stud in each corner.
    w = 18
    p = Px(w, w)
    p.rect(0, 0, w - 1, w - 1, INK)
    p.rect(1, 1, w - 2, w - 2, IRON["face"])
    p.hline(1, w - 2, 1, IRON["hi"]); p.vline(1, 1, w - 2, IRON["light"])
    p.hline(1, w - 2, w - 2, IRON["dark"]); p.vline(w - 2, 1, w - 2, IRON["dark"])
    p.rect(3, 3, w - 4, w - 4, "#0c0d10")
    p.hline(4, w - 5, w - 4, "#1a1b21")
    for x in (0, w - 1):  # notched corners
        for y in (0, w - 1):
            p.set(x, y, (0, 0, 0, 0))
    for x in (1, w - 3):
        for y in (1, w - 3):
            p.rect(x, y, x + 1, y + 1, GOLD["rivet"]); p.set(x, y, GOLD["rivet_hi"])
    p.save("socket", 5)

    # Lamplight on a plate (Vesper's guide): only what the light adds, laid over any piece above. The bevel turns
    # to bright gold, a rivet of light sits in each corner, and the warmth fades before the label, even on a short page tab.
    w = 20
    p = Px(w, w)
    for i, a in ((2, 95), (3, 52), (4, 22), (5, 8)):
        for k in range(i, w - i):
            for x, y in ((k, i), (k, w - 1 - i), (i, k), (w - 1 - i, k)):
                p.set(x, y, rgba("#e8952e", a))
    p.hline(2, w - 3, 1, "#ffe08a"); p.vline(1, 2, w - 3, GOLD["trim_hi"])
    p.hline(2, w - 3, w - 2, GOLD["rivet"]); p.vline(w - 2, 2, w - 3, GOLD["rivet"])
    for x in (1, w - 2):
        for y in (1, w - 2):
            p.set(x, y, "#fff0b8")
    p.save("lit", 7)

    # The see-through plate over the battle: a thin iron edge with gold corner brackets.
    w, h = 16, 14
    p = Px(w, h)
    p.rect(0, 0, w - 1, h - 1, (9, 9, 14, 150))
    edge = (74, 81, 93, 190)
    p.hline(0, w - 1, 0, edge); p.hline(0, w - 1, h - 1, edge); p.vline(0, 0, h - 1, edge); p.vline(w - 1, 0, h - 1, edge)
    for x, sx in ((0, 1), (w - 1, -1)):
        for y, sy in ((0, 1), (h - 1, -1)):
            for k in range(4):
                p.set(x + sx * k, y, GOLD["trim_hi"] if k < 2 else GOLD["trim"])
                p.set(x, y + sy * k, GOLD["trim_hi"] if k < 2 else GOLD["trim"])
            p.set(x + sx, y + sy, GOLD["trim"])
    p.save("overlay", 5)


def dialogs():
    """Pop-ups: the stone wall in an iron frame with gold corner studs, and the pick list's arrow."""
    wall = Image.open(OUT / "stone.png").convert("RGBA")
    wall = wall.resize((wall.width // SCALE, wall.height // SCALE), Image.NEAREST)
    m = 6
    w, h = wall.width + 2 * m, wall.height + 2 * m
    p = Px(w, h)
    for y in range(h):
        for x in range(w):  # the wall runs on under the frame, so the middle tiles without a seam
            p.set(x, y, wall.getpixel(((x - m) % wall.width, (y - m) % wall.height)))
    for i, top, low in ((0, INK, INK), (1, IRON["hi"], IRON["dark"]), (2, IRON["face"], IRON["face"]), (3, IRON["dark"], INK)):
        p.hline(i, w - 1 - i, i, top); p.vline(i, i, h - 1 - i, top)
        p.hline(i, w - 1 - i, h - 1 - i, low); p.vline(w - 1 - i, i, h - 1 - i, low)
    for x in (0, w - 5):
        for y in (0, h - 5):
            p.rect(x, y, x + 4, y + 4, INK)
            p.rect(x + 1, y + 1, x + 3, y + 3, GOLD["rivet"])
            p.hline(x + 1, x + 3, y + 1, GOLD["rivet_hi"]); p.vline(x + 1, y + 1, y + 3, GOLD["trim_hi"])
            p.set(x + 3, y + 3, GOLD["trim"])
    p.save("dialog", m)
    p = Px(9, 5)
    for i in range(5):
        p.hline(i, 8 - i, i, GOLD["trim_hi"] if i == 0 else GOLD["rivet"])
    p.save("arrow_down", 0)


def bars():
    # Trough and a light fill that the game tints (StyleBoxTexture.modulate_color).
    p = Px(8, 8)
    p.rect(1, 1, 6, 6, "#0b0c10")
    p.hline(1, 6, 1, "#060709")
    p.hline(1, 6, 6, "#2a2e36")
    p.hline(1, 6, 0, INK); p.hline(1, 6, 7, INK); p.vline(0, 1, 6, INK); p.vline(7, 1, 6, INK)
    p.save("bar_bg", 3)
    p = Px(8, 8)
    p.rect(0, 0, 7, 7, "#c8c8c8")
    p.hline(0, 7, 0, "#ffffff"); p.hline(0, 7, 1, "#e8e8e8")
    p.hline(0, 7, 6, "#8a8a8a"); p.hline(0, 7, 7, "#6a6a6a")
    p.save("bar_fill", 2)


def toggles():
    # CheckButton lever: a slot with a knob (off: iron, left; on: gold, right, ember glow).
    for name, on in (("toggle_off", False), ("toggle_on", True)):
        p = Px(18, 10)
        p.rect(1, 2, 16, 7, "#0e0f12")
        p.hline(1, 16, 1, INK); p.hline(1, 16, 8, INK); p.vline(0, 2, 7, INK); p.vline(17, 2, 7, INK)
        if on:
            p.rect(2, 3, 15, 6, "#5a1414"); p.hline(2, 15, 3, "#8e1b1b")
        kx = 10 if on else 1
        c = GOLD if on else STEEL_RIVET
        p.rect(kx, 0, kx + 6, 9, INK)
        p.rect(kx + 1, 1, kx + 5, 8, c["rivet"])
        p.hline(kx + 1, kx + 5, 1, c["rivet_hi"]); p.vline(kx + 1, 1, 8, c["rivet_hi"])
        p.hline(kx + 2, kx + 5, 8, "#3a2c1c" if on else "#2a2e36")
        p.save(name, 0)
    # CheckBox: iron box, crimson cross when ticked.
    for name, on in (("check_off", False), ("check_on", True)):
        p = plate(11, 11, IRON, None, seed=2)
        p.rect(2, 2, 8, 8, "#0e0f12")
        if on:
            for i in range(5):
                p.set(3 + i, 3 + i, "#c8483a"); p.set(7 - i, 3 + i, "#c8483a")
                p.set(3 + i, 4 + i, "#6e1a1a") if i < 4 else None
        p.save(name, 0)


def slider():
    p = Px(8, 6)  # track
    p.rect(1, 1, 6, 4, "#0e0f12"); p.hline(1, 6, 4, "#2a2e36")
    p.hline(1, 6, 0, INK); p.hline(1, 6, 5, INK); p.vline(0, 1, 4, INK); p.vline(7, 1, 4, INK)
    p.save("slider", 2)
    p = Px(8, 6)  # filled part
    p.rect(1, 1, 6, 4, "#6e1a1a"); p.hline(1, 6, 1, "#9a2a24")
    p.hline(1, 6, 0, INK); p.hline(1, 6, 5, INK); p.vline(0, 1, 4, INK); p.vline(7, 1, 4, INK)
    p.save("slider_fill", 2)
    p = Px(9, 11)  # grabber: a small heater shield
    shape = ["..OOOOO..", ".OyyyyyO.", "OyYYYYYyO", "OyYrrrYyO", "OyYrrrYyO", "OyYYrYYyO",
             "OyyYYYyyO", ".OyyYyyO.", "..OyyyO..", "...OyO...", "....O...."]
    cols = {"O": INK, "y": GOLD["rivet"], "Y": GOLD["trim_hi"], "r": "#8e1b1b"}
    for y, row in enumerate(shape):
        for x, ch in enumerate(row):
            if ch != ".":
                p.set(x, y, cols[ch])
    p.save("grabber", 0)


def scrollbar():
    p = Px(4, 8)
    p.rect(0, 0, 3, 7, "#0e0f12"); p.vline(0, 0, 7, INK); p.vline(3, 0, 7, INK)
    p.save("scroll", 2)
    p = Px(4, 8)
    p.rect(0, 0, 3, 7, IRON["light"]); p.vline(0, 0, 7, INK); p.vline(3, 0, 7, INK)
    p.hline(1, 2, 0, INK); p.hline(1, 2, 7, INK); p.vline(1, 1, 6, IRON["hi"])
    p.save("scroll_grab", 3)


def divider():
    """A thin rule with a sword-hilt diamond in the middle, for section titles."""
    p = Px(40, 5)
    p.hline(0, 39, 2, IRON["dark"]); p.hline(2, 37, 2, IRON["light"])
    for dx, col in ((0, GOLD["trim_hi"]), (1, GOLD["rivet"])):
        p.set(19 - dx, 2, col); p.set(20 + dx, 2, col)
    p.set(19, 1, GOLD["trim_hi"]); p.set(20, 1, GOLD["trim_hi"]); p.set(19, 3, GOLD["trim"]); p.set(20, 3, GOLD["trim"])
    p.set(19, 0, INK); p.set(20, 0, INK); p.set(19, 4, INK); p.set(20, 4, INK)
    p.save("divider", 18)


def main():
    buttons(); panels(); tabs(); pages(); dialogs(); bars(); toggles(); slider(); scrollbar(); divider()
    (OUT / "margins.json").write_text(json.dumps({"scale": SCALE, "margins": MARGINS}, indent=1))
    print(f"wrote {len(MARGINS)} UI pieces to {OUT}")
    # Preview sheet
    pieces = sorted(OUT.glob("*.png"))
    sheet = Image.new("RGBA", (900, 120 * ((len(pieces) + 5) // 6)), rgba("#2a2530"))
    for i, f in enumerate(pieces):
        im = Image.open(f)
        sheet.alpha_composite(im, ((i % 6) * 150 + 10, (i // 6) * 120 + 10))
    sheet.save(Path("/tmp") / "ui_preview.png") if False else None
    return sheet


if __name__ == "__main__":
    import sys
    s = main()
    if "--preview" in sys.argv:
        s.save(sys.argv[sys.argv.index("--preview") + 1])
