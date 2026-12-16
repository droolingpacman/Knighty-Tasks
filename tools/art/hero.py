"""Draws the hero sprite sheets as pixel art, from code.

Run from the project root:
    python3 tools/art/hero.py            # writes assets/sprites/hero_*.png
    python3 tools/art/hero.py --preview  # also writes a big preview image

The hero is built from parts (legs, coat, torso, head, arm, sword) so every
animation frame stays consistent. Leg poses use simple two-bone math.
"""

import math
import sys
from pathlib import Path

from PIL import Image

FRAME = 64          # frame size in pixels (square)
GROUND = 59         # y of the bottom row of the feet

PALETTE = {
    "O": "#0b0c10",  # outline
    "k": "#1c1d24",  # coat
    "K": "#2f3240",  # coat highlight
    "j": "#141519",  # coat shadow (back side)
    "g": "#7a1717",  # coat lining / hem (crimson)
    "s": "#e3bb9c",  # skin
    "S": "#b78468",  # skin shadow
    "h": "#262a3a",  # hair
    "H": "#4a5372",  # hair highlight
    "r": "#9a1e1e",  # scarf
    "R": "#5e1010",  # scarf shadow
    "e": "#0b0c10",  # eye
    "p": "#2a2c36",  # trousers
    "P": "#1f2028",  # trousers (back leg)
    "t": "#3a2c24",  # boots
    "T": "#2a201b",  # boots (back leg)
    "b": "#4a3222",  # leather (belt, grip)
    "m": "#6b7480",  # steel
    "M": "#b4bdc9",  # steel highlight
    "d": "#454b55",  # steel shadow
    "c": "#4fd1e0",  # blade glow
    "C": "#c8f7fc",  # blade glint
}

HEAD = [  # 11 x 12, facing right. Top-left goes at (x, y) given to blit().
    "..h..h..h..",
    "..hh.hhhh..",
    ".hhhhhhhhh.",
    "hhhHHHHhhhh",
    "hhHHhhhhhhh",
    "hhhhhhhhhhh",
    "hhhhhhshhsh",
    "hhhhsssssss",
    "hhhhSssesss",
    ".hhhSssssS.",
    ".h.hhSSsS..",
    "....SSS....",
]

PAULDRON = [  # front shoulder plate
    ".mmmm.",
    "mMMMmm",
    "mmmmmd",
    ".dddd.",
]


class Canvas:
    def __init__(self):
        self.px = [[None] * FRAME for _ in range(FRAME)]

    def set(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < FRAME and 0 <= y < FRAME and c:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)

    def line(self, a, b, c, width=1):
        """Bresenham line; width > 1 stamps a small square brush."""
        x0, y0 = int(round(a[0])), int(round(a[1]))
        x1, y1 = int(round(b[0])), int(round(b[1]))
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        lo = -(width // 2)
        while True:
            for oy in range(lo, lo + width):
                for ox in range(lo, lo + width):
                    self.set(x0 + ox, y0 + oy, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def polygon(self, pts, c):
        """Fills pixels whose centers are inside the polygon."""
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            cy = y + 0.5
            xs = []
            for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                if (y0 <= cy < y1) or (y1 <= cy < y0):
                    xs.append(x0 + (cy - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[i] - 0.5)), int(math.floor(xs[i + 1] - 0.5)) + 1):
                    self.set(x, y, c)

    def blit(self, rows, x, y):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.set(x + i, y + j, ch)

    def outline(self):
        """Adds a 1px dark outline around the whole silhouette."""
        add = []
        for y in range(FRAME):
            for x in range(FRAME):
                if self.px[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < FRAME and 0 <= ny < FRAME and self.px[ny][nx] not in (None, "O"):
                            add.append((x, y))
                            break
        for x, y in add:
            self.px[y][x] = "O"

    def image(self):
        img = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
        for y in range(FRAME):
            for x in range(FRAME):
                c = self.px[y][x]
                if c:
                    img.putpixel((x, y), hex_rgba(PALETTE[c]))
        return img


def hex_rgba(h):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255)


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


def draw_leg(cv, hip, foot, back):
    k = knee(hip, foot)
    pants, boot = ("P", "T") if back else ("p", "t")
    mid = ((k[0] + foot[0]) / 2, (k[1] + foot[1]) / 2)
    cv.line(hip, k, pants, width=3)
    cv.line(k, mid, pants, width=3)
    cv.line(mid, foot, boot, width=3)
    fx, fy = int(round(foot[0])), int(round(foot[1]))
    cv.rect(fx - 1, fy, fx + 3, fy + 1 if fy < GROUND else fy, boot)  # toe points right


def draw_sword(cv, hand, direction, length=17, glint=None):
    dx, dy = direction
    n = math.hypot(dx, dy)
    dx, dy = dx / n, dy / n
    px, py = -dy, dx  # perpendicular
    at = lambda t, off=0: (hand[0] + dx * t + px * off, hand[1] + dy * t + py * off)
    cv.line(at(-3), at(1), "b")                      # grip
    cv.set(*at(-4), "d")                             # pommel
    cv.line(at(2, -2.5), at(2, 2.5), "d", width=1)   # crossguard
    cv.line(at(3), at(3 + length), "M")              # blade core
    cv.line(at(3, 1), at(2 + length, 1), "c")        # glowing edge
    if glint is not None:
        cv.set(*at(3 + glint, 1), "C")


def frame(pose):
    cv = Canvas()
    b = pose["bob"]      # body bob (negative = up)
    lean = pose["lean"]  # upper body shift forward

    # Legs: back leg first so the front one overlaps it.
    draw_leg(cv, (26, 43), pose["back_foot"], back=True)

    # Long coat: back panel with a tattered, crimson-lined hem.
    flare, flutter = pose["flare"], pose["flutter"]
    hem = [(34 + lean, 49), (32 + lean, 51), (30, 50 + flutter), (28, 52), (26 - flare // 2, 50 - flutter),
           (23 - flare, 52 - flare // 3), (20 - flare, 50 - flare // 2 + flutter), (18 - flare, 51 - flare // 2)]
    coat = [(22 + lean, 29 + b), (34 + lean, 29 + b), (34 + lean, 43 + b)] + hem + [(21 - flare // 3, 36 + b)]
    cv.polygon(coat, "k")
    # Hem: the lowest coat pixel in each column shows the crimson lining.
    for x in range(FRAME):
        col = [y for y in range(FRAME) if cv.px[y][x] == "k"]
        if col and col[-1] > 44:
            cv.set(x, col[-1], "g")
    # Back side of the coat in shadow.
    for y in range(36 + b, 53):
        for x in range(10, 24):
            if cv.px[y][x] == "k":
                cv.set(x, y, "j")
                break

    draw_leg(cv, (30, 43), pose["front_foot"], back=False)

    # Torso.
    x0 = 23 + lean
    cv.rect(x0, 29 + b, x0 + 10, 43 + b, "k")
    cv.rect(x0 + 8, 30 + b, x0 + 9, 39 + b, "K")      # chest highlight
    cv.rect(x0 - 1, 25 + b, x0 + 1, 29 + b, "k")      # tall upturned collar (back)
    cv.rect(x0 + 7, 27 + b, x0 + 9, 29 + b, "K")      # collar (front)
    cv.rect(x0, 40 + b, x0 + 10, 41 + b, "b")         # belt
    cv.set(x0 + 9, 40 + b, "M")                       # buckle
    cv.set(x0 + 9, 41 + b, "m")

    cv.blit(HEAD, x0, 16 + b)
    cv.blit(PAULDRON, x0 + 7, 28 + b)

    # Coat folds.
    cv.line((x0 + 3, 44 + b), (x0 + 1, 50), "K")
    cv.line((x0 - 2, 42 + b), (x0 - 5 - pose["flare"] // 2, 49), "K")

    # Scarf: wrapped around the neck, tail trailing behind in the wind.
    cv.rect(x0, 27 + b, x0 + 7, 28 + b, "r")
    cv.rect(x0, 29 + b, x0 + 5, 29 + b, "R")
    length, droop, amp, phase = pose["scarf"]
    prev = (x0 - 1, 28 + b)
    steps = 6
    for n in range(1, steps + 1):
        t = n / steps
        pt = (x0 - 1 - length * t, 28 + b + droop * t + amp * t * math.sin(3 * math.pi * t + phase))
        cv.line(prev, pt, "r", width=2)
        cv.line((prev[0], prev[1] + 1), (pt[0], pt[1] + 1), "R")
        prev = pt

    # Front arm and sword.
    sh = (x0 + 9, 31 + b)
    el = (sh[0] + pose["elbow"][0], sh[1] + pose["elbow"][1])
    hand = (el[0] + pose["hand"][0], el[1] + pose["hand"][1])
    cv.line(sh, el, "k", width=2)
    cv.line(el, hand, "K", width=2)
    draw_sword(cv, hand, pose["sword"], glint=pose.get("glint"))
    cv.rect(int(hand[0]), int(hand[1]), int(hand[0]) + 1, int(hand[1]) + 1, "s")  # fist

    cv.outline()
    return cv.image()


def idle_frames():
    frames = []
    for i in range(4):
        frames.append(frame({
            "bob": -1 if i in (1, 2) else 0,
            "lean": 0,
            "back_foot": (24, GROUND),
            "front_foot": (32, GROUND),
            "flare": 0,
            "flutter": (0, 1, 1, 0)[i],
            "elbow": (1, 6),
            "hand": (3, 3),
            "sword": (1, 1),     # point down and forward
            "glint": (2, 6, 10, 14)[i],
            "scarf": (1 + (i in (1, 2)), 9, 0, 0),
        }))
    return frames


def run_frames():
    frames = []
    for i in range(6):
        th = 2 * math.pi * i / 6

        def foot(hip_x, phase):
            lift = 5 * max(0.0, -math.sin(phase))
            return (hip_x + 7 * math.cos(phase), GROUND - lift)

        frames.append(frame({
            "bob": -1 if abs(math.cos(th)) <= 0.5 else 0,
            "lean": 1,
            "front_foot": foot(30, th),
            "back_foot": foot(26, th + math.pi),
            "flare": 6,
            "flutter": (0, 1, 0, -1, 0, 1)[i],
            "elbow": (-4, 5),
            "hand": (-4, 2),
            "sword": (-1, 0.55),  # trailing behind
            "scarf": (11, 1, 1.6, i * math.pi / 3),
        }))
    return frames


def sheet(frames):
    img = Image.new("RGBA", (FRAME * len(frames), FRAME), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f, (i * FRAME, 0))
    return img


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites"
    out.mkdir(parents=True, exist_ok=True)
    idle, run = idle_frames(), run_frames()
    sheet(idle).save(out / "hero_idle.png")
    sheet(run).save(out / "hero_run.png")
    print("wrote", out / "hero_idle.png", "and", out / "hero_run.png")

    if "--preview" in sys.argv:
        scale = 6
        rows = [idle, run]
        w = FRAME * max(len(r) for r in rows)
        prev = Image.new("RGBA", (w, FRAME * len(rows)), hex_rgba("#2a2530"))
        for j, r in enumerate(rows):
            for i, f in enumerate(r):
                prev.alpha_composite(f, (i * FRAME, j * FRAME))
        prev = prev.resize((prev.width * scale, prev.height * scale), Image.NEAREST)
        path = Path(sys.argv[sys.argv.index("--preview") + 1]) if len(sys.argv) > sys.argv.index("--preview") + 1 else out / "hero_preview.png"
        prev.save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
