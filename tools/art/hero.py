"""Draws the hero as recolorable, swappable layers.

Run from the project root:
    python3 tools/art/hero.py [--preview out.png]

Every layer is a sprite sheet with the same grid: 8 columns x 3 rows of
64x64 frames. Row 0 = idle (4 frames), row 1 = run (6), row 2 = attack (6).
The game stacks the layers and lines up the same frame on each.

Pixels are *indexed*: the red channel holds (palette slot x 4) instead of a
color. A shader in the game looks up the real color, which is how hair,
skin, coat, scarf, blade glow and armor get recolored. The slot numbers and
default colors are written to assets/sprites/hero/palette.json.

Layers (back to front):
    outfit_back_cape, legs_back, coat_back, hair_back_<style>, legs_front, torso, head,
    hair_<style>, outfit_<piece>, armor_<shape>, scarf, arm, weapon_<grade>, fist

Outfits (unlocked by task streaks) are headgear and capes in the u/U/v/x slots;
the game picks their colors (scripts/systems/outfits.gd).
"""

import json
import math
import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, hex_rgba

FRAME = 64
COLS, ROWS = 8, 3
GROUND = 59

# Palette keys used by the hero, with default colors. Order = slot number.
PALETTE = {
    "O": "#0b0c10",  # outline
    "k": "#1c1d24", "K": "#2f3240", "j": "#141519",  # coat (also hood)
    "g": "#7a1717",  # coat lining (follows scarf color)
    "s": "#e3bb9c", "S": "#b78468",  # skin
    "h": "#262a3a", "H": "#4a5372",  # hair
    "e": "#0b0c10",  # eyes
    "p": "#2a2c36", "P": "#1f2028",  # trousers (front / back leg)
    "t": "#3a2c24", "T": "#2a201b",  # boots
    "b": "#4a3222",  # leather: belt, grip, hair tie
    "y": "#a08040",  # brass: buckle, guards
    "w": "#3a3f48",  # dark iron: guards, pommels
    "m": "#6b7480", "n": "#a3adba", "d": "#454b55",  # shoulder armor (follows armor grade)
    "M": "#b4bdc9", "c": "#4fd1e0", "C": "#c8f7fc",  # blade core / glow / glint (follow weapon grade)
    "r": "#9a1e1e", "R": "#5e1010",  # scarf
    "u": "#5a4632", "U": "#7a6248", "v": "#3a2c20", "x": "#a08040",  # outfit base/light/dark/accent
}
SLOTS = {key: i + 1 for i, key in enumerate(PALETTE)}

HEAD = [  # 11 x 12 face and skull, facing right; hair layers sit on top
    "...........",
    "...........",
    "...sssss...",
    ".sssssssss.",
    "sssssssssss",
    "sssssssssss",
    "sssssssssss",
    "Sssssssssss",
    "SSsssssesss",
    ".SSssssssS.",
    "..SSSsssS..",
    "....SSS....",
]

HAIR = {
    "spiky": [
        "..h..h..h..",
        "..hh.hhhh..",
        ".hhhhhhhhh.",
        "hhhHHHHhhhh",
        "hhHHhhhhhhh",
        "hhhhhhhhhhh",
        "hhhhhh.hh.h",
        "hhhh.......",
        "hhhh.......",
        ".hhh.......",
        ".h.hh......",
        "...........",
    ],
    "swept": [
        "...........",
        "...hhhhh...",
        ".hhhHHHHhh.",
        "hhhHHhhhhhh",
        "hhhhhhhhhhh",
        "hhhhhhhhhh.",
        "hhhhhh.....",
        "hhhhh......",
        "hhhh.......",
        "hhhh.......",
        ".hhh.......",
        "..h........",
    ],
    "long": [
        "...........",
        "...hhhhh...",
        ".hhhhhhhhh.",
        "hhhHHHhhhhh",
        "hhHHhhhhhhh",
        "hhhhhhhhhhh",
        "hhhhh.hh.h.",
        "hhhh.......",
        "hhh........",
        "hhb........",
        ".hh........",
        "...........",
    ],
    "hood": [
        "...........",
        "...kkkkk...",
        ".kkkKKKkkk.",
        "kkKKkkkkkkk",
        "kKkkkkkkkkk",
        "kkkkkkhhhh.",
        "kkkkkh.h...",
        "kkkkk......",
        "kkkkk......",
        "kkkkk......",
        "jkkkk......",
        "jjkkkk.....",
    ],
}
HAIR_STYLES = ["spiky", "swept", "long", "hood"]  # order matches the game's HeroLook.HAIR_STYLES

PAULDRONS = {
    "plate": [
        ".mmmm.",
        "mnnnmm",
        "mmmmmd",
        ".dddd.",
    ],
    "spiked": [  # wider, layered plates with jagged lames
        ".mmmmm.",
        "mnnnnmm",
        "mmmmmmd",
        "dmdmdmd",
        ".d.d.d.",
    ],
    "aegis": [  # late-game: towering crested plate over layered lames
        "...n...",
        "..nmn..",
        ".mmnmm.",
        "mnnnnmm",
        "mmmmmmd",
        "dmdmdmd",
        "mdmdmdm",
        ".d.d.d.",
    ],
}
ARMOR_SHAPES = ["plate", "spiked", "aegis"]
ARMOR_OFFSET = {"plate": (7, 28), "spiked": (6, 28), "aegis": (6, 26)}


# Outfit headgear, in head coordinates: (pattern, x offset, y offset) from the
# HEAD's top-left. "e" pixels take the eye color (eyes glowing through a visor).
HEADGEAR = {
    "hood": ([  # deep cowl with a brim; x = trim around the face
        ".....uuuu...",
        "...uuUUUuu..",
        "..uUUuuuuuu.",
        ".uuUuuuuuuuu",
        "uuuuuuuuuuxx",
        "uuuuuuxvvvv.",
        "uuuuux......",
        "uuuuux......",
        "uuuux.......",
        "uuuux.......",
        "vuuuux......",
        "vvuuuux.....",
        ".vvuuuux....",
    ], -1, -1),
    "helm": ([  # nasal helm with cheek guards
        ".....uuu....",
        "...uuUUuuu..",
        "..uuUUuuuuu.",
        ".uuUuuuuuuuu",
        ".uuuuuuuuuuu",
        ".vvvvvvvvvvvv",
        ".uuuu....u..",
        ".uuuu....u..",
        ".uuu.....u..",
        ".vuu........",
        "..vu........",
    ], -1, -1),
    "greathelm": ([  # full great helm with a plume; the eye glows in the visor
        ".......xx...",
        ".....xxxxx..",
        "...xxxx.....",
        "..xx........",
        "...uuUUuuu..",
        "..uuUUuuuuu.",
        ".uuUuuuuuuuu",
        ".uuuuuuuuuuuu",
        ".uuuuuuUuuuuu",
        ".uuuuuvvvvvvv",
        ".uuuuvvvevvv.",
        ".uuuuuvvvvvv.",
        ".uuuuuuuUuuu.",
        ".vuuuuuuuuvu.",
        "..vuuuuuuuv..",
    ], -1, -4),
    "crown": ([  # tarnished crown with one gem
        "..u..u..u..",
        "..uu.uu.uu.",
        "..uuuuuuuu.",
        "..vUUxUUvv.",
    ], 0, -1),
    "mask": ([  # half skull mask over the face, eye socket open
        ".....uuuuu.",
        "....uUUUUuu",
        "bbbbuuvuuuu",
        "....uvvevu.",
        "....uuuvuu.",
        ".....uvuvu.",
        "......uuu..",
    ], 0, 5),
}
OUTFIT_FRONT = list(HEADGEAR) + ["mantle"]


def blank():
    return Canvas(FRAME, FRAME, PALETTE)


def knee(hip, foot, length=8.5):
    """Two-bone IK: where the knee goes so it bends forward (toward +x)."""
    vx, vy = foot[0] - hip[0], foot[1] - hip[1]
    d = min(math.hypot(vx, vy), 2 * length - 0.01)
    mx, my = (hip[0] + foot[0]) / 2, (hip[1] + foot[1]) / 2
    h = math.sqrt(max(length ** 2 - (d / 2) ** 2, 0))
    n = math.hypot(vx, vy) or 1
    px, py = -vy / n, vx / n
    if px < 0:
        px, py = -px, -py
    return (mx + px * h, my + py * h)


def unit(angle_deg):
    """Direction for an angle in degrees, 0 = right, 90 = up (screen y grows down)."""
    a = math.radians(angle_deg)
    return (math.cos(a), -math.sin(a))


# --- Poses -------------------------------------------------------------------

def idle_pose(i):
    return {
        "bob": -1 if i in (1, 2) else 0, "lean": 0,
        "back_foot": (24, GROUND), "front_foot": (32, GROUND),
        "flare": 0, "flutter": (0, 1, 1, 0)[i],
        "elbow": (1, 6), "hand": (3, 3), "angle": -45, "glint": (2, 6, 10, 14)[i],
        "scarf": (1 + (i in (1, 2)), 9, 0, 0), "tail": (5, 11, 0.5, i * 0.8),
    }


def run_pose(i):
    th = 2 * math.pi * i / 6

    def foot(hip_x, phase):
        lift = 5 * max(0.0, -math.sin(phase))
        return (hip_x + 7 * math.cos(phase), GROUND - lift)

    return {
        "bob": -1 if abs(math.cos(th)) <= 0.5 else 0, "lean": 1,
        "front_foot": foot(30, th), "back_foot": foot(26, th + math.pi),
        "flare": 6, "flutter": (0, 1, 0, -1, 0, 1)[i],
        "elbow": (-4, 5), "hand": (-4, 2), "angle": 209,
        "scarf": (11, 1, 1.6, i * math.pi / 3), "tail": (9, 4, 1.2, i * math.pi / 3 + 1),
    }


ATTACK = [  # elbow, hand, sword angle, lean, bob, smear (from, to) angles or None
    ((-2, -3), (-2, -3), 125, 0, 0, None),
    ((0, -5), (2, -3), 85, 0, -1, None),
    ((3, -2), (4, 0), 15, 2, 0, (95, 15)),
    ((3, 1), (4, 2), -40, 2, 0, (40, -40)),
    ((2, 4), (3, 2), -55, 1, 0, None),
    ((1, 6), (3, 3), -45, 0, 0, None),
]


def attack_pose(i):
    elbow, hand, angle, lean, bob, smear = ATTACK[i]
    lunge = i >= 2
    return {
        "bob": bob, "lean": lean,
        "back_foot": (22 if lunge else 24, GROUND), "front_foot": (36 if lunge else 32, GROUND),
        "flare": 3 if lunge else 1, "flutter": (0, 1, 2, 1, 0, 0)[i],
        "elbow": elbow, "hand": hand, "angle": angle, "smear": smear,
        "scarf": (4 + 2 * lunge, 6 - 3 * lunge, 0.8, i), "tail": (4 + 3 * lunge, 9 - 4 * lunge, 0.6, i),
    }


ANIMS = [("idle", 4, idle_pose), ("run", 6, run_pose), ("attack", 6, attack_pose)]


def frame_geometry(pose):
    """Shared anchor points derived from a pose."""
    b, lean = pose["bob"], pose["lean"]
    x0 = 23 + lean
    sh = (x0 + 9, 31 + b)
    el = (sh[0] + pose["elbow"][0], sh[1] + pose["elbow"][1])
    hand = (el[0] + pose["hand"][0], el[1] + pose["hand"][1])
    return x0, b, sh, el, hand


# --- Layer painters (each draws one layer for one pose) --------------------------

def draw_leg(cv, hip, foot, back):
    k = knee(hip, foot)
    pants, boot = ("P", "T") if back else ("p", "t")
    mid = ((k[0] + foot[0]) / 2, (k[1] + foot[1]) / 2)
    cv.line(hip, k, pants, width=3)
    cv.line(k, mid, pants, width=3)
    cv.line(mid, foot, boot, width=3)
    fx, fy = int(round(foot[0])), int(round(foot[1]))
    cv.rect(fx - 1, fy, fx + 3, fy + 1 if fy < GROUND else fy, boot)


def paint_legs_back(cv, pose):
    draw_leg(cv, (26, 43), pose["back_foot"], back=True)


def paint_legs_front(cv, pose):
    draw_leg(cv, (30, 43), pose["front_foot"], back=False)


def paint_coat_back(cv, pose):
    b, lean = pose["bob"], pose["lean"]
    flare, flutter = pose["flare"], pose["flutter"]
    hem = [(34 + lean, 49), (32 + lean, 51), (30, 50 + flutter), (28, 52), (26 - flare // 2, 50 - flutter),
           (23 - flare, 52 - flare // 3), (20 - flare, 50 - flare // 2 + flutter), (18 - flare, 51 - flare // 2)]
    cv.polygon([(22 + lean, 29 + b), (34 + lean, 29 + b), (34 + lean, 43 + b)] + hem + [(21 - flare // 3, 36 + b)], "k")
    for x in range(FRAME):  # crimson lining shows at the hem
        col = [y for y in range(FRAME) if cv.px[y][x] == "k"]
        if col and col[-1] > 44:
            cv.set(x, col[-1], "g")
    for y in range(36 + b, 53):  # back edge in shadow
        for x in range(10, 24):
            if cv.px[y][x] == "k":
                cv.set(x, y, "j")
                break
    x0 = 23 + lean
    cv.line((x0 + 3, 44 + b), (x0 + 1, 50), "K")
    cv.line((x0 - 2, 42 + b), (x0 - 5 - flare // 2, 49), "K")


def paint_torso(cv, pose):
    x0, b, *_ = frame_geometry(pose)
    cv.rect(x0, 29 + b, x0 + 10, 43 + b, "k")
    cv.rect(x0 + 8, 30 + b, x0 + 9, 39 + b, "K")
    cv.rect(x0 - 1, 25 + b, x0 + 1, 29 + b, "k")  # upturned collar
    cv.rect(x0 + 7, 27 + b, x0 + 9, 29 + b, "K")
    cv.rect(x0, 40 + b, x0 + 10, 41 + b, "b")  # belt
    cv.set(x0 + 9, 40 + b, "y")
    cv.set(x0 + 9, 41 + b, "y")


def paint_head(cv, pose):
    x0, b, *_ = frame_geometry(pose)
    cv.blit(HEAD, x0, 16 + b)


def paint_hair(style):
    def paint(cv, pose):
        x0, b, *_ = frame_geometry(pose)
        cv.blit(HAIR[style], x0, 16 + b)
    return paint


def wave_strip(cv, start, params, base, shade, width=2):
    """A flowing strip (scarf tail, ponytail) trailing back from `start`."""
    length, droop, amp, phase = params
    prev = start
    steps = 6
    for n in range(1, steps + 1):
        t = n / steps
        pt = (start[0] - length * t, start[1] + droop * t + amp * t * math.sin(3 * math.pi * t + phase))
        cv.line(prev, pt, base, width=width)
        if shade:
            cv.line((prev[0], prev[1] + 1), (pt[0], pt[1] + 1), shade)
        prev = pt


def paint_hair_back(style):
    def paint(cv, pose):
        if style != "long":
            return
        x0, b, *_ = frame_geometry(pose)
        wave_strip(cv, (x0 + 1, 25 + b), pose["tail"], "h", "H")
    return paint


def paint_armor(shape):
    def paint(cv, pose):
        x0, b, *_ = frame_geometry(pose)
        ox, oy = ARMOR_OFFSET[shape]
        cv.blit(PAULDRONS[shape], x0 + ox, oy + b)
    return paint


def paint_scarf(cv, pose):
    x0, b, *_ = frame_geometry(pose)
    cv.rect(x0, 27 + b, x0 + 7, 28 + b, "r")
    cv.rect(x0, 29 + b, x0 + 5, 29 + b, "R")
    wave_strip(cv, (x0 - 1, 28 + b), pose["scarf"], "r", "R")


def paint_headgear(piece):
    def paint(cv, pose):
        x0, b, *_ = frame_geometry(pose)
        rows, ox, oy = HEADGEAR[piece]
        cv.blit(rows, x0 + ox, 16 + b + oy)
    return paint


def paint_mantle(cv, pose):
    """Shoulder drape and clasp at the collar (front half of a cape)."""
    x0, b, *_ = frame_geometry(pose)
    cv.rect(x0 - 2, 26 + b, x0 + 2, 31 + b, "u")
    cv.rect(x0 - 2, 31 + b, x0 + 1, 33 + b, "v")
    cv.rect(x0 + 3, 26 + b, x0 + 8, 27 + b, "u")
    cv.rect(x0 + 1, 26 + b, x0 + 6, 26 + b, "U")
    cv.rect(x0 + 8, 27 + b, x0 + 9, 28 + b, "x")


def paint_cape(cv, pose):
    """A long cape behind the body that flares with the run."""
    b, lean = pose["bob"], pose["lean"]
    flare, flutter = pose["flare"], pose["flutter"]
    x0 = 23 + lean
    hem = [(x0 + 4, 56), (x0 - 1, 57 + flutter // 2), (x0 - 6 - flare // 2, 56 - flutter),
           (x0 - 11 - flare, 54 - flare // 2 + flutter), (x0 - 13 - flare, 51 - flare)]
    cv.polygon([(x0 - 1, 26 + b), (x0 + 6, 26 + b), (x0 + 6, 38 + b)] + hem + [(x0 - 6 - flare // 2, 36 + b)], "u")
    for y in range(26 + b, 58):  # back edge in shadow
        for x in range(0, FRAME):
            if cv.px[y][x] == "u":
                cv.set(x, y, "v")
                break
    cv.line((x0 + 1, 32 + b), (x0 - 3 - flare // 2, 54), "U")
    cv.line((x0 - 3, 34 + b), (x0 - 9 - flare, 52 - flare // 3), "v")


def paint_arm(cv, pose):
    _, _, sh, el, hand = frame_geometry(pose)
    cv.line(sh, el, "k", width=2)
    cv.line(el, hand, "K", width=2)


def paint_fist(cv, pose):
    *_, hand = frame_geometry(pose)
    cv.rect(int(hand[0]), int(hand[1]), int(hand[0]) + 1, int(hand[1]) + 1, "s")


# Weapons: one look per gear grade (Common .. Mythic).
WEAPONS = [
    {"name": "rusted", "length": 12, "width": 1, "curve": 0.0, "guard": 3, "guard_key": "w", "chips": True},
    {"name": "iron", "length": 15, "width": 1, "curve": 0.0, "guard": 5, "guard_key": "w"},
    {"name": "longsword", "length": 18, "width": 1, "curve": 0.0, "guard": 7, "guard_key": "y", "long_grip": True},
    {"name": "katana", "length": 19, "width": 1, "curve": 0.012, "guard": 0, "tsuba": True},
    {"name": "runeblade", "length": 20, "width": 2, "curve": 0.0, "guard": 7, "guard_key": "y", "runes": True},
    {"name": "voidglass", "length": 21, "width": 2, "curve": 0.0, "guard": 5, "guard_key": "w", "jagged": True},
    # Late-game grades
    {"name": "greatsword", "length": 22, "width": 3, "curve": 0.0, "guard": 11, "guard_key": "y",
     "long_grip": True},
    {"name": "reaver", "length": 20, "width": 2, "curve": 0.016, "guard": 3, "guard_key": "w", "hook": True,
     "runes": True},
    {"name": "worldcleaver", "length": 23, "width": 3, "curve": 0.0, "guard": 7, "guard_key": "y",
     "runes": True, "shards": True},
]


def paint_weapon(spec):
    def paint(cv, pose):
        *_, hand = frame_geometry(pose)
        dx, dy = unit(pose["angle"])
        px, py = -dy, dx  # perpendicular (toward the blade's "back")
        L, curve = spec["length"], spec["curve"]

        def at(t, off=0.0):
            bend = curve * t * t
            return (hand[0] + dx * t + px * (off + bend), hand[1] + dy * t + py * (off + bend))

        # Slash smear: a glowing arc, recolored by weapon grade like the blade.
        if pose.get("smear"):
            a0, a1 = pose["smear"]
            r = L + 3
            steps = 40
            for n in range(steps + 1):
                f = n / steps
                a = a0 + (a1 - a0) * f
                ux, uy = unit(a)
                thick = 1 + round(4 * math.sin(math.pi * f ** 0.8))  # crescent: thick in the middle
                for w in range(thick):
                    key = "C" if w == 0 else "c"
                    cv.set(hand[0] + ux * (r - w), hand[1] + uy * (r - w), key)

        grip_len = 4 if spec.get("long_grip") else 3
        cv.line(at(-grip_len), at(1), "b")
        cv.set(*at(-grip_len - 1), "y" if spec.get("guard_key") == "y" else "w")
        if spec.get("tsuba"):
            gx, gy = at(2)
            cv.rect(int(gx) - 1, int(gy) - 1, int(gx) + 1, int(gy) + 1, "y")
        elif spec["guard"]:
            g = spec["guard"] / 2
            cv.line(at(2, -g), at(2, g), spec["guard_key"])

        n_steps = int(L * 2)
        for n in range(n_steps + 1):
            t = 3 + n * L / n_steps
            taper = t > 3 + L - 2
            if spec.get("jagged"):
                w = 1 + (int(t) % 3 == 0) - taper
                cv.set(*at(t, 0), "M")
                cv.set(*at(t, -1), "M")
                cv.set(*at(t, 1 + w), "c")
                cv.set(*at(t, -2), "c")
                if int(t) % 4 == 1:
                    cv.set(*at(t, 0), "C")
            else:
                cv.set(*at(t, 0), "M")
                if spec["width"] > 1 and not taper:
                    cv.set(*at(t, -1), "M")
                if spec["width"] > 2 and t < 3 + L - 4:
                    cv.set(*at(t, -2), "M")
                if not taper or n == n_steps:
                    cv.set(*at(t, 1), "c")
                if spec.get("runes") and int(t) % 3 == 0 and not taper:
                    cv.set(*at(t, 0), "C")
        if spec.get("chips"):  # notches knocked out of the edge
            for t in (7, 11):
                x, y = (int(round(v)) for v in at(t, 1))
                if 0 <= x < FRAME and 0 <= y < FRAME:
                    cv.px[y][x] = None
        if spec.get("hook"):  # a back-swept hook at the tip
            for k in range(1, 4):
                cv.set(*at(L + 3 - k, -1 - k), "M")
            cv.set(*at(L, -4), "c")
        if spec.get("jagged") or spec.get("shards"):  # floating shards
            for t, off in ((L + 1, 3), (L - 4, -4)):
                cv.set(*at(t, off), "c")
            if spec.get("shards"):
                for t, off in ((L - 9, 4), (L + 3, -2)):
                    cv.set(*at(t, off), "C")
        if pose.get("glint") is not None and not spec.get("chips"):
            cv.set(*at(3 + pose["glint"] * L / 17, 1), "C")
    return paint


# --- Sheet building -------------------------------------------------------------

def build_layer(painter, outline=True, glow_keys=()):
    """Paints one layer for every frame and returns an indexed RGBA sheet.
    Pixels in `glow_keys` don't get a dark outline, so they read as light."""
    sheet = Image.new("RGBA", (FRAME * COLS, FRAME * ROWS), (0, 0, 0, 0))
    for row, (_, count, pose_fn) in enumerate(ANIMS):
        for col in range(count):
            cv = blank()
            painter(cv, pose_fn(col))
            if outline:
                cv.outline(skip=glow_keys)
            sheet.paste(indexed_image(cv), (col * FRAME, row * FRAME))
    return sheet


def indexed_image(cv):
    img = Image.new("RGBA", (cv.w, cv.h), (0, 0, 0, 0))
    for y in range(cv.h):
        for x in range(cv.w):
            k = cv.px[y][x]
            if k:
                img.putpixel((x, y), (SLOTS[k] * 4, 0, 0, 255))
    return img


def to_color(sheet, colors=None):
    """Turns an indexed sheet back into real colors (for previews)."""
    colors = colors or PALETTE
    by_slot = {SLOTS[k]: hex_rgba(colors.get(k, PALETTE[k])) for k in PALETTE}
    out = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    src, dst = sheet.load(), out.load()
    for y in range(sheet.height):
        for x in range(sheet.width):
            r, _, _, a = src[x, y]
            if a:
                dst[x, y] = by_slot[r // 4]
    return out


def layers():
    out = {
        "legs_back": paint_legs_back,
        "coat_back": paint_coat_back,
        "legs_front": paint_legs_front,
        "torso": paint_torso,
        "head": paint_head,
        "scarf": paint_scarf,
        "arm": paint_arm,
        "fist": paint_fist,
    }
    for style in HAIR_STYLES:
        out[f"hair_{style}"] = paint_hair(style)
        out[f"hair_back_{style}"] = paint_hair_back(style)
    for shape in ARMOR_SHAPES:
        out[f"armor_{shape}"] = paint_armor(shape)
    for grade, spec in enumerate(WEAPONS):
        out[f"weapon_{grade}"] = paint_weapon(spec)
    for piece in HEADGEAR:
        out[f"outfit_{piece}"] = paint_headgear(piece)
    out["outfit_mantle"] = paint_mantle
    out["outfit_back_cape"] = paint_cape
    return out


def compose(sheets, names):
    img = Image.new("RGBA", sheets[names[0]].size, (0, 0, 0, 0))
    for n in names:
        img.alpha_composite(sheets[n])
    return img


def stack(style="spiky", armor="plate", weapon=2, scarf=True):
    names = ["legs_back", "coat_back", f"hair_back_{style}", "legs_front", "torso", "head",
             f"hair_{style}", f"armor_{armor}"]
    if scarf:
        names.append("scarf")
    names += ["arm", f"weapon_{weapon}", "fist"]
    return names


# Outfits for the preview only; the game's own list (with unlock rules) is
# scripts/systems/outfits.gd. id: (front pieces, cape?, hides hair, u, U, v, x)
OUTFIT_PREVIEW = {
    "wayfarer": (["hood"], False, True, "#5a4632", "#7a6248", "#3a2c20", "#3a2c20"),
    "squire_helm": (["helm"], False, True, "#6b7480", "#a3adba", "#454b55", "#a08040"),
    "ashen_hood": (["hood"], False, True, "#4a4c52", "#6a6d75", "#2a2b30", "#f0a040"),
    "bone_mask": (["mask"], False, False, "#d8d0bc", "#f4ecdc", "#6a6050", "#d8d0bc"),
    "crimson_mantle": (["mantle"], True, False, "#7a1717", "#a83030", "#4a0e0e", "#e0b84a"),
    "grave_crown": (["crown"], False, False, "#8a7a48", "#c8b880", "#5a4e2c", "#5ae08a"),
    "void_shroud": (["hood", "mantle"], True, True, "#24182e", "#3c2a4e", "#120a18", "#a95fe0"),
    "legend_helm": (["greathelm", "mantle"], True, True, "#c9a24a", "#f4e0a0", "#8a6a2a", "#f4f0e8"),
}


def outfit_stack(outfit, style="spiky", armor="spiked", weapon=4):
    front, cape, hides_hair, *_ = OUTFIT_PREVIEW[outfit]
    names = (["outfit_back_cape"] if cape else []) + ["legs_back", "coat_back"]
    if not hides_hair:
        names.append(f"hair_back_{style}")
    names += ["legs_front", "torso", "head"]
    if not hides_hair:
        names.append(f"hair_{style}")
    names += [f"outfit_{p}" for p in front] + [f"armor_{armor}", "scarf", "arm", f"weapon_{weapon}", "fist"]
    return names


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "hero"
    out.mkdir(parents=True, exist_ok=True)
    sheets = {name: build_layer(fn, glow_keys=("c", "C") if name.startswith("weapon") else ())
              for name, fn in layers().items()}
    for name, img in sheets.items():
        img.save(out / f"{name}.png")
    (out / "palette.json").write_text(json.dumps({"keys": SLOTS, "defaults": PALETTE}, indent=1))
    print(f"wrote {len(sheets)} layers + palette.json to {out}")

    if "--outfits" in sys.argv:
        i = sys.argv.index("--outfits")
        path = Path(sys.argv[i + 1])
        rows = []
        for oid, spec in OUTFIT_PREVIEW.items():
            colors = dict(PALETTE, u=spec[3], U=spec[4], v=spec[5], x=spec[6])
            rows.append(to_color(compose(sheets, outfit_stack(oid)), colors))
        prev = Image.new("RGBA", (FRAME * COLS, FRAME * ROWS * len(rows)), hex_rgba("#2a2530"))
        for j, r in enumerate(rows):
            prev.alpha_composite(r, (0, j * FRAME * ROWS))
        prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(path)
        print("wrote", path)

    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = Path(sys.argv[i + 1]) if len(sys.argv) > i + 1 else out / "preview.png"
        rows = []
        for style, armor, weapon, scarf in (("spiky", "plate", 2, True), ("swept", "spiked", 4, True),
                                            ("long", "plate", 3, False), ("hood", "spiked", 5, True),
                                            ("spiky", "aegis", 6, True), ("swept", "aegis", 7, True),
                                            ("long", "aegis", 8, False)):
            rows.append(to_color(compose(sheets, stack(style, armor, weapon, scarf))))
        prev = Image.new("RGBA", (FRAME * COLS, FRAME * ROWS * len(rows)), hex_rgba("#2a2530"))
        for j, r in enumerate(rows):
            prev.alpha_composite(r, (0, j * FRAME * ROWS))
        prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
