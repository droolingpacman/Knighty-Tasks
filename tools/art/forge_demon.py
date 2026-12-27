"""A greater demon, a boss for the Trials: a sample, not in the game. The forge's hardest piece, and how to make another like it.

All of him but the horns is drawn with the forge's pencil (forge_draw.py), a layer to each part, from the farthest wing to
the nearest hand. He was sculpted at first, and looked like a toy: a big muscle came out as a balloon, a face as a mask.
What made the difference is written in docs/ART_DIRECTION.md, "The forge".

    python3 tools/art/forge_demon.py OUT.gif      him breathing, large
"""

import math
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from forge import Piece, along, hoop, smooth, tube
from forge_draw import Sheet, outlined

SIZE = (206, 212)


# --- Strokes ------------------------------------------------------------------------------------------------------------


def P(points):
    return [tuple(map(float, q)) for q in points]


def bow(a, c, b, n=14, u0=0, u1=1):
    """The curve from a to b that leans toward c, from u0 to u1 of the way."""
    a, b, c = (np.array(v, float) for v in (a, b, c))
    u = np.linspace(u0, u1, n)[:, None]
    return (1 - u) ** 2 * a + 2 * u * (1 - u) * c + u * u * b


def between(f, g, t, u0=0, u1=1, n=14):
    """A curve lying between two others."""
    return bow(*[np.array(f[k], float) * (1 - t) + np.array(g[k], float) * t for k in range(3)], n, u0, u1)


def clump(s, x, y, l, w, lean, t, m="fur"):
    """A lock of fur: broad at the root, hooked at the tip, lit down its left, dark under its right."""
    tip = (x + lean, y + l)
    L = [(x - w / 2, y - 1), (x - w / 2 + lean * 0.12, y + l * 0.5), tip]
    R = [tip, (x + w / 2 + lean * 0.62, y + l * 0.52), (x + w / 2, y - 1)]
    s.plane(L + R[1:], t, m, rough=False)
    s.plane(
        [
            (x - w / 2, y),
            (x - w / 2 + lean * 0.12, y + l * 0.5),
            (x + lean * 0.9, y + l * 0.9),
            (x - w * 0.05 + lean * 0.3, y + l * 0.45),
            (x - w * 0.12, y),
        ],
        min(5, t + 1),
        m,
        rough=False,
    )
    s.line([(x + w / 2 + 0.6, y + l * 0.12), (x + w / 2 + 0.7 + lean * 0.62, y + l * 0.52), (x + lean + 0.6, y + l)], "ink")


def digit(s, pts, w, lit, t=2, claw=None):
    """A finger along its joints, swollen at each; `lit`: the side the fire is on (1: its right)."""
    q = np.concatenate([bow(a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b, 6)[:-1] for a, b in zip(pts, pts[1:])] + [np.array(pts[-1:], float)])
    n = len(q)
    d = np.gradient(q, axis=0)
    r = np.stack([-d[:, 1], d[:, 0]], 1) / np.linalg.norm(d, axis=1)[:, None]
    r *= np.where(r[:, :1] * lit < 0, -1, 1)
    W = w * (1 - 0.34 * np.linspace(0, 1, n)) * (1 + 0.16 * np.cos(np.linspace(0, 1, n) * (len(pts) - 1) * 2 * math.pi))
    W = W[:, None]
    if claw:
        e = q[-1]
        m, c = np.array(claw[0], float), np.array(claw[1], float)
        k = W[-1] * 0.95
        s.plane(P([e - r[-1] * k, m - r[-1] * k * 0.6, c, m + r[-1] * k * 0.6, e + r[-1] * k]), 2, "horn", only=False, rough=False)
        s.plane(P([e + r[-1] * k * 0.1, m, c, m + r[-1] * k * 0.7, e + r[-1] * k]), 4, "horn", rough=False)
    e = P(q + r * W) + P(q - r * W)[::-1]
    s.plane(e, "ink", only=False, rough=False)
    s.plane(P(q + r * (W - 0.1)) + P(q - r * (W - 0.7))[::-1], t - 1, rough=False, only=False)
    s.plane(P(q + r * W) + P(q - r * W * 0.1)[::-1], t, rough=False)
    [s.plane(P(q + r * W)[i : i + 4] + P(q + r * W * 0.3)[i : i + 4][::-1], t + 2, rough=False) for i in range(1, n - 3, 5)]
    for i in range(5, n - 1, 5):
        s.line(P([q[i] - r[i] * W[i], q[i] + r[i] * W[i] * 0.7]))


# --- Wings and legs -------------------------------------------------------------------------------------------------------


def wing(size, wrist, root, elbow, fingers, last, dark=0, seed=1, flap=0, at=(0, 0), w=2.1, rents=()):
    """`fingers`: (bend, tip) of each from the wrist, first the top one; `last`: where the skin meets his back."""
    s = Sheet(*size, "wing_red", rough=0.35, seed=seed)
    rng = np.random.default_rng(seed)
    far = lambda q, k=1: (q[0] + at[0], q[1] + at[1] + flap * k * min(1.6, math.dist(q, root) / 70))
    o = np.array(far(wrist))
    F = [(o, far(c), far(t)) for c, t in fingers]
    E = far(elbow)
    R = far(root)
    F.append((o, ((o[0] + E[0]) / 2, (o[1] + E[1]) / 2 + 6), far(last)))
    T = lambda t: max(0, t - dark)
    for i, (f, g) in enumerate(zip(F, F[1:])):
        a, b = np.array(f[2]), np.array(g[2])
        m = (a + b) / 2
        c = m + (o - m) * (0.5 if i < len(F) - 2 else 0.34)
        hem = bow(a, c, b, 15)
        hem[1:-1] += (
            (o - m) / np.linalg.norm(o - m) * np.where(np.arange(13) % 3 == 0, rng.uniform(1, 4, 13), rng.uniform(-1, 0.6, 13))[:, None]
        )  # frayed
        s.plane(P(bow(*f)) + P(hem)[1:-1] + P(bow(*g))[::-1], T(1), only=False, rough=False)
        band = lambda t0, t1, u0, t: s.plane(P(between(f, g, t0, u0, 1.0)) + P(between(f, g, t1, u0, 1.0))[::-1], T(t), rough=True)
        band(0, 0.2, 0.12, 0)  # under the finger: its shadow
        x = rng.uniform(0.3, 0.36)
        y = rng.uniform(0.56, 0.62)
        z = rng.uniform(0.8, 0.86)
        band(x, y, 0.22, 2)
        band(x + 0.03, x + 0.15, 0.34, 3)
        band(z, 0.97, 0.3, 2)
        s.line(P(between(f, g, x, rng.uniform(0.3, 0.4), 0.86)), 0)
        s.line(P(between(f, g, y, rng.uniform(0.2, 0.3), 0.92)))
        s.line(P(between(f, g, z, rng.uniform(0.4, 0.5), 0.9)), 0)
        for _ in range(2):
            t, u = rng.uniform(0.3, 0.9), rng.uniform(0.45, 0.75)
            s.line(P(between(f, g, t, u, u + 0.09, 4) + [1.2, 0]), T(3))

    def bone(f, w, lit):
        q = bow(*f, 18)
        d = np.gradient(q, axis=0)
        n = np.stack([d[:, 1], -d[:, 0]], 1) / np.linalg.norm(d, axis=1)[:, None]
        n *= np.sign(-(n[4] @ [0.35, 0.94])) or 1
        W = w * (1 - 0.72 * np.linspace(0, 1, 18)) * np.interp(np.arange(18), [0, 6, 7, 8, 9, 17], [1, 0.86, 1.32, 1.2, 0.9, 1])
        s.plane(P(q + n * W[:, None]) + P(q - n * W[:, None])[::-1], T(2), "plum", only=False, rough=False)
        s.plane(P(q + n * W[:, None])[1:12] + P(q + n * W[:, None] * 0.1)[1:12][::-1], lit, "plum", rough=False)
        s.line(P(q - n * (W[:, None] + 0.7)))
        e = q[-1]
        v = (q[-1] - q[-3]) / np.linalg.norm(q[-1] - q[-3])
        s.plane(P([e + n[-1] * 1.2 - v * 2, e - n[-1] * 1.2 - v * 2, e + v * 4]), T(3), "horn", only=False, rough=False)

    for f in F[:-1][::-1]:
        bone(f, w, T(4))
    arm = np.concatenate([bow(R, ((R[0] + E[0]) / 2 - 3, (R[1] + E[1]) / 2), E, 8), bow(E, ((o[0] + E[0]) / 2 + 2, (o[1] + E[1]) / 2), o, 8)[1:]])
    d = np.gradient(arm, axis=0)
    n = np.stack([d[:, 1], -d[:, 0]], 1) / np.linalg.norm(d, axis=1)[:, None]
    n *= -np.sign(n[7][0]) or 1
    W = np.interp(np.arange(15), [0, 4, 7, 10, 14], [4.6, 4.2, 3.6, 2.7, 3.2]) * w / 2.1
    W = W[:, None]
    s.plane(P(arm + n * W) + P(arm - n * W)[::-1], T(2), "plum", only=False)
    s.plane(P(arm + n * W) + P(arm + n * W * 0.15)[::-1], T(3), "plum")
    s.plane(P(arm + n * W * 0.9)[2:11] + P(arm + n * W * 0.45)[2:11][::-1], T(4), "plum")
    s.line(P(arm - n * W * 0.4)[1:12])
    s.line(P(arm - n * (W + 0.6)))
    x, y = o
    k = 1 if fingers[0][1][0] > wrist[0] else -1
    s.plane(
        P([(x - 2.6 * k, y), (x + 2.4 * k, y - 1), (x + 1 * k, y - 9), (x - 4.4 * k, y - 15), (x - 2.6 * k, y - 8)]),
        T(2),
        "horn",
        only=False,
        rough=False,
    )
    s.plane(P([(x - 2.2 * k, y - 2), (x - 0.6 * k, y - 2), (x - 1.4 * k, y - 8), (x - 3.8 * k, y - 13)]), T(4), "horn", rough=False)
    im = s.image()
    a = np.array(im)
    for c in rents:
        a[s._inside([far(q) for q in c], False)] = 0
    return outlined(Image.fromarray(a))


NEAR = dict(
    wrist=(138, 34),
    root=(121, 84),
    elbow=(128, 56),
    fingers=[((168, 14), (197, 37)), ((187, 36), (201, 83)), ((176, 62), (188, 127)), ((153, 68), (158, 119))],
    last=(126, 104),
    seed=5,
    rents=[[(181, 99), (185, 106), (172, 88)], [(170, 40), (174, 45), (166, 41)]],
)
FAR = dict(
    wrist=(66, 55),
    root=(90, 86),
    elbow=(80, 68),
    fingers=[((47, 46), (31, 75)), ((47, 70), (43, 110)), ((62, 80), (64, 116))],
    last=(84, 100),
    dark=1,
    seed=8,
    w=1.7,
    rents=[[(47, 95), (50, 99), (53, 86)]],
)


def hoof(s, x, y, k=1.0, t=0):
    """Cloven, seen a little from the side, worn and chipped; (x, y): the middle of its sole."""
    q = lambda pts: [(x + a * k, y + b * k) for a, b in pts]
    s.plane(q([(1, -12), (8, -12.6), (12, -7), (14.6, -1.6), (14, 0), (1.6, 0), (2.4, -4)]), 1 + t, "horn", only=False, rough=False)
    s.plane(q([(3, -11), (7.6, -11.6), (11, -6.6), (12.4, -3), (4, -2.6)]), 2 + t, "horn", rough=False)
    s.plane(q([(4, -10.4), (6.6, -10.8), (8, -6), (5, -4)]), 3 + t, "horn", rough=False)
    s.plane(
        q([(-9, -11), (0, -12.6), (1.4, -7), (-0.6, -2.6), (-1.6, 0), (-15, 0), (-15.4, -2), (-12.6, -6)]), 1 + t, "horn", only=False, rough=False
    )
    s.plane(q([(-9, -10.4), (-1.4, -11.6), (0, -7), (-1.6, -2.4), (-14, -2.4), (-12, -6)]), 2 + t, "horn", rough=False)
    s.plane(q([(-8.6, -10), (-4, -10.6), (-5, -5), (-6.6, -2.8), (-13.4, -2.8), (-11.4, -6)]), 3 + t, "horn", rough=False)
    s.plane(q([(-8.2, -9.6), (-6.2, -10), (-8.6, -4.6), (-12, -3.4), (-10.6, -6.4)]), 5 + t, "horn", rough=False)
    s.line(q([(1, -12), (1.6, -7), (0, -2.8), (-0.6, 0)]))  # The cleft.
    s.line(q([(-3, -9.6), (-3.6, -6), (-3, -3.4)]), 1 + t, "horn")
    s.line(q([(-11, -4.4), (-5, -4.8)]), 2 + t, "horn")
    s.line(q([(9, -9), (10, -5.6), (9.4, -3.4)]), 0, "horn")
    s.line(q([(-8, 0), (-7.4, -2)]))
    s.line(q([(7, 0), (7.4, -1.6)]))


def shin(s, x, y, k=1.0, t=0):
    """A goat's leg from the knee down: a full calf, the hock behind, a narrow ankle and a flare over the hoof; (x, y): the middle of its sole."""
    P = lambda pts, tone: s.plane([(x + a * k, y - b * k) for a, b in pts], max(0, tone + t), "fur", only=False, rough=False)
    P(
        [
            (-7, 42),
            (9, 42),
            (13, 36),
            (17, 32.6),
            (14, 30),
            (13, 26),
            (15.4, 22),
            (10.6, 21),
            (9.4, 17),
            (12.6, 11),
            (12, 8),
            (8, 10.4),
            (6, 7),
            (3, 10),
            (0, 7.4),
            (-3, 10),
            (-7, 7),
            (-7.4, 11),
            (-10.6, 10),
            (-7.4, 16),
            (-5.6, 20),
            (-8.4, 23),
            (-6.6, 27),
            (-10, 30),
            (-7.6, 34),
        ],
        0,
    )
    P(
        [
            (-7, 42),
            (9, 42),
            (9.6, 34),
            (6.4, 27),
            (4.4, 20),
            (6.4, 12),
            (3, 11),
            (0, 8.4),
            (-3, 11),
            (-6.4, 8),
            (-7, 12),
            (-9, 11),
            (-6, 17),
            (-4.4, 21),
            (-7, 23.4),
            (-5.6, 27),
            (-8.6, 30),
            (-6.8, 34),
        ],
        1,
    )
    P(
        [
            (-7, 42),
            (3, 42),
            (4, 34),
            (1, 28),
            (0, 21),
            (1.4, 14),
            (-2, 12),
            (-4, 13),
            (-5.6, 10),
            (-6.4, 13),
            (-4.6, 18),
            (-3, 22),
            (-5.4, 24),
            (-4.4, 28),
            (-7.4, 30.6),
            (-6, 35),
        ],
        2,
    )
    P([(-6, 41), (-1, 41), (0, 35), (-2.6, 30), (-2.6, 25), (-1.6, 20), (-2, 15), (-3.4, 15.4), (-3.4, 20), (-3.4, 27), (-6, 31), (-4.6, 36)], 3)
    P([(-5.4, 38), (-3, 38), (-3, 33), (-4.4, 31.4)], 4)
    for pts in (
        ((5, 36), (7, 31), (6, 28)),
        ((10.6, 33), (13, 30)),
        ((8, 25), (10, 22)),
        ((3, 25), (3, 20.6), (4.6, 17)),
        ((-1, 31.6), (-2, 28)),
        ((1.6, 14), (0.6, 10)),
        ((7, 16), (7.6, 12)),
    ):
        s.line([(x + a * k, y - b * k) for a, b in pts])


def goat(size, shape, foot, locks, k=1.0, t=0, red=None):
    s = Sheet(*size, "fur", rough=0.6, seed=3)
    hoof(s, *foot, k, t)
    shin(s, *foot, k, t)
    s.plane(shape, 1, only=False)
    if red:
        for pts, tt in red:
            s.plane(pts, max(0, tt + t), "demon")
    for l in locks:
        clump(s, *l[:5], max(0, l[5] + t))
    return outlined(s.image())


def near_leg(size):
    shape = [
        (106, 146),
        (109, 139),
        (115, 135),
        (123, 135),
        (130, 140),
        (134, 149),
        (134, 160),
        (136, 167),
        (131, 166),
        (129, 172),
        (125, 168),
        (121, 176),
        (118, 170),
        (113, 174),
        (112, 167),
        (106, 169),
        (107, 162),
        (103, 161),
        (105, 154),
    ]
    top = [
        (131, 158, 14, 6, 3, 0),
        (126, 161, 15, 6, 1, 1),
        (119, 161, 16, 6, 0, 1),
        (112, 159, 14, 6, -1, 2),
        (107, 155, 11, 5, -3, 2),
        (131, 150, 13, 6, 2, 1),
        (125, 152, 14, 7, 1, 1),
        (118, 151, 15, 7, -1, 2),
        (111, 149, 14, 6, -2, 3),
        (107, 147, 9, 4, -2, 3),
        (129, 145, 9, 5, 2, 1),
        (124, 145, 11, 6, 1, 2),
        (117, 141, 14, 6, -1, 3),
        (111, 144.6, 8, 4, -2, 3),
        (121, 142, 8, 3, 1, 3),
        (113.4, 141, 8, 3, -1, 4),
        (132, 143, 8, 4, 1, 1),
    ]
    red = [
        ([(105, 150), (108, 138), (115, 134), (124, 134), (131, 139), (135, 152), (128, 152), (120, 150), (112, 151)], 1),
        ([(108, 147), (110.6, 140), (115, 136.4), (119, 137), (117, 146), (112, 149)], 2),
        ([(110, 144), (112, 139.6), (115, 137.4), (116, 139), (113.4, 145)], 3),
        ([(121, 137), (126, 138.4), (128, 144), (123, 145)], 2),
    ]
    im = goat(size, shape, (127, 209), top, 1.12, 0, red)
    return im


def far_leg(size):
    shape = [
        (70, 146),
        (74, 139),
        (80, 136),
        (88, 138),
        (91, 148),
        (89, 160),
        (86, 170),
        (83, 165),
        (79, 173),
        (76, 167),
        (71, 172),
        (71, 165),
        (66, 166),
        (68, 158),
        (66, 152),
    ]
    top = [
        (87, 157, 13, 6, 0, 0),
        (80, 158, 15, 6, -1, 1),
        (73, 157, 14, 6, -2, 2),
        (69, 154, 10, 4, -2, 2),
        (86, 149, 12, 6, 1, 0),
        (79, 149, 14, 7, -1, 2),
        (72, 148, 13, 5, -2, 3),
        (84, 144.6, 9, 5, 0, 1),
        (77.4, 142, 12, 5, -1, 3),
        (81, 141, 8, 3, 0, 2),
        (73, 145, 7, 3, -1, 4),
    ]
    red = [
        ([(69, 150), (73, 140), (80, 135), (89, 137), (92, 150), (84, 150), (76, 149)], 1),
        ([(73, 146), (75.6, 140.6), (80, 137.4), (83, 139), (80, 147)], 2),
        ([(75, 144), (77, 140.6), (80, 138.4), (80, 141), (77.6, 145.4)], 3),
    ]
    return goat(size, shape, (80, 203.5), top, 0.92, 0, red)


# --- Trunk and near arm ---------------------------------------------------------------------------------------------------


def trunk(size, move=(0, 0)):
    """Few big planes and one light; lines only where one thing lies over another."""
    s = Sheet(*size, "demon", rough=0.6, seed=11)
    D = lambda pts: [(x + move[0] * min(1, max(0, (141 - y) / 30)), y + move[1] * min(1, max(0, (141 - y) / 30))) for x, y in pts]
    A = lambda pts, t, m=None, **k: s.plane(D(pts), t, m, **k)
    L = lambda pts, t="ink", m=None: s.line(D(pts), t, m)
    for x, y, h in ((112, 82, 12), (122, 84, 14)):
        s.plane(
            D([(x - 3, y + 2), (x + 3.4, y + 2), (x + 2.4, y - h * 0.5), (x + 3.6, y - h), (x - 1.4, y - h * 0.45)]),
            2,
            "bone",
            only=False,
            rough=False,
        )
        s.plane(D([(x - 2.4, y), (x, y), (x + 1, y - h * 0.5), (x + 3, y - h + 1), (x - 0.8, y - h * 0.45)]), 4, "bone", rough=False)
    A(
        [
            (88, 92),
            (101, 85),
            (109, 78.6),
            (117, 79),
            (126, 86),
            (132, 98),
            (131, 112),
            (128, 123),
            (129, 142),
            (118, 148),
            (84, 148),
            (79, 139),
            (80, 126),
            (80, 112),
        ],
        1,
        only=False,
    )
    # the neck and its yoke, one mass running up into the hump
    A([(102, 91), (109, 80), (116, 80.4), (122, 87), (116, 95), (107, 99)], 2)
    A([(105, 89), (110, 81), (115, 81.4), (117, 85), (111, 91)], 3)
    A([(108, 86), (111, 82), (114, 82.6), (111, 87)], 4)
    L([(114.6, 84), (112, 90), (108, 95)], 1)
    L([(119, 86), (116, 92)])
    # everything under the breast is in its shadow
    A([(82, 118), (97, 117), (110, 121), (121, 112), (132, 106), (130, 118), (127, 126), (129, 142), (108, 145), (106, 132), (98, 124), (84, 124)], 0)
    # the breast, a slab, its strands only hinted at
    A([(95, 99), (104, 93.6), (112, 96), (120, 104), (122, 111), (113, 118), (102, 119.4), (95, 115)], 2)
    A([(96, 101), (104, 95), (111, 97.6), (117.6, 104), (112, 109), (103, 110.6), (97, 109)], 3)
    A([(98, 101), (104, 96), (109, 98.4), (106, 102), (100, 104)], 4)
    s.dots(D([(102, 98), (103, 98), (104, 97)]), 5)
    L([(107, 103), (113, 106.4)], 2)
    L([(101, 107), (108, 108.4)], 2)
    L([(109, 112), (116, 110)], 1)
    L([(95.6, 117.6), (103, 121), (112, 119.4), (119, 114.6)])
    # an old wound across it, healed pale
    L([(100, 113), (104, 108), (109, 104.6)], 0)
    L([(101, 113.4), (105, 108.8), (110, 105.2)], 5)
    L([(102.4, 108), (106, 111)], 0)
    # belly: heavy and bent over, two soft folds and no more
    A([(83, 122), (92, 121.6), (101, 125), (105, 132), (104, 142), (86, 144), (82, 134)], 1)
    A([(84, 123.6), (91, 123), (98, 126), (101, 132), (97, 138), (88, 140), (84, 133)], 2)
    A([(85, 125), (90, 124.4), (95, 127.4), (94, 131), (88, 132)], 3)
    A([(86, 135), (92, 134), (96, 135.6), (92, 138.6), (87, 138)], 3)
    A([(86, 126), (89, 125.4), (90, 128), (87, 129)], 4)
    L([(84, 132.6), (90, 133.4), (97, 131.6), (102, 132)], 0)
    L([(98, 124.6), (99.4, 129)], 0)
    L([(97.6, 134), (98, 138)], 0)
    # ribs show at his side, each fainter than the last
    for i, (x, y) in enumerate(((109, 123), (110.6, 128.4), (110.4, 133.6))):
        A([(x, y), (x + 9 - i * 2, y - 4.4), (x + 8 - i * 2, y - 1.4), (x + 1, y + 2.4)], 2 if i < 2 else 1)
    A([(110, 124), (116, 121), (113, 124)], 3)
    s.grit(0.55)
    # fur comes up over the hips to meet him
    for x, y, l, t in ((82, 139, 8, 2), (86, 141, 7, 3), (108, 141, 7, 2), (113, 138, 9, 2), (118, 136, 10, 1), (123, 137, 9, 1), (127, 138, 8, 1)):
        clump(s, *D([(x, y)])[0], l, 5, 1, t)
    return outlined(s.image())


def belt(size):
    s = Sheet(*size, "leather", rough=0.45, seed=4)
    A = lambda pts, t, m=None, **k: s.plane(pts, t, m, **k)
    L = lambda pts, t="ink", m=None: s.line(pts, t, m)
    A(
        [(84, 146), (107, 146), (110, 160), (107, 170), (109, 177), (103, 173), (99, 184), (95, 176), (90, 180), (88, 171), (84, 174), (83, 160)],
        1,
        only=False,
    )
    A([(86, 148), (92, 148), (93, 160), (90.6, 172), (87, 169), (86, 158)], 2)
    A([(87, 149), (90, 149), (90, 162), (88, 167)], 3)
    A([(94, 149), (99, 148), (101, 166), (98.6, 181), (95.4, 173)], 2)
    A([(95, 150), (97.6, 150), (98.6, 165), (97, 174)], 3)
    A([(102, 148), (106, 148), (107, 160), (104, 170), (102.6, 162)], 2)
    L([(92.4, 149), (93.4, 161), (91, 176)])
    L([(100.4, 149), (102, 163), (101, 174)])
    s.shade([(83, 146), (109, 146), (109, 152), (83, 153)], -1)
    A([(84, 170), (90, 171), (89, 174)], 0)
    L([(89, 163), (90.6, 164)], 0)
    s.dots([(97, 160), (104, 158)], 0)
    A([(78, 140), (95, 144), (112, 143), (129, 138), (131, 143), (113, 149.6), (95, 150), (78, 146)], 1, only=False)
    A([(79, 141), (95, 145), (112, 144.4), (129, 139.4), (129, 141), (112, 146.4), (95, 147), (79, 143)], 3)
    L([(79, 146), (95, 149.6), (113, 149), (130, 143.6)], 0)
    for x, y in ((83, 144), (88, 145.6), (105, 147), (112, 146.4), (118, 144.6), (124, 142.6)):
        s.plane([(x - 1, y - 1), (x + 1.4, y - 1), (x + 1.4, y + 1.4), (x - 1, y + 1.4)], 2, "old_gold", rough=False)
        s.dots([(x, y)], 5, "old_gold")
    b = Sheet(*size, "bone", rough=0.3)
    B = lambda pts, t, **k: b.plane(pts, t, **k)  # a man's skull for a buckle
    B([(90, 141), (94, 137.6), (99, 138), (102, 142), (101, 147), (99.4, 149), (99, 153.4), (92.6, 153.4), (92, 149), (90, 146)], 2, only=False)
    B([(91, 141.6), (94, 138.6), (98, 139), (98.6, 142), (94, 144), (91, 145)], 4)
    B([(92.6, 140.6), (95, 139), (96.4, 140.4), (94, 142)], 5)
    B([(91, 144.6), (94.4, 144.4), (94, 147.6), (91.6, 147.4)], "ink", rough=False)
    B([(96.6, 144.4), (100, 144.6), (99.6, 147.4), (97, 147.6)], "ink", rough=False)
    B([(95, 148), (96.4, 148), (96, 150)], "ink", rough=False)
    b.line([(93, 151.6), (99, 151.6)])
    b.dots([(94, 152), (96, 152), (98, 152)], 0)
    b.shade([(96, 136), (104, 140), (103, 155), (96, 155)], -1)
    b.shade([(89, 146), (103, 147), (100, 155), (92, 155)], -1)
    b.line([(97, 138), (96, 141), (97.6, 143)], 1)  # old, and cracked
    im = outlined(s.image())
    im.alpha_composite(outlined(b.image()))
    return im


def near_arm(size, move=(0, 0)):
    s = Sheet(*size, "demon", rough=0.6, seed=21)
    D = lambda pts: [(x + move[0], y + move[1]) for x, y in pts]
    A = lambda pts, t, m=None, **k: s.plane(D(pts), t, m, **k)
    L = lambda pts, t="ink", m=None: s.line(D(pts), t, m)
    A(
        [
            (111, 101),
            (113, 91),
            (119, 84.4),
            (128, 83),
            (136, 87),
            (142, 95),
            (149, 99.6),
            (156, 105),
            (161, 111),
            (159, 121),
            (150, 123),
            (142, 121),
            (142, 114),
            (135, 112.6),
            (127, 116.6),
            (118, 114),
        ],
        1,
        only=False,
    )
    # one great shoulder: light on top, a hard edge of shadow under it
    A([(112, 101), (114, 91.6), (120, 85.4), (128, 84), (135, 88.4), (139, 96), (134, 104), (124, 108), (116, 107)], 2)
    A([(113.6, 99), (116, 91.6), (121, 86.4), (128, 85), (133, 89.4), (133, 96), (126, 99.6), (118, 102.6)], 3)
    A([(116, 95), (118, 90.4), (122, 87), (128, 86.4), (130, 90), (125, 93), (119, 97)], 4)
    A([(119, 91.6), (122, 88), (126, 87.6), (124, 90.4)], 5)
    A([(117, 110), (125, 109), (134, 104.6), (139, 98), (143, 102), (141, 110), (134, 112), (127, 115.6)], 0)
    # its three heads part as they run down to the arm
    A([(126.6, 85), (129.6, 87), (131, 95), (130, 104), (127, 108), (127, 97)], 1)
    A([(128, 86), (130, 88), (131.4, 95), (130.4, 99)], 2)
    L([(127.6, 88), (128, 97), (126, 107)], 1)
    L([(127.4, 99), (126, 107)])
    A([(116, 99), (119, 97), (121, 105), (119, 108)], 2)
    L([(118.6, 95), (121, 102), (122, 108)], 1)
    A([(132, 90), (136, 93), (135.6, 98), (133, 101)], 3)
    A([(133, 91.6), (135, 93.6), (134, 96)], 4)
    L([(122, 86.6), (123.4, 92)], 3)
    L([(126, 99), (126.6, 104), (124.6, 109)], 1)
    L([(131, 97), (132.6, 102)], 1)
    L([(119, 103), (121, 108)], 1)
    L([(128.6, 86), (130.6, 90)], 3)
    # upper arm, out of that shadow
    A([(140, 97), (147, 100.4), (154, 105.6), (150, 109.4), (143, 109), (139, 104)], 2)
    A([(141.6, 98.6), (147, 101.4), (151.4, 105), (146, 105.6), (142, 103)], 3)
    A([(143.6, 100.4), (147, 102), (148, 104), (145, 103.6)], 4)
    L([(141, 110), (146, 110.6), (151, 108)])
    A([(143, 110), (149, 110.6), (146, 113), (143, 113)], 0)
    # forearm: swells below the elbow and goes into iron
    A([(143, 119), (144.6, 113), (150, 108.6), (157, 109), (157, 117), (150, 121)], 2)
    A([(144.4, 118), (146, 113.6), (150, 110.4), (153, 111.4), (151, 117), (147, 120)], 3)
    A([(146.4, 116), (148, 112.8), (150.4, 111.8), (149.4, 115.4)], 4)
    A([(156, 108), (161, 111.4), (159, 121), (154, 121)], 0)
    L([(153.6, 111), (153, 117)], 1)
    # his hand hangs open
    A([(151, 143), (166, 140), (171, 146), (171, 153), (163, 158), (154, 157), (149, 150)], 1, only=False)
    A([(151, 145), (156, 142.6), (163, 141.6), (164, 149), (157, 152), (151, 150.6)], 2)
    A([(152, 146), (157, 143.6), (159, 146), (155, 149.6)], 3)
    A([(165, 142), (170, 146.6), (170, 153), (165, 154)], 0)
    L([(158.4, 144), (158, 151)], 1)
    L([(163.6, 143.6), (164.6, 150)], 0)
    s.grit(0.55, seed=3)
    G = lambda pts: D(pts)
    digit(s, G([(168, 151), (171.6, 159), (170, 165)]), 2.9, -1, 1, G([(168.4, 169.6), (165.6, 173)]))
    digit(s, G([(162.6, 153.6), (165, 163), (162.4, 169)]), 3.1, -1, 2, G([(160.6, 174), (157.4, 177.6)]))
    digit(s, G([(156, 153.6), (156.6, 163.6), (153.4, 169)]), 3.1, -1, 2, G([(151.6, 174), (148.4, 177.4)]))
    digit(s, G([(152, 148), (146, 154), (143.6, 160.4)]), 2.9, -1, 2, G([(141.4, 165), (138.4, 168)]))
    # the bracer over both
    I = lambda pts, t, m="dark_iron", **k: A(pts, t, m, **k)
    I([(141, 119), (150, 121), (160, 117.6), (163.6, 126), (167.6, 138), (160, 142.6), (151, 144), (147, 133)], 1, only=False)
    I([(142.6, 121), (149, 122.6), (153, 129), (155, 141), (151.6, 142), (148, 133)], 3)
    I([(143.6, 122), (147.4, 123), (150, 129), (149, 132)], 4)
    I([(150, 122.6), (156, 121), (159, 129), (161, 140), (156, 141), (154, 131)], 2)
    I([(158, 120), (161, 120), (166, 137), (162, 139)], 0)
    L([(144.4, 127.6), (151, 129), (162, 125)])
    L([(147.6, 135.6), (154, 136.6), (165, 132.4)])
    s.dots(D([(147, 125), (155, 124), (151, 133), (159, 131), (155, 139)]), 4, "iron")
    s.dots(D([(147, 126), (155, 125), (151, 134), (159, 132), (155, 140)]), "ink")
    for a, c, b in (((141, 118.6), (151, 122.6), (161.4, 116.6)), ((150, 143.6), (159, 144), (168, 137.6))):
        q = bow(*D([a, c, b]), 11)
        s.plane(P(q - [0, 1.5]) + P(q + [0, 1.4])[::-1], 2, "old_gold", only=False, rough=False)
        s.line(P(q - [0, 0.8])[:7], 4, "old_gold")
        s.line(P(q + [0, 1.6]))
    im = outlined(s.image())
    b = Sheet(*size, "bone", rough=0.2)
    for x, y in ((160.6, 123.6), (163.6, 132.6)):
        b.plane(D([(x - 1, y - 3), (x + 1.4, y + 3.4), (x + 6.4, y - 2), (x + 8, y - 9.6), (x + 3.4, y - 5)]), 2, only=False, rough=False)
        b.plane(D([(x, y - 2.4), (x + 3.6, y - 3.4), (x + 7, y - 8), (x + 4, y - 1.6), (x + 1.4, y + 1)]), 4, rough=False)
    out = outlined(b.image())
    out.alpha_composite(im)
    return out


# --- The hand that holds the fire -----------------------------------------------------------------------------------------


def fire(size, at, t=0, h=32):
    """A flame that stands on nothing: tongues that lean and split, dark orange outside and pale in its heart."""
    s = Sheet(*size, "ember", rough=0.4)
    x, y = at
    a = math.sin(t * 4 * math.pi)
    b = math.sin(t * 4 * math.pi + 1.7)
    c = math.sin(t * 4 * math.pi + 3.4)
    A = lambda pts, tone, k=1, only=True: s.plane(smooth([(x + u * k, y + v * k) for u, v in pts], 3), tone, rough=k > 0.7, only=only)
    H = h + 3 * b
    A(
        [
            (0, 4),
            (-6, 1),
            (-8, -6),
            (-6.4, -12),
            (-7.6 + a, -19 - c),
            (-4, -13.4),
            (-2.6, -20),
            (-1.4 + a, -H * 0.82),
            (1.6 + 1.6 * a, -H),
            (1.4 + a, -H * 0.74),
            (4, -17),
            (5.4, -14),
            (7.4 - a, -22 + b),
            (8, -13),
            (8.4, -5),
            (6, 1.4),
        ],
        1,
        only=False,
    )
    A(
        [
            (0, 3),
            (-5, 0),
            (-6.4, -6),
            (-4, -11),
            (-3, -16),
            (-0.8 + a, -H * 0.72),
            (1 + a, -H * 0.84),
            (1.4, -H * 0.55),
            (4, -12),
            (5.6 - a * 0.5, -16),
            (6.6, -6),
            (4.6, 1),
        ],
        2,
    )
    A([(0, 2), (-3.8, -1), (-4.6, -6), (-2, -11), (-0.4 + a * 0.6, -H * 0.6), (1.6, -13), (4, -8.4), (4.4, -3), (3, 0.8)], 3)
    A([(0, 1), (-2.4, -1.4), (-2.6, -5), (-0.6, -9.4), (0.6, -13 + b), (2.2, -7), (2.4, -2)], 5)
    return outlined(s.image())


def far_arm(size, move=(0, 0), hand=(0, 0)):
    """The arm under it: down from behind his jaw to the elbow, and up again in its bracer."""
    s = Sheet(*size, "demon", rough=0.4)
    u, h = move, hand
    U = lambda pts: [(x + u[0], y + u[1]) for x, y in pts]

    def F(pts):  # The elbow goes with his body, the wrist with the hand.
        out = []
        for x, y in pts:
            k = min(1, max(0, (66 - x) / 30))
            out.append((x + u[0] * (1 - k) + h[0] * k, y + u[1] * (1 - k) + h[1] * k))
        return out

    # upper arm
    s.plane(U([(70, 96), (88, 96), (90, 112), (86, 126), (80, 138), (72, 146), (63, 147), (58, 141), (61, 131), (66, 118)]), 1, only=False)
    s.plane(U([(67, 120), (72, 112), (78, 112), (77, 124), (72, 134), (65, 139), (62, 136)]), 2)
    s.plane(U([(67.6, 121), (72, 114), (74, 116), (72, 126), (66, 134), (64, 133)]), 3)
    s.line(U([(78.6, 112), (78, 124), (73, 135)]))
    s.line(U([(84, 112), (82, 126), (76, 138)]), 0)
    s.plane(U([(66, 140), (73, 137), (74, 141), (69, 145), (64, 145)]), 2)
    s.line(U([(62, 141), (67, 139), (73, 136)]))
    # forearm: a big muscle at the elbow
    s.plane(
        F([(33, 109), (41, 108), (50, 113), (60, 121), (68, 130), (71, 139), (67, 147), (59, 147.6), (50, 141), (41, 132), (34, 125)]), 1, only=False
    )
    s.plane(F([(50, 114), (59, 121), (66, 129), (68, 137), (62, 138), (54, 130), (49, 122)]), 2)
    s.plane(F([(51, 115), (58, 121), (64, 128), (65, 133), (58, 129), (52, 122)]), 3)
    s.plane(F([(53, 117), (58, 121.4), (61.6, 126), (57, 125)]), 4)
    s.line(F([(49, 124), (56, 133), (64, 141)]))
    s.line(F([(52, 133), (58, 139), (63, 143)]), 0)
    s.plane(F([(56, 137), (62, 141), (65, 145), (58, 144)]), 2)
    s.grit(0.55, seed=5)
    # the bracer
    I = lambda pts, t, m="dark_iron", **k: s.plane(F(pts), t, m, **k)
    I([(33, 109), (41, 107.6), (51, 113.6), (54, 121), (51, 132), (46, 137), (40, 131.6), (33.4, 125)], 1, only=False)
    I([(36, 110.6), (41, 109.4), (49.6, 114.6), (51, 119), (43, 116.6), (36, 115)], 3)
    I([(37, 111), (41, 110), (47, 113.6), (44, 114.6), (38, 113)], 4)
    I([(36, 115), (43, 116.6), (51, 119), (50, 125), (42, 122), (35.4, 119)], 2)
    I([(41, 130), (50, 128), (49, 133), (46, 136)], 0)
    s.line(F([(35.4, 119.4), (42, 122.4), (50, 125.4)]))
    s.line(F([(42, 109), (43.6, 117), (42, 131)]))
    s.dots(F([(39, 113), (46, 116), (39, 121), (46, 124), (45, 130)]), 4, "iron")
    s.dots(F([(39, 114), (46, 117), (39, 122), (46, 125), (45, 131)]), "ink")
    for a, b in (((50, 111.6), (47.4, 138)), ((35, 107.8), (34, 126.6))):
        c = ((55.6 if a[0] > 40 else 38), 123 if a[0] > 40 else 117)
        q = bow(a, c, b, 9)
        s.plane(F(P(q - [1.2, 0]) + P(q + [1.4, 0])[::-1]), 2, "old_gold", only=False, rough=False)
        s.line(F(P(q - [0.6, 0])[:5]), 4, "old_gold")
        s.line(F(P(q + [1.6, 0])), "ink")
    im = outlined(s.image())
    b = Sheet(*size, "bone", rough=0.2)
    for x, y in ((40, 129), (46, 135)):
        b.plane(F([(x - 2.6, y - 2), (x + 2.6, y + 1.6), (x - 2.6, y + 8.4)]), 2, only=False, rough=False)
        b.plane(F([(x - 2.2, y - 1.6), (x, y), (x - 2.4, y + 7)]), 4, rough=False)
    out = outlined(b.image())
    out.alpha_composite(im)
    return out


def fire_hand(size, at=(0, 0), t=0):
    """His raised hand, palm up, the claws closing round the fire that floats in it."""
    X, Y = at
    g = lambda pts: [(a + X, b + Y) for a, b in pts]
    back = Sheet(*size, "demon", rough=0.3)
    digit(back, g([(22, 114), (15.4, 107), (15.6, 99.4)]), 2.9, 1, 1, g([(17, 94), (21, 90)]))
    s = Sheet(*size, "demon", rough=0.35)
    M = lambda pts, tone, m=None, **k: s.plane(g(pts), tone, m, **k)
    M([(38, 110), (39, 118), (35, 123.6), (28, 125), (21, 123.4), (16, 119), (17, 113), (23, 111.6), (31, 111.6)], 1, only=False)
    M([(36, 116), (35, 122), (28, 124), (21, 122), (17.6, 118), (24, 119.4), (31, 119)], 0)
    M([(18, 114), (24, 112.6), (31, 112.4), (35, 110.6), (36, 114), (30, 117.4), (23, 117.6), (18, 116.6)], 2)
    M([(21, 113), (28, 112.6), (27, 115), (22, 115.4)], 4)
    s.line(g([(33, 113), (29, 117), (28, 123)]))
    s.line(g([(24, 118), (23, 122.6)]))
    digit(s, g([(19, 115), (9.6, 112), (8, 102.6)]), 3.1, 1, 2, g([(8.6, 97), (13, 92)]))
    digit(s, g([(20, 120.4), (8, 119.6), (2.8, 110)]), 3.3, 1, 2, g([(2.2, 104), (6, 98.6)]))
    digit(s, g([(31.6, 118.6), (39.4, 109.6), (37, 101.6)]), 3.5, -1, 2, g([(35.4, 96), (30.6, 92)]))
    im = outlined(back.image())
    f = fire(size, (23 + X, 105 + Y), t)
    im.alpha_composite(f)
    im.alpha_composite(outlined(s.image()))
    return im


# --- His head -------------------------------------------------------------------------------------------------------------

ROOM = 6  # Over his brow, for the spikes.


def head(gape=0, glow=True):
    """A beast in profile, facing left: a shelf of a brow over a sunken eye, a short wrinkled snout, two long fangs."""
    s = Sheet(56, 58, "demon", rough=0.45)
    g = gape
    near = lambda x: x if x > 21 else 21 - (21 - x) * 0.74  # a short muzzle
    M = lambda pts: [(near(x), y + ROOM) for x, y in pts]
    P = lambda pts, t, m=None, **k: s.plane(M(pts), t, m, **k)
    L = lambda pts, t="ink", m=None, **k: s.line(M(pts), t, m, **k)
    # lower jaw: lean, hooked at the chin
    P(
        [
            (31, 27),
            (26, 33 + g * 0.4),
            (17, 36 + g * 0.9),
            (9, 34.6 + g),
            (3.6, 33 + g),
            (2.4, 36 + g),
            (6, 39.6 + g),
            (15, 41 + g),
            (25, 40.4 + g * 0.5),
            (35, 37),
            (42, 30),
            (41, 22),
        ],
        1,
        only=False,
    )
    P([(4, 35 + g), (9, 36.6 + g), (17, 38 + g * 0.9), (27, 35 + g * 0.4), (33, 33), (27, 38 + g * 0.4), (16, 39.6 + g), (7, 38.6 + g)], 2)
    P([(4, 34.4 + g), (8.6, 36 + g), (13, 37 + g), (8, 37.4 + g)], 4)
    P([(35, 12), (45, 6), (53, 3), (47, 11), (41, 18)], 1, only=False)
    P([(38, 13.4), (48, 6.4), (43, 12.6), (40, 16)], 2)
    P(
        [
            (44, 22),
            (40, 11),
            (32, 5.6),
            (24, 4.4),
            (17, 7),
            (14, 11.4),
            (11, 15.6),
            (4, 17),
            (0.6, 20),
            (0.4, 25),
            (3, 27.6),
            (9, 27),
            (15, 28.6),
            (22, 30),
            (29, 33),
            (38, 32),
            (43, 28),
        ],
        1,
        only=False,
    )
    P([(39, 12), (44, 21), (43, 28), (38, 32), (36, 25)], 0)
    # the throat, black
    P(
        [(3, 27.6), (9, 27.4), (15, 29), (22, 30.6), (29, 33), (25, 34.6 + g * 0.4), (16, 37 + g * 0.9), (9, 35.4 + g), (3.4, 33.4 + g)],
        "ink",
        rough=False,
        only=False,
    )
    P([(14, 35 + g * 0.9), (20, 34 + g * 0.7), (26, 33.6 + g * 0.3), (21, 35.6 + g * 0.7), (15, 36.8 + g * 0.9)], 2, "blood", rough=False)
    # snout: lit along the top, everything under it dark, folded by the snarl
    P([(13, 13), (17, 17), (20, 24), (20, 28), (11, 26.4), (2.4, 26.6), (1.4, 21.6), (4.4, 18.4), (10.4, 17)], 1)
    P([(13.6, 14), (16, 17), (9.6, 19.4), (3, 21), (3.6, 18.4), (10.6, 16.4)], 3)
    P([(13.4, 14.6), (14.4, 16.2), (8.6, 18.4), (4, 19.2), (5.4, 18), (10.6, 16.8)], 4)
    P([(6, 18), (11, 16.8), (9, 18)], 5)
    P([(9, 21), (11, 20), (12, 25), (10, 25.6)], 2)
    P([(13, 19.6), (14.6, 18.6), (16.4, 25.4), (14.4, 26)], 2)
    s.dots([(int(near(9.4)), 21 + ROOM), (int(near(13.4)), 20 + ROOM)], 4)
    L([(7.6, 20.8), (8.2, 25.6)])
    L([(12, 19.2), (13, 26)])
    L([(15.6, 18), (17.6, 27)])
    P([(1.6, 22), (6.4, 20.8), (6, 24), (2.6, 24.4)], "ink", rough=False)
    L([(2.4, 24.8), (5.4, 24.6)], 3)
    L([(1.4, 26.6), (5, 25.8), (9, 26.4), (15, 27.8), (22, 29.2), (29.6, 32.2)], 3)
    L([(2, 26.2), (5, 25.4)], 4)
    # the socket, and a small eye deep in it
    P([(14, 15.4), (18, 13), (27, 11), (34, 14.4), (31.6, 19.6), (26, 21), (20, 20.6), (16, 18.4)], "ink", rough=False)
    P([(20.4, 17.6), (23, 16.2), (26, 16.6), (25, 18.4), (22, 18.8)], 3, "ember", rough=False)
    s.dots([(22, 17 + ROOM), (23, 17 + ROOM)], 5, "ember")
    s.dots([(24, 16 + ROOM), (24, 17 + ROOM)], 4, "ember")
    L([(20, 20.6), (26, 20.4)], 2)
    # the brow overhangs it
    P([(12, 14.6), (15, 9.4), (22, 6), (31, 7.8), (38, 13), (34.6, 16.4), (27, 13.6), (20, 15.6), (15, 17)], 2)
    P([(13, 13.4), (16, 9.4), (23, 6.8), (30.6, 8.6), (27, 10.6), (20, 12.6), (15, 15.4)], 3)
    P([(15, 11.6), (18, 8.8), (23, 7.4), (27, 8), (22, 9.8), (17, 12.4)], 4)
    P([(18, 9.4), (22, 8), (24, 8), (19, 10.2)], 5)
    L([(20, 8), (21.6, 12.6)])
    L([(26, 8), (27.4, 13)])
    L([(31, 9.6), (32, 14)])
    # cheekbone, jaw muscle
    P([(21, 24.6), (27, 21.8), (35, 17.6), (35.4, 21), (30, 25), (24, 28)], 2)
    P([(23.6, 24), (29, 21.4), (34.6, 18.2), (31, 22), (26, 25)], 4)
    L([(20.6, 22.4), (23, 28), (29, 30.6)])
    P([(33, 24), (38, 19.6), (40, 23), (38, 28), (33, 31)], 2)
    P([(33.6, 24.4), (37, 21), (37, 23.4), (35, 26.4)], 3)
    L([(31, 27), (34, 33), (31, 37)])
    L([(36.6, 25), (38, 31)])
    # teeth: no two alike
    T = lambda pts, t=3: P(pts, t, "tooth", rough=False, only=False)
    for x, y, w, l, b in (
        (3.6, 27, 1.9, 9.4, -0.6),
        (8.0, 27.4, 1.0, 2.6, 0),
        (13.6, 28.2, 1.7, 6.6, -0.8),
        (17.6, 29.2, 1.0, 2.2, 0),
        (21.4, 30.2, 1.2, 3.4, 0),
    ):
        T([(x - w, y), (x + w, y), (x + b + 0.5, y + l), (x + b - 0.4, y + l)])
    for x, y, w, l in ((7.4, 35.6 + g, 1.7, 6.2), (11.6, 36.6 + g, 1.0, 2.2), (18.4, 36.8 + g * 0.8, 1.4, 3.6)):
        T([(x - w, y), (x + w, y), (x + 0.5, y - l), (x - 0.3, y - l)], 2)
    L([(3, 27.6), (2.8, 32)], 4, "tooth")
    L([(13, 28.6), (12.8, 31)], 4, "tooth")
    L([(6.8, 34 + g), (7, 31 + g)], 4, "tooth")
    B = lambda pts: P(pts, 2, "bone", rough=False, only=False)
    B([(18, 7.4), (22.6, 6), (16.4, -0.4)])
    B([(25, 6), (30, 7.2), (26, -2.4)])
    L([(18.4, 6.4), (17, 2)], 4, "bone")
    L([(26, 5.4), (26.2, 1)], 4, "bone")
    B([(4, 38 + g), (9.6, 40 + g), (3, 46 + g)])
    B([(26, 40 + g * 0.4), (31, 38.6 + g * 0.2), (31, 45.4)])
    B([(36, 36.6), (40, 32.6), (45.6, 38)])
    L([(6, 39 + g), (4.4, 43 + g)], 4, "bone")
    L([(27, 23), (29.6, 28)], 5)
    s.dots([(35, 10 + ROOM), (37, 13 + ROOM), (30, 25 + ROOM), (19, 39 + ROOM + g), (24, 38 + ROOM), (36, 22 + ROOM), (12, 8 + ROOM)], "ink")
    s.dots([(38, 30 + ROOM), (33, 36 + ROOM), (40, 24 + ROOM)], 2)
    return s.image()


def great_horn(size, at, far=False):
    """In the picture's own plane, from a point on it."""
    q = Piece(size, flesh=0.6, facets=3.0, spot=(size[0] / 2, size[1] / 2, 1), nicks=False, fall=0)
    k = 0.9 if far else 1
    pts = [(at[0] + x * k, at[1] + y * k, z) for x, y, z in ((0, 3, 0), (9, -5, 0), (16, -17, 1), (14, -31, 3), (3, -41, 5), (-12, -44, 7))]
    th = [5.6 * k, 6.0 * k, 5.6 * k, 4.5 * k, 2.8 * k, 0.4]
    horn = tube(pts, th, steps=6)
    horn.own = lambda p: p  # Its shades lie across the curve, not along it.
    q.add(horn, "bone", tone=-0.08 if far else 0.1)
    lin = along(pts, 6)
    n = len(lin)
    for i in (2, 4, 8, 11, 17):
        d = lin[i + 1] - lin[i - 1]
        d /= np.linalg.norm(d)
        q.add(hoop(lin[i], d, np.interp(i / (n - 1), np.linspace(0, 1, 6), th) + 0.05, 0.75), "bone", tone=-0.3, seam=False)
    return q.draw()


def crowned(im, x, y, **k):
    """Head and horns onto a picture; (x, y): where the back of his skull goes."""
    h = outlined(head(**k))
    ox, oy = x - 30, y - 20 - ROOM
    im.alpha_composite(great_horn(im.size, (ox + 14, oy + ROOM + 11), True))
    im.alpha_composite(h, (ox, oy))
    im.alpha_composite(great_horn(im.size, (ox + 35, oy + ROOM + 8)))
    return im


# --- All of him -----------------------------------------------------------------------------------------------------------


def lit(im, at, reach=62, tones=((255, 176, 72), (228, 98, 30))):
    """The fire's own light: a broken line of it on every edge that faces the flame."""
    a = np.array(im)
    out = a.copy()
    h, w = a.shape[:2]
    dark = (a[..., :3].astype(int).sum(-1) < 75) | (a[..., 3] == 0)
    ramp = np.array([[0x3E, 0x0F, 0x1C], [0x70, 0x1A, 0x23], [0xA6, 0x30, 0x2A], [0xDA, 0x65, 0x36]])
    red = (np.abs(a[..., None, :3].astype(int) - ramp).sum(-1).min(-1) < 6) & ~dark
    for y, x in np.argwhere(red):
        d = np.array([at[0] - x, at[1] - y], float)
        L = np.hypot(*d)
        if L > reach or L < 14:
            continue
        i, j = x + int(np.sign(d[0])), y
        b = x + 4 * int(np.sign(d[0]))
        if (
            0 <= i < w
            and dark[j, i]
            and not (0 <= b < w and red[j, b])
            and not (0 <= b < w and red[max(0, j - 2), b])
            and (y // 5 * 7 + x // 9 * 5) % 11 > 1 + 5 * L / reach
        ):
            out[y, x, :3] = tones[0 if L < reach * 0.45 else 1]
    k = (out != a).any(-1)
    K = np.pad(k, 1)
    kin = K[:-2, 1:-1].astype(int) + K[2:, 1:-1] + K[:-2, :-2] + K[2:, 2:] + K[:-2, 2:] + K[2:, :-2]
    lone = k & (kin == 0)
    out[lone] = a[lone]
    return Image.fromarray(out)


def sway(breath):
    """Where the three points that carry his parts have got to in a breath: near shoulder, raised wrist, back of the skull."""
    a, b = np.radians([-6, -13 - 1.6 * breath])  # He leans from the hips.
    lean = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]) @ np.array(
        [[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]]
    )
    eye = Piece(SIZE, yaw=36, pitch=3)
    eye.placed = ((-3.155325393351262, -106.36141758955321), 1.1312449399981717)
    hips = np.array([0, -60, 0])
    return [eye.pixel(*((np.array(p) - hips) @ lean.T + hips)) for p in ((39, -110, 2), (-62, -109, 46), (-3, -110, 29))]


def demon(t=None):
    """Him standing, or at t (0..1) of a breath."""
    turn = (t or 0) * 2 * math.pi
    breath, flap = (0, 0) if t is None else (math.sin(turn), math.sin(turn - 1))
    gape = 3 if t is None else round(3 + 1.4 * math.sin(turn + 0.6))
    (sx, sy), (gx, gy), (x, y) = sway(breath)
    move, at = (sx - 123, sy - 96), (gx - 29, gy - 114)
    im = Image.new("RGBA", SIZE)
    for layer in (
        wing(SIZE, at=move, flap=-4 * flap, **FAR),
        wing(SIZE, at=move, flap=-4.5 * flap, **NEAR),
        far_arm(SIZE, move, at),
        trunk(SIZE, move),
        far_leg(SIZE),
        near_leg(SIZE),
        belt(SIZE),
        near_arm(SIZE, move),
        fire_hand(SIZE, at, t or 0),
    ):
        im.alpha_composite(layer)
    return lit(crowned(im, x, y - 4, gape=gape), (at[0] + 23, at[1] + 88))


def breathing(i):
    return demon(i / 8)


def main(out):
    with ProcessPoolExecutor() as pool:
        frames = list(pool.map(breathing, range(8)))
    shown = []
    for f in frames:
        back = Image.new("RGBA", f.size, (60, 50, 66, 255))
        back.alpha_composite(f)
        shown.append(back.convert("RGB").resize((f.width * 4, f.height * 4), Image.NEAREST))
    shown[0].save(out, save_all=True, append_images=shown[1:], duration=130, loop=0)


if __name__ == "__main__":
    main(sys.argv[1])
