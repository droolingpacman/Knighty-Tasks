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
    "e": "#6a8ab0",  # eyes (iris)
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

# The hero is drawn chibi: about 22 px tall with a head as big as the body, so the face and eye color
# read in battle. Feet stand on GROUND; the body is centered on column 28 (the game's HERO_ANCHOR).
HEAD_Y = 39  # top row of the head maps

HEAD = [  # 18 x 11 skull and face, facing right; hair layers sit on top. O = lash, e = iris (eye color)
    "..................",
    "......ssssss......",
    "....ssssssssss....",
    "...ssssssssssss...",
    "..ssssssssssssss..",
    "..sssssssssssssss.",
    "..ssssssssssssssss",
    "..ssssSssOessssOes",
    "..ssssSsssessssseS",
    "....sssSssssssssS.",
    "........SSsssSSS..",
]

# Hair is drawn over the face. "s" pixels are skin showing between the bangs.
HAIR = {
    "spiky": [
        ".........h.h......",
        "....h..hhhhhh.....",
        "...hhhhHHHHhhh....",
        ".hhhhHHhhhhhhhh...",
        "hhhhhhhhhhhhhhhh..",
        ".hhhhhhhhhshhhshh.",
        "hhhhhhhh..........",
        ".hhhhhh...........",
        "hhhhh.............",
        ".hhh..............",
        "..h...............",
    ],
    "swept": [
        "..................",
        "......hhhhhh......",
        "...hhhHHHHHHhh....",
        ".hhhHHhhhhhhhhhh..",
        "hhhhhhhhhhhhhhhhh.",
        "hhhhhhhhhhhhhhhhhh",
        "hhhhhhhh....shhh..",
        "hhhhhhh...........",
        ".hhhhhh...........",
        "..hhhh............",
        "...hh.............",
    ],
    "long": [
        "..................",
        "......hhhhh.......",
        "....hhHHHHHhh.....",
        "..hhHHhhhhhhhhh...",
        ".hhhhhhhhhhhhhhh..",
        ".hhhhhhhhshhhhshh.",
        "bhhhhhhh..........",
        "bhhhhhh...........",
        "..hhhhh...........",
        "...hhh............",
        "..................",
    ],
    "hood": [
        "......kkkkk.......",
        "....kkkKKKkkk.....",
        "...kkKKkkkkkkk....",
        "..kKkkkkkkkkkkk...",
        ".kkkkkkkkkkkkkkk..",
        ".kkkkkkkhhhhhhkkk.",
        "kkkkkkkkh.........",
        "kkkkkkk...........",
        "kkkkkkk...........",
        "jkkkkkk...........",
        "jjkkkkkk..........",
    ],
}
HAIR_STYLES = ["spiky", "swept", "long", "hood"]  # order matches the game's HeroLook.HAIR_STYLES
FACE = {(x, y) for y, row in enumerate(HEAD) for x, ch in enumerate(row) if ch != "." and y >= 5}

PAULDRONS = {  # on the back shoulder, (pattern, x, y) from the body's left edge and the head top
    "plate": ([
        "mmnmm",
        "dmmmd",
    ], 5, 13),
    "spiked": ([  # wider, layered plates with jagged lames
        "n..n..",
        "mnnmm.",
        "mmmmmd",
        "dmdmdm",
        ".d.d.d",
    ], 4, 12),
    "aegis": ([  # late-game: a towering crest over layered lames
        "..n...",
        ".nmn..",
        "mmnmm.",
        "mnnnmm",
        "dmdmdm",
        "mdmdmd",
        ".d.d.d",
    ], 4, 10),
}
ARMOR_SHAPES = ["plate", "spiked", "aegis"]


# Outfit headgear, in head coordinates: (pattern, x offset, y offset) from the
# HEAD's top-left. "e" pixels take the eye color (eyes glowing through a visor).
HEADGEAR = {
    "hood": ([  # deep cowl; x = trim around the face, v = shadow inside it
        ".......uuuuu........",
        ".....uuUUUUuu.......",
        "....uUUuuuuuuuu.....",
        "...uUuuuuuuuuuuu....",
        "..uuuuuuuuuuuuuuu...",
        "..uuuuuuuuuuuuuuuux.",
        ".uuuuuuuuxvvvvvvvx..",
        ".uuuuuuux...........",
        "uuuuuuuux...........",
        "uuuuuuux............",
        "vuuuuuux............",
        "vvuuuuuux...........",
    ], -1, -1),
    "helm": ([  # nasal helm with a cheek guard
        "......uuuu........",
        "....uuUUUuuu......",
        "...uUUuuuuuuu.....",
        "..uUuuuuuuuuuu....",
        ".uuuuuuuuuuuuuu...",
        ".uuuuuuuuuuuuuuu..",
        ".vvvvvvvvvvvvvvvv.",
        ".uuuuu......u.....",
        ".uuuuu......u.....",
        "..uuu.............",
    ], 0, 0),
    "greathelm": ([  # full great helm with a plume; the eyes glow in the visor
        ".....xx...........",
        "...xxxxx..........",
        "..xx..............",
        ".....uuUUuuu......",
        "...uuUUuuuuuuu....",
        "..uUUuuuuuuuuuu...",
        ".uuuuuuuuuuuuuuu..",
        ".uuuuuuuuuuuuuuuu.",
        ".uuuuuuuuuUuuuuuu.",
        ".uuuuuuuvvvvvvvvv.",
        ".uuuuuuuvveevvvev.",
        ".uuuuuuuvvvvvvvvv.",
        ".uuuuuuuuuUuuuuuu.",
        "..vuuuuuuuuuuuuv..",
    ], 0, -3),
    "crown": ([  # tarnished crown with one gem
        "u..u..u.",
        "uu.uu.uu",
        "uuuuuuuu",
        "vUUxUUvv",
    ], 6, -2),
    "mask": ([  # half skull mask over the face, eye sockets open
        "........uuuuuuuuu.",
        "bbbbbbbuuUUUUuuuuu",
        "........uveuuuuveu",
        "........uuuuuuuuu.",
        ".........uvuvuvu..",
        "..........uuuuu...",
    ], 0, 5),
}
OUTFIT_FRONT = list(HEADGEAR) + ["mantle"]


def blank():
    return Canvas(FRAME, FRAME, PALETTE)


def unit(angle_deg):
    """Direction for an angle in degrees, 0 = right, 90 = up (screen y grows down)."""
    a = math.radians(angle_deg)
    return (math.cos(a), -math.sin(a))


# --- Poses -------------------------------------------------------------------
# Feet are x offsets from the body's left edge; lift raises a foot off the road.

def idle_pose(i):
    return {
        "bob": -1 if i in (1, 2) else 0, "lean": 0,
        "back_foot": (7, 0), "front_foot": (13, 0),
        "flare": 0, "flutter": (0, 1, 1, 0)[i],
        "elbow": (1, 2), "hand": (2, -1), "angle": 50, "glint": (2, 5, 8, 11)[i],
        "scarf": (4, 3, 0.5, i * 0.8), "tail": (4, 5, 0.5, i * 0.8),
    }


def run_pose(i):
    th = 2 * math.pi * i / 6

    def foot(hip_x, phase):
        return (hip_x + 3 * math.cos(phase), round(2 * max(0.0, -math.sin(phase))))

    return {
        "bob": -1 if abs(math.cos(th)) <= 0.5 else 0, "lean": 1,
        "front_foot": foot(12, th), "back_foot": foot(8, th + math.pi),
        "flare": 3, "flutter": (0, 1, 0, -1, 0, 1)[i],
        "elbow": (-2, 2), "hand": (-2, 1), "angle": 190,
        "scarf": (7, 0, 1.0, i * math.pi / 3), "tail": (6, 2, 0.8, i * math.pi / 3 + 1),
    }


ATTACK = [  # elbow, hand, sword angle, lean, bob, smear (from, to) angles or None
    ((-1, -2), (-1, -2), 125, 0, 0, None),
    ((0, -3), (1, -1), 85, 0, -1, None),
    ((2, -1), (2, 0), 30, 1, 0, (110, 30)),
    ((2, 1), (2, 0), -10, 1, 0, (40, -10)),
    ((1, 2), (2, 0), -20, 1, 0, None),
    ((1, 2), (2, -1), 25, 0, 0, None),
]


def attack_pose(i):
    elbow, hand, angle, lean, bob, smear = ATTACK[i]
    lunge = i >= 2
    return {
        "bob": bob, "lean": lean,
        "back_foot": (6 if lunge else 7, 0), "front_foot": (15 if lunge else 13, 0),
        "flare": 2 if lunge else 0, "flutter": (0, 1, 1, 1, 0, 0)[i],
        "elbow": elbow, "hand": hand, "angle": angle, "smear": smear,
        "scarf": (3 + 2 * lunge, 3 - 2 * lunge, 0.6, i), "tail": (3 + 2 * lunge, 5 - 3 * lunge, 0.5, i),
    }


ANIMS = [("idle", 4, idle_pose), ("run", 6, run_pose), ("attack", 6, attack_pose)]


def frame_geometry(pose):
    """Shared anchor points derived from a pose: body left edge, head top, shoulder, elbow, hand."""
    b, lean = pose["bob"], pose["lean"]
    x0 = 19 + lean
    top = HEAD_Y + b
    sh = (x0 + 14, top + 13)
    el = (sh[0] + pose["elbow"][0], sh[1] + pose["elbow"][1])
    hand = (el[0] + pose["hand"][0], el[1] + pose["hand"][1])
    return x0, top, sh, el, hand


# --- Layer painters (each draws one layer for one pose) --------------------------

def draw_leg(cv, x0, hip, foot, back):
    fx, lift = foot
    pants, boot = ("P", "T") if back else ("p", "t")
    mid = int(round(x0 + (hip + fx) / 2))
    cv.rect(mid - 1, GROUND - 2, mid + 1, GROUND - 2, pants)
    f = int(round(x0 + fx))
    cv.rect(f - 1, GROUND - 1 - lift, f + 1, GROUND - 1 - lift, boot)
    cv.rect(f - 1, GROUND - lift, f + 2, GROUND - lift, "T")


def paint_legs_back(cv, pose):
    draw_leg(cv, 19 + pose["lean"], 8, pose["back_foot"], back=True)


def paint_legs_front(cv, pose):
    draw_leg(cv, 19 + pose["lean"], 13, pose["front_foot"], back=False)


def paint_coat_back(cv, pose):
    """The coat's skirt behind the legs; it flares back while running."""
    x0, top, *_ = frame_geometry(pose)
    flare, flutter = pose["flare"], pose["flutter"]
    hem = [(x0 + 17, 56), (x0 + 14, 57), (x0 + 10, 57 + max(0, flutter)), (x0 + 6, 57),
           (x0 + 4 - flare, 57 - flare // 2 + flutter), (x0 + 4 - flare, 55 - flare // 2)]
    cv.polygon([(x0 + 6, top + 13), (x0 + 15, top + 13), (x0 + 17, 55)] + hem + [(x0 + 5, top + 15)], "k")
    for x in range(FRAME):  # crimson lining shows at the hem
        col = [y for y in range(FRAME) if cv.px[y][x] == "k"]
        if col and col[-1] >= 56:
            cv.set(x, col[-1], "g")
    for y in range(top + 14, 58):  # back edge in shadow
        for x in range(FRAME):
            if cv.px[y][x] == "k":
                cv.set(x, y, "j")
                break


def paint_torso(cv, pose):
    x0, top, *_ = frame_geometry(pose)
    y = top + 13
    cv.rect(x0 + 6, y, x0 + 15, y + 1, "k")
    cv.set(x0 + 11, y, "K")
    cv.set(x0 + 12, y + 1, "K")
    cv.rect(x0 + 6, y + 2, x0 + 16, y + 2, "b")  # belt
    cv.rect(x0 + 12, y + 2, x0 + 13, y + 2, "y")
    cv.rect(x0 + 5, y + 3, x0 + 16, y + 3, "k")
    cv.set(x0 + 5, y + 3, "j")
    cv.set(x0 + 11, y + 3, "K")


def paint_head(cv, pose):
    x0, top, *_ = frame_geometry(pose)
    cv.blit(HEAD, x0, top)


def paint_hair(style):
    def paint(cv, pose):
        x0, top, *_ = frame_geometry(pose)
        cv.blit(HAIR[style], x0, top)
        cv.outline()
        for fx, fy in FACE:  # no ink line where the bangs meet the face
            if cv.get(x0 + fx, top + fy) == "O":
                cv.set(x0 + fx, top + fy, None)
    paint.outlined = True
    return paint


def wave_strip(cv, start, params, base, shade, width=1):
    """A flowing strip (scarf tail, ponytail) trailing back from `start`."""
    length, droop, amp, phase = params
    prev = start
    steps = 5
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
        x0, top, *_ = frame_geometry(pose)
        wave_strip(cv, (x0, top + 6), pose["tail"], "h", "H")
    return paint


def paint_armor(shape):
    def paint(cv, pose):
        x0, top, *_ = frame_geometry(pose)
        rows, ox, oy = PAULDRONS[shape]
        cv.blit(rows, x0 + ox, top + oy)
    return paint


def paint_scarf(cv, pose):
    x0, top, *_ = frame_geometry(pose)
    y = top + 11
    cv.rect(x0 + 7, y, x0 + 15, y, "r")
    cv.set(x0 + 6, y, "R")
    cv.rect(x0 + 5, y + 1, x0 + 15, y + 1, "r")
    wave_strip(cv, (x0 + 5, y + 1), pose["scarf"], "r", "R")


def paint_headgear(piece):
    def paint(cv, pose):
        x0, top, *_ = frame_geometry(pose)
        rows, ox, oy = HEADGEAR[piece]
        cv.blit(rows, x0 + ox, top + oy)
    return paint


def paint_mantle(cv, pose):
    """Shoulder drape and clasp at the collar (front half of a cape)."""
    x0, top, *_ = frame_geometry(pose)
    y = top + 11
    cv.rect(x0 + 3, y, x0 + 9, y + 2, "u")
    cv.rect(x0 + 4, y, x0 + 8, y, "U")
    cv.rect(x0 + 3, y + 3, x0 + 7, y + 3, "v")
    cv.rect(x0 + 10, y, x0 + 11, y + 1, "x")


def paint_cape(cv, pose):
    """A long cape behind the body that flares with the run."""
    x0, top, *_ = frame_geometry(pose)
    flare, flutter = pose["flare"], pose["flutter"]
    hem = [(x0 + 9, 58), (x0 + 6, 58 + max(0, flutter) // 2), (x0 + 3 - flare, 57 - flutter),
           (x0 - 1 - 2 * flare, 56 - flare + flutter), (x0 - 2 - 2 * flare, 53 - flare)]
    cv.polygon([(x0 + 4, top + 11), (x0 + 11, top + 11), (x0 + 11, top + 15)] + hem + [(x0 + 1, top + 13)], "u")
    for y in range(top + 11, 60):  # back edge in shadow
        for x in range(FRAME):
            if cv.px[y][x] == "u":
                cv.set(x, y, "v")
                break
    cv.line((x0 + 6, top + 14), (x0 + 3 - flare, 56), "U")


def paint_arm(cv, pose):
    _, _, sh, el, hand = frame_geometry(pose)
    cv.line(sh, el, "k", width=2)
    cv.line(el, hand, "K", width=2)


def paint_fist(cv, pose):
    *_, hand = frame_geometry(pose)
    cv.rect(int(hand[0]), int(hand[1]), int(hand[0]) + 1, int(hand[1]) + 1, "s")


# Weapons: one look per gear grade (Common .. Mythic). Big for the body, chibi style.
WEAPONS = [
    {"name": "rusted", "length": 8, "width": 1, "curve": 0.0, "guard": 2, "guard_key": "w", "chips": True},
    {"name": "iron", "length": 10, "width": 2, "curve": 0.0, "guard": 3, "guard_key": "w"},
    {"name": "longsword", "length": 12, "width": 2, "curve": 0.0, "guard": 4, "guard_key": "y", "long_grip": True},
    {"name": "katana", "length": 12, "width": 1, "curve": 0.015, "guard": 0, "tsuba": True},
    {"name": "runeblade", "length": 13, "width": 2, "curve": 0.0, "guard": 4, "guard_key": "y", "runes": True},
    {"name": "voidglass", "length": 14, "width": 2, "curve": 0.0, "guard": 3, "guard_key": "w", "jagged": True},
    # Late-game grades
    {"name": "greatsword", "length": 15, "width": 3, "curve": 0.0, "guard": 6, "guard_key": "y",
     "long_grip": True},
    {"name": "reaver", "length": 13, "width": 2, "curve": 0.02, "guard": 2, "guard_key": "w", "hook": True,
     "runes": True},
    {"name": "worldcleaver", "length": 16, "width": 3, "curve": 0.0, "guard": 4, "guard_key": "y",
     "runes": True, "shards": True},
]


def paint_weapon(spec):
    def paint(cv, pose):
        *_, hand = frame_geometry(pose)
        hand = (hand[0] + 0.5, hand[1] + 0.5)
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
                thick = 1 + round(3 * math.sin(math.pi * f ** 0.8))  # crescent: thick in the middle
                for w in range(thick):
                    key = "C" if w == 0 else "c"
                    cv.set(hand[0] + ux * (r - w), hand[1] + uy * (r - w), key)

        grip_len = 3 if spec.get("long_grip") else 2
        cv.line(at(-grip_len), at(1), "b")
        cv.set(*at(-grip_len - 1), "y" if spec.get("guard_key") == "y" else "w")
        if spec.get("tsuba"):
            gx, gy = at(2)
            cv.rect(int(gx), int(gy), int(gx) + 1, int(gy) + 1, "y")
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
                if spec["width"] > 2 and t < 3 + L - 3:
                    cv.set(*at(t, -2), "M")
                if not taper or n == n_steps:
                    cv.set(*at(t, 1), "c")
                if spec.get("runes") and int(t) % 3 == 0 and not taper:
                    cv.set(*at(t, 0), "C")
        if spec.get("chips"):  # notches knocked out of the edge
            for t in (5, 8):
                x, y = (int(round(v)) for v in at(t, 1))
                if 0 <= x < FRAME and 0 <= y < FRAME:
                    cv.px[y][x] = None
        if spec.get("hook"):  # a back-swept hook at the tip
            for k in range(1, 3):
                cv.set(*at(L + 3 - k, -1 - k), "M")
            cv.set(*at(L, -3), "c")
        if spec.get("jagged") or spec.get("shards"):  # floating shards
            for t, off in ((L + 1, 3), (L - 3, -3)):
                cv.set(*at(t, off), "c")
            if spec.get("shards"):
                for t, off in ((L - 7, 3), (L + 3, -2)):
                    cv.set(*at(t, off), "C")
        if pose.get("glint") is not None and not spec.get("chips"):
            cv.set(*at(3 + pose["glint"] * L / 12, 0), "C")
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
            if outline and not getattr(painter, "outlined", False):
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


def save_gif(sheet, path, crop=(6, 30, 58, 63), scale=8):
    """Idle (row 0) beside run (row 1), 12 frames so both loops line up."""
    x0, y0, x1, y1 = crop
    w, h = x1 - x0, y1 - y0
    frames = []
    for n in range(12):
        f = Image.new("RGBA", (w * 2, h), hex_rgba("#2a2530"))
        for slot, (row, count) in enumerate(((0, 4), (1, 6))):
            c = n % count
            f.alpha_composite(sheet.crop((c * FRAME + x0, row * FRAME + y0, c * FRAME + x1, row * FRAME + y1)), (slot * w, 0))
        frames.append(f.resize((f.width * scale, f.height * scale), Image.NEAREST).convert("RGB"))
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=100, loop=0)
    print("wrote", path)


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

    if "--gif" in sys.argv:  # the docs' hero sample: idle and run side by side, looping
        i = sys.argv.index("--gif")
        save_gif(to_color(compose(sheets, stack("spiky", "plate", 2, True))), Path(sys.argv[i + 1]))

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
