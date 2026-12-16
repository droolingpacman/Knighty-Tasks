"""Draws enemy sprite sheets (64x64 frames, facing LEFT toward the hero).

Run from the project root:
    python3 tools/art/enemies.py [--preview out.png]

Writes to assets/sprites/enemies/:
    ghoul_walk.png   4 frames: hunched undead with a rusted blade
    wraith_float.png 4 frames: hooded floating wraith with a scythe
"""

import math
import sys
from pathlib import Path

from pixel import Canvas, preview, sheet

FRAME = 64
GROUND = 59

PALETTE = {
    # ghoul
    "k": "#6a7563",  # skin
    "K": "#4a5445",  # skin shadow
    "l": "#8a9580",  # skin highlight
    "r": "#43372f",  # rags
    "R": "#2e2520",  # rags shadow
    "e": "#ff4a3d",  # glowing eyes
    "E": "#ffb3a8",  # eye core
    "T": "#d8d0b8",  # teeth / bone
    "u": "#7a4a2a",  # rust
    "U": "#a5683a",  # rust highlight
    "a": "#5e5a55",  # dull steel
    "A": "#9a958c",  # steel edge
    # wraith
    "q": "#1f1828",  # cloak
    "Q": "#352a45",  # cloak highlight
    "v": "#120e17",  # hood void
    "b": "#c9bfa6",  # bone hands
    "B": "#968c76",  # bone shadow
    "w": "#5a4030",  # scythe pole
    "s": "#8d96a3",  # scythe blade
    "S": "#c3cad4",  # scythe edge
}


def knee_back(hip, foot, length):
    """Two-bone IK with the knee bending toward -x (character faces left)."""
    vx, vy = foot[0] - hip[0], foot[1] - hip[1]
    d = min(math.hypot(vx, vy), 2 * length - 0.01)
    mx, my = (hip[0] + foot[0]) / 2, (hip[1] + foot[1]) / 2
    h = math.sqrt(max(length ** 2 - (d / 2) ** 2, 0))
    n = math.hypot(vx, vy) or 1
    px, py = -vy / n, vx / n
    if px > 0:
        px, py = -px, -py
    return (mx + px * h, my + py * h)


def ghoul(i):
    cv = Canvas(FRAME, FRAME, PALETTE)
    th = 2 * math.pi * i / 4
    bob = 0 if i % 2 == 0 else -1

    def leg(hip, phase, skin, rag):
        foot = (hip[0] - 5 * math.cos(phase), GROUND - 3 * max(0.0, math.sin(phase)))
        k = knee_back(hip, foot, 7.5)
        cv.line(hip, k, rag, width=3)
        cv.line(k, foot, skin, width=2)
        fx, fy = int(round(foot[0])), int(round(foot[1]))
        cv.rect(fx - 3, fy, fx, fy, skin)  # long toes point left

    leg((35, 45), th + math.pi, "K", "R")  # back leg

    # Hunched torso: a lumpy polygon leaning forward (left).
    torso = [(40, 46 + bob), (43, 38 + bob), (40, 31 + bob), (32, 27 + bob), (25, 29 + bob),
             (23, 34 + bob), (28, 40 + bob), (31, 47 + bob)]
    cv.polygon(torso, "k")
    cv.line((40, 31 + bob), (33, 28 + bob), "l")          # moonlit back
    for y in (33, 36, 39):                                 # ribs
        cv.line((29, y + bob), (33, y + 1 + bob), "K")
    # Rag loincloth / tattered wrap.
    cv.polygon([(29, 42 + bob), (41, 42 + bob), (42, 50), (39, 48), (36, 51), (33, 48), (30, 50)], "r")
    cv.line((30, 43 + bob), (41, 43 + bob), "R")

    leg((32, 46), th, "k", "r")  # front leg

    # Head, low and forward, with glowing eyes and jagged teeth.
    hx, hy = 20, 27 + bob
    cv.polygon([(hx, hy), (hx + 7, hy - 4), (hx + 10, hy), (hx + 8, hy + 6), (hx + 1, hy + 6)], "k")
    cv.rect(hx + 1, hy - 2, hx + 7, hy - 1, "K")             # brow ridge
    cv.rect(hx - 1, hy + 4, hx + 4, hy + 5, "K")             # jaw
    cv.set(hx, hy + 4, "T"); cv.set(hx + 2, hy + 4, "T")     # teeth
    cv.set(hx + 2, hy + 1, "e"); cv.set(hx + 3, hy + 1, "E")  # eye
    # A few strands of lank hair.
    for dx in (5, 7, 9):
        cv.line((hx + dx, hy - 4), (hx + dx + 2, hy + 3), "R")

    # Arms: back arm hangs, front arm drags a rusted blade.
    swing = 2 * math.sin(th)
    cv.line((34, 31 + bob), (30 + swing, 38 + bob), "K", width=2)
    cv.line((30 + swing, 38 + bob), (27 + swing, 44 + bob), "K", width=2)
    sh = (27, 31 + bob)
    el = (22 - swing, 36 + bob)
    hand = (19 - swing, 41 + bob)
    cv.line(sh, el, "k", width=2)
    cv.line(el, hand, "k", width=2)
    # Blade: chipped, pointing down-left toward the ground.
    hx2, hy2 = int(hand[0]), int(hand[1])
    cv.line((hx2 + 1, hy2 - 1), (hx2, hy2 + 1), "w")       # grip
    cv.line((hx2 - 2, hy2 + 1), (hx2 + 2, hy2 + 1), "a")   # guard
    cv.line((hx2, hy2 + 2), (hx2 - 6, hy2 + 13), "a", width=2)
    cv.line((hx2 - 1, hy2 + 2), (hx2 - 7, hy2 + 13), "A")      # edge
    for t in (0.35, 0.6, 0.8):                                  # rust spots
        cv.set(hx2 - 6 * t, hy2 + 2 + 11 * t, "u")
    cv.set(hx2 - 4, hy2 + 8, "U")
    cv.rect(hx2, hy2, hx2 + 1, hy2 + 1, "l")               # knuckles

    cv.outline()
    return cv.image()


def wraith(i):
    cv = Canvas(FRAME, FRAME, PALETTE)
    bob = (0, -1, -2, -1)[i]
    ph = i * math.pi / 2
    top = 16 + bob

    # Scythe behind the body: pole and curved blade.
    cv.line((40, top + 4), (30, top + 42), "w", width=2)
    blade = [(41, top + 2), (34, top - 1), (26, top), (19, top + 4), (16, top + 9),
             (22, top + 5), (29, top + 3), (37, top + 4)]
    cv.polygon(blade, "s")
    cv.line((19, top + 4), (29, top + 1), "S")
    cv.line((29, top + 1), (37, top + 2), "S")

    # Cloak: a hooded teardrop with tattered, waving wisps at the bottom.
    body = [(33, top), (40, top + 4), (42, top + 14), (43, top + 26)]
    hem = []
    for n in range(7):
        x = 43 - n * 3.3
        y = top + 34 + (3 if n % 2 == 0 else 0) + 2 * math.sin(ph + n * 1.3)
        hem.append((x, y))
    body += hem + [(22, top + 24), (24, top + 12), (27, top + 4)]
    cv.polygon(body, "q")
    # Folds and moonlit edge.
    cv.line((40, top + 6), (42, top + 25), "Q")
    cv.line((33, top + 14), (31, top + 32), "Q")
    cv.line((37, top + 16), (37, top + 33), "Q")

    # Hood opening with glowing eyes.
    cv.polygon([(26, top + 5), (32, top + 3), (33, top + 8), (31, top + 13), (26, top + 12)], "v")
    cv.set(28, top + 8, "e"); cv.set(29, top + 8, "E"); cv.set(31, top + 8, "e")

    # Skeletal hands gripping the pole.
    for hx, hy in ((36, top + 15), (33, top + 26)):
        cv.rect(hx, hy, hx + 2, hy + 1, "b")
        cv.set(hx, hy + 2, "B"); cv.set(hx + 2, hy + 2, "B")

    cv.outline()
    return cv.image()


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "enemies"
    out.mkdir(parents=True, exist_ok=True)
    g = [ghoul(i) for i in range(4)]
    w = [wraith(i) for i in range(4)]
    sheet(g).save(out / "ghoul_walk.png")
    sheet(w).save(out / "wraith_float.png")
    print("wrote ghoul_walk.png, wraith_float.png to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([g, w], path)
        print("wrote", path)


if __name__ == "__main__":
    main()
