"""Draws the two cats that can turn up beside the road (32x24 frames, facing LEFT).

Run from the project root:
    python3 tools/art/cats.py [--preview out.png]

Writes to assets/sprites/cats/:
    coon.png   a fluffy tortoiseshell Maine Coon: mottled black, brown and ginger,
               lynx tufts on the ears, yellow-green eyes, a huge plume of a tail
    tux.png    a tuxedo cat: black with white paws, chest and chin, amber eyes,
               a little stub of a tail

Both sheets share the same frames, in this order (see FRAMES):
    sit, sit_blink, sit_meow, groom1, groom2, sleep1, sleep2, startle,
    run1, run2, run3, run4, jump, stretch

The poses are drawn once as character maps; each cat then gets its own
colors, markings and tail. Keys in the maps:
    b fur   B fur shadow   a ear tip (Maine Coon tufts grow from here)
    w chest   f paws   u muzzle   e eye   k closed eye   n nose   p inner ear
    m open mouth   t tongue
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, preview, sheet

W, H = 32, 24

FRAMES = ["sit", "sit_blink", "sit_meow", "groom1", "groom2", "sleep1", "sleep2", "startle",
          "run1", "run2", "run3", "run4", "jump", "stretch"]

# ---------------------------------------------------------------- poses
# Each pose: (rows, x, y) placed on the frame, plus where its tail starts.

HEAD_FRONT = [
    ".a.....a.",
    "bpb...bpb",
    "bbbbbbbbb",
    "bbebbbebb",
    "bbbbnbbbb",
    ".bbuuubb.",
    "..bbbbb..",
]

SIT_BODY = [
    ".wwwbbbb....",
    "wwwwbbbbbb..",
    "wwwbbbbbbbb.",
    "wwwbbbbbbbbb",
    "wwbbbbbbBbbb",
    "wwbbbbbBBbbb",
    "wfbbbbbBBbbb",
    "ffbbbbbBBbbb",
    "ffbbbbbbBbbb",
    "ffbfbbbbbbbb",
    "ff.fbbbbbbbb",
    "ff.ff.fffbb.",
]


def with_face(rows, eyes="open", mouth=False):
    """A copy of HEAD_FRONT with the eyes and mouth changed."""
    out = [list(r) for r in rows]
    if eyes == "closed":
        out[3] = list("bbkbbbkbb")
    elif eyes == "happy":
        out[2] = list("bbkbbbkbb")
        out[3] = list("bbbbbbbbb")
    if mouth:
        out[5] = list(".bbumubb.")
        out[6] = list("..bbtbb..")
    return ["".join(r) for r in out]


def pose_sit(eyes="open", mouth=False):
    return [(SIT_BODY, 6, 11), (with_face(HEAD_FRONT, eyes, mouth), 5, 4)]


def pose_groom(lick=False):
    """Sitting, one front paw raised to the mouth, eyes shut."""
    body = [list(r) for r in SIT_BODY]
    for y in range(8, 12):          # the far front leg is lifted off the ground
        for x in (3, 4):
            if body[y][x] == "f":
                body[y][x] = "." if y >= 10 else "b"
    head = with_face(HEAD_FRONT, "closed")
    lift = 1 if lick else 0
    # The raised paw held up beside the mouth, outlined so it reads against the face.
    paw = ["OOOO", "Offf", "Offf", "OObb", ".Obb", ".Obb"]
    parts = [(["".join(r) for r in body], 6, 11), (head, 5, 4), (paw, 3, 8 - lift)]
    if lick:
        parts.append((["t"], 7, 9))
    return parts


SLEEP_HEAD = [
    ".a....a..",
    "bpb..bpb.",
    "bbbbbbbbb",
    "bkkbbkkbb",
    "bbbnbbbbb",
    ".buubbbb.",
]

SLEEP_BODY = [
    "....bbbbbbb...",
    "..bbbbbbbbbbb.",
    ".bbbbbbbbbbbbb",
    "bbbbbbbbbBbbbb",
    "bbbbbbbbBBbbbb",
    "bbbbbbbBBbbbbb",
    "wbbbbbbbbbbbb.",
    ".wwbbbbbbbbb..",
]


def pose_sleep(breath):
    body = SLEEP_BODY if breath == 0 else [SLEEP_BODY[0].replace(".bbbbbbb", "bbbbbbbbb", 1)] + SLEEP_BODY
    y = 15 if breath == 0 else 14
    paws = ["ffff.", ".ffff"]
    return [(body, 9, y), (SLEEP_HEAD, 3, 15), (paws, 3, 21)]


PROFILE_HEAD = [
    "...a.a.",
    "..bpbpb",
    ".bbbbbb",
    "bbebbbb",
    "nbbbbbb",
    "uubbbb.",
    ".bbbb..",
]


def profile_head(eye="e", mouth=False):
    rows = [r.replace("e", eye) for r in PROFILE_HEAD]
    if mouth:
        rows[4] = "nmbbbbb"
        rows[5] = "mtbbbb."
    return rows


class Side:
    """A side-on cat facing left: a curved body, a profile head and four legs."""

    def __init__(self, x0, x1, cy, h, arch=0.0, tilt=0.0):
        self.x0, self.x1, self.cy, self.h, self.arch, self.tilt = x0, x1, cy, h, arch, tilt

    def column(self, x):
        u = (x - (self.x0 + self.x1) / 2) / ((self.x1 - self.x0) / 2)
        if abs(u) > 1:
            return None
        bulge = math.sqrt(1 - u * u)
        mid = self.cy + self.tilt * u - self.arch * (1 - u * u)
        return mid - self.h / 2 * bulge, mid + self.h / 2 * bulge * 0.9 + self.arch * 0.35 * (1 - u * u)

    def top(self, x):
        c = self.column(x)
        return c[0] if c else None

    def draw(self, cv):
        for x in range(int(self.x0), int(self.x1) + 1):
            c = self.column(x + 0.5)
            if not c:
                continue
            t, b = int(round(c[0])), int(round(c[1]))
            for y in range(t, b + 1):
                cv.set(x, y, "b")
            cv.set(x, b, "B")
            if x < self.x0 + 4:  # chest
                cv.set(x, b, "w")
                cv.set(x, b - 1, "w")


def leg(cv, a, b):
    cv.line(a, b, "b", width=2)
    cv.set(b[0], b[1], "f")
    cv.set(b[0] + 1, b[1], "f")
    cv.set(b[0], b[1] - 1, "f")


def side_pose(body, legs, head, head_at):
    def fn(cv):
        for a, b in legs:
            leg(cv, a, b)
        body.draw(cv)
        cv.blit(head, head_at[0], head_at[1])
    return fn


RUN_LEGS = [
    # front legs (from the shoulder at x 11), back legs (from the hip at x 21)
    [((11, 15), (5, 20)), ((12, 15), (7, 21)), ((21, 15), (26, 20)), ((22, 15), (24, 21))],
    [((11, 15), (11, 22)), ((12, 15), (14, 21)), ((21, 15), (17, 22)), ((22, 15), (19, 21))],
    [((11, 15), (8, 22)), ((12, 15), (10, 22)), ((21, 15), (26, 19)), ((22, 15), (24, 20))],
    [((11, 15), (5, 19)), ((12, 15), (7, 20)), ((21, 15), (20, 22)), ((22, 15), (22, 22))],
]
RUN_ARCH = [0.0, 1.5, 0.5, 0.5]


def pose_side(name):
    if name == "startle":
        body = Side(9, 24, 12, 5, arch=4)
        legs = [((10, 13), (9, 22)), ((12, 13), (11, 22)), ((22, 13), (21, 22)), ((23, 13), (23, 22))]
        return side_pose(body, legs, profile_head(), (3, 6)), (23, 9)
    if name.startswith("run"):
        i = int(name[3]) - 1
        body = Side(9, 25, 14, 6, arch=RUN_ARCH[i])
        return side_pose(body, RUN_LEGS[i], profile_head(), (3, 9 - (1 if i == 1 else 0))), (24, 13)
    if name == "jump":
        body = Side(8, 26, 11, 5, arch=0.5)
        legs = [((10, 12), (3, 12)), ((11, 12), (4, 14)), ((23, 12), (29, 15)), ((24, 12), (28, 17))]
        return side_pose(body, legs, profile_head(), (2, 6)), (25, 10)
    if name == "stretch":
        body = Side(8, 25, 15, 5, tilt=-3.5)
        legs = [((10, 19), (3, 22)), ((11, 19), (5, 22)), ((22, 13), (21, 22)), ((23, 13), (23, 22))]
        return side_pose(body, legs, profile_head("k", True), (2, 15)), (24, 10)
    raise KeyError(name)


POSES = {
    "sit": (pose_sit(), (17, 20)),
    "sit_blink": (pose_sit("closed"), (17, 20)),
    "sit_meow": (pose_sit("happy", True), (17, 20)),
    "groom1": (pose_groom(), (17, 20)),
    "groom2": (pose_groom(True), (17, 20)),
    "sleep1": (pose_sleep(0), (22, 21)),
    "sleep2": (pose_sleep(1), (22, 21)),
}
for _n in ("startle", "run1", "run2", "run3", "run4", "jump", "stretch"):
    POSES[_n] = pose_side(_n)


# ---------------------------------------------------------------- cats

COON = {
    "b": "#3a2b25", "B": "#241a18", "a": "#3a2b25",
    "w": "#7a5b45", "f": "#3a2b25", "u": "#5a4335",
    "e": "#c4cc4a", "k": "#120d0d", "n": "#6e4a44", "p": "#a06e5c",
    "m": "#5a1f24", "t": "#e39aa0",
    "o": "#c2722d", "g": "#e0a35c", "K": "#1a1416",  # tortie patches: orange, ginger, black
}

TUX = {
    "b": "#27242c", "B": "#17151b", "a": "#27242c",
    "w": "#ebe8e1", "f": "#ebe8e1", "u": "#ebe8e1",
    "e": "#e0a840", "k": "#08080a", "n": "#e8a3a8", "p": "#7a5560",
    "m": "#5a1f24", "t": "#e39aa0",
}


def noise(x, y, seed):
    """Smooth-ish value noise in 0..1 for tortoiseshell patches."""
    def h(ix, iy):
        n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
        n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
        return (n ^ (n >> 16)) / 0xFFFFFFFF
    gx, gy = x / 3.0, y / 3.0
    x0, y0 = int(math.floor(gx)), int(math.floor(gy))
    fx, fy = gx - x0, gy - y0
    top = h(x0, y0) * (1 - fx) + h(x0 + 1, y0) * fx
    bot = h(x0, y0 + 1) * (1 - fx) + h(x0 + 1, y0 + 1) * fx
    return top * (1 - fy) + bot * fy


TAILS = {
    # Maine Coon plume: (angle the tail leaves at, how much it curls, length) per pose.
    "sit": (-80, 70, 13), "sit_blink": (-70, 95, 13), "sit_meow": (-80, 70, 13),
    "groom1": (-75, 80, 13), "groom2": (-75, 80, 13),
    "sleep1": (170, 150, 13), "sleep2": (170, 150, 13),
    "startle": (-95, 10, 12),
    "run1": (-20, 30, 12), "run2": (-35, 40, 12), "run3": (-15, 25, 12), "run4": (-30, 35, 12),
    "jump": (-5, 15, 12), "stretch": (-80, 60, 12),
}
STUBS = {"startle": (0, -2), "sleep1": (0, 0), "sleep2": (0, 0)}


def tail(cv, cat, name, base):
    """Coon: a thick, fluffy plume. Tux: a short stub."""
    bx, by = base
    if cat == "tux":
        dx, dy = STUBS.get(name, (1, -1))
        cv.circle(bx + 1 + dx, by + dy, 1.5, "b")
        return
    angle, curl, length = TAILS[name]
    x, y = bx + 0.5, by + 0.5
    a = math.radians(angle)
    puffed = name == "startle"
    for i in range(length):
        t = i / (length - 1)
        r = (1.6 + 1.6 * math.sin(math.pi * min(t * 1.15, 1.0))) * (1.25 if puffed else 1.0)
        cv.circle(x, y, r, "b")
        if t > 0.85:
            cv.circle(x, y, r * 0.6, "g")  # lighter tip
        a += math.radians(curl) / length
        x += math.cos(a) * 1.05
        y += math.sin(a) * 1.05
    # Fluffy, ragged edge.
    for yy in range(H):
        for xx in range(W):
            if cv.get(xx, yy) is None and noise(xx * 3, yy * 3, 5) > 0.7:
                n = sum(1 for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if cv.get(xx + ddx, yy + ddy) in ("b", "g"))
                if n >= 2:
                    cv.set(xx, yy, "b")


def draw(cat, name):
    pal = COON if cat == "coon" else TUX
    tail_cv = Canvas(W, H, pal)
    parts, base = POSES[name]
    tail(tail_cv, cat, name, base)
    cv = Canvas(W, H, pal)
    if callable(parts):
        parts(cv)
    else:
        for rows, x, y in parts:
            cv.blit(rows, x, y)
    body = {(x, y) for y in range(H) for x in range(W) if cv.get(x, y)}
    # Lay the tail behind the body, with a shadow line where they meet.
    for y in range(H):
        for x in range(W):
            k = tail_cv.get(x, y)
            if k and (x, y) not in body:
                touches = any((x + dx, y + dy) in body for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                cv.set(x, y, "B" if touches and cat == "coon" else k)
    if cat == "coon":
        # Lynx tufts above the ear tips, and tortoiseshell patches over the fur.
        tips = [(x, y) for y in range(H) for x in range(W) if cv.get(x, y) == "a"]
        for x, y in tips:
            cv.set(x, y - 1, "b")

        face = {(x + dx, y + dy) for y in range(H) for x in range(W) if cv.get(x, y) in ("e", "k", "n", "u", "m")
                for dx in (-1, 0, 1) for dy in (-1, 0, 1)}

        def mottle(x, y, k):
            if k not in ("b", "a") or (x, y) in face:
                return None
            v = noise(x * 1.4, y * 1.4, 7)
            if v > 0.64:
                return "g" if noise(x * 2, y * 2, 11) > 0.62 else "o"
            if v < 0.3:
                return "K"
            return None
        cv.recolor_where(mottle)
    cv.outline()
    return cv.image()


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "cats"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for cat in ("coon", "tux"):
        frames = [draw(cat, n) for n in FRAMES]
        sheet(frames).save(out / f"{cat}.png")
        rows.append(frames)
    print("wrote coon.png, tux.png to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview(rows, path, scale=8)
        print("wrote", path)


if __name__ == "__main__":
    main()
