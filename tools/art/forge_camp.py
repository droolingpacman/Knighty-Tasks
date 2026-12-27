"""What the forge draws for the camp: a new tent, and props for round the fire. Samples, none in the game.

Each prop brings its own patch of ground, no two alike: it's what a row of them is told apart by."""

import math

import numpy as np
from PIL import Image

from forge import Piece, archway, ball, both, box, cloth, cone, cracks, drape, fibers, folds, gores, masonry, planks, plate, ring, rock, rod, scales, tube, turned

STANDS = dict(ground=True, kind="props")


def bark(seed=1):
    return fibers(1.6, 0.7, 0.12, seed, 6)


def grain(seed=1, along="y"):
    return fibers(1.3, 0.3, 0.1, seed, 9, along)


def ground(p, w, d, y, seed, earth=0.4, blades=6, x0=0, z0=0):
    """The patch it stands on, no two alike: trodden earth, moss over it, blades of grass at the rim."""
    g = np.random.default_rng(seed)
    p.add(ball(w, 1.5, d).at(x0, y + 0.6, z0), "earth", tone=0.02, skin=cracks(3.2, 0.06, 0.14))
    for i in range(7):
        a = g.uniform(0, 6.28)
        q = g.uniform(0.45, 0.95)
        p.add(
            ball(g.uniform(0.18, 0.36) * w, g.uniform(1.4, 2.2), g.uniform(0.2, 0.4) * d).at(
                x0 + w * q * math.sin(a), y + 0.5, z0 + d * q * math.cos(a)
            ),
            "moss" if g.random() > earth else "earth",
            tone=g.uniform(-0.05, 0.1),
            skin=cracks(2, 0.05, 0.14),
            seam=False,
        )
    for i in range(blades):
        a = g.uniform(-1.9, 1.9)
        x, z = x0 + w * 0.92 * math.sin(a), z0 + d * 0.9 * math.cos(a)
        l = g.uniform(-2.4, 2.4)
        h = g.uniform(3, 6.4)
        p.add(tube([(x, y, z), (x + l * 0.35, y - h * 0.6, z), (x + l, y - h, z)], 0.75, 0.3), "moss", tone=g.uniform(0.1, 0.3), seam=False)


def sewn():
    """The tent, all but its ropes."""
    p = Piece((80, 80), fit=77, yaw=20, pitch=8, ground=True, kind="props", haze=0.05)
    N = 10
    roof = [
        (1.6, -37),
        (2.6, -33.6),
        (4.6, -29),
        (7.8, -24.4),
        (12.4, -20.4),
        (17.6, -17.6),
        (18.6, -16.6),
        (17.6, -16.2),
        (11, -19),
        (6, -23.6),
        (3, -30),
        (0.1, -33),
    ]
    wall = turned([(15.8, -19), (16.2, -10), (17.2, -1), (18.2, 1.6), (0.1, 1.6)])
    inside = turned([(14.8, -20), (15.2, -8), (16.4, 3), (0.1, 3)])
    D = -14  # the door's turn
    door = plate([(-11, 3), (-9.6, -4), (-6, -12.6), (-1.2, -18.6), (1.2, -18.6), (6, -12.6), (9.6, -4), (11, 3)], 30).at(0, 0, 16).turn(y=-D)
    p.add(wall - inside - door, "canvas", skin=both(gores(N, 1.2, 0.03), drape(30, 0.7, 2)), tone=-0.02)
    p.paint(wall.round(1) & box(60, 60, 60).at(0, 0, -30), "canvas", tone=-0.34)
    p.paint(inside.round(0.4) - door, "leather", tone=-0.42)
    p.paint(turned([(20, -1.6), (20, 3), (0.1, 3)]), "leather", tone=-0.02)
    p.add(turned([(15.4, 1.0), (15.4, 1.6), (0.1, 1.6)]), "leather", tone=-0.3)
    p.add(rod((-6, -1.6, -3), (6, -1.6, -5), 2.4), "cloth_blue", tone=-0.24, skin=folds(1.2, "y", 0.5))
    p.add(ring(2.8, 0.55).turn(y=80).at(-2.6, -1.6, -3.6) | ring(2.8, 0.55).turn(y=80).at(2.4, -1.6, -4.4), "leather", tone=-0.05)
    L = (-1.6, -10.4, 10)
    p.add(rod((L[0], -19, L[2]), (L[0], -12, L[2]), 0.35), "dark_iron")
    p.add(ball(1.7, 2.2).at(*L), "ember")
    p.add(turned([(0.4, -3.8), (2, -2.5), (2, -1.8)]).at(*L) | turned([(1.9, 1.7), (1.9, 2.5), (0.1, 2.5)]).at(*L), "dark_iron", tone=0.1)
    p.lamp(L, 19, "ember", 1.25)
    p.add(turned(roof), "canvas", skin=both(gores(N, 1.7, 0.04), drape(26, 0.55, 4)), tone=0.0)
    M = 20
    for i in range(M):
        a = 360 * (i + 0.5) / M
        long = (3.4, 2.6, 3.8, 3, 2.2)[i % 5]
        tab = plate([(-2.8, -1), (2.8, -1), (2.6, long * 0.5), (0.3, long), (-2.5, long * 0.55)], 0.8).at(0, -16.6, 18.3).turn(y=-a)
        p.add(tab, "old_red", tone=(0.04, -0.06, 0)[i % 3])
    p.add(turned([(18.3, -17.7), (18.9, -17), (18.3, -16.2)]), "old_red", tone=0.1)
    for sx in (-1, 1):  # the door's cloth, gathered to each side and tied
        line = [(0.8, -17.6), (4.8, -13.6), (8.4, -8.4), (10.6, -5.2), (10.6, -2), (11, 1.2)]
        edge = tube([(sx * x, y, math.sqrt(17.2**2 - x * x) + 0.4) for x, y in line], [0.6, 1.1, 1.4, 0.9, 1.3, 1.6]).turn(y=-D)
        p.add(edge, "canvas", tone=0.08, skin=folds(1.3, deep=0.8, seed=6))
        p.add(rod((sx * 9.4, -5.6, 17.2), (sx * 12, -5.6, 14.6), 0.6).turn(y=-D), "old_red", tone=0.12)
    p.add(rod((0, -35, 0), (0, -44, 0), 0.85), "old_wood", tone=0.1)
    p.add(ball(1.4).at(0, -44.6, 0), "old_gold", tone=0.15)
    fl = plate([(0, -3), (5, -3.8), (9.4, -2.2), (14.6, -3), (11, 0), (14, 2.8), (9, 2.2), (4.6, 1.6), (0, 2.4)], 0.9).turn(y=-18).at(0, -41, 0)
    p.add(fl, "old_red", tone=0.08, skin=folds(1.8, deep=0.6, seed=3))
    p.ropes = []
    for a in (-86, -60, 62, 88, 114):
        r = math.radians(a)
        q, c = math.sin(r), math.cos(r)
        p.ropes.append(((18.6 * q, -16.4, 18.6 * c), (25.6 * q, -0.6, 25.6 * c)))
        p.add(rod((25.2 * q, -1, 25.2 * c), (25.8 * q, 2, 25.8 * c), 0.6, 0.4), "old_wood", tone=0.12)
    p.paint(plate([(-2, -2.6), (2.4, -2), (1.8, 2.6), (-2.4, 1.8)], 14).at(0, 0, 14).turn(y=-38).at(0, -22.6, 0), "old_red", tone=-0.1)
    p.paint(plate([(-1.8, -2.6), (2, -2), (1.6, 2.4), (-2, 2)], 14).at(0, 0, 17).turn(y=-52).at(0, -8, 0), "leather", tone=0.0)
    return p


def tent():
    """A round canvas pavilion with a lantern and a bedroll in it. Its ropes are drawn on, a pixel wide: sculpted, they'd be as thick as poles."""
    p = sewn()
    im = p.draw()
    a = np.array(im)
    for u, v in p.ropes:
        (x0, y0), (x1, y1) = p.pixel(*u), p.pixel(*v)
        n = max(abs(x1 - x0), abs(y1 - y0))
        for k in range(n + 1):
            x, y = round(x0 + (x1 - x0) * k / n), round(y0 + (y1 - y0) * k / n + 1.6 * math.sin(math.pi * k / n))
            if y >= p.pixel(*u)[1] + 3:
                a[y, x] = (*((168, 138, 96) if k % 3 else (112, 84, 60)), 255)
                a[y, x + 1] = (8, 8, 12, 255) if a[y, x + 1, 3] == 0 else a[y, x + 1]
    return Image.fromarray(a)


def anvil():
    """An anvil on a stump, its hammer leaning there."""
    p = Piece((48, 48), fit=46, yaw=-24, pitch=16, **STANDS)
    p.add(turned([(9.6, 2), (10, 6), (10.6, 12), (12.4, 15), (0.1, 15)]), "old_wood", tone=-0.02, skin=bark(3))
    p.add(turned([(9.4, 1.4), (9.4, 2.4), (0.1, 2.4)]), "old_pale", tone=-0.06)
    for r in (7, 4.4, 2):
        p.paint(ring(r, 0.34).turn(x=90).at(0, 1.6, 0), "old_pale", tone=-0.32)
    p.add(turned([(10.9, 9), (11.3, 9.4), (11.3, 11), (10.9, 11.4)]), "dark_iron", tone=0.04)
    p.add(box(12, 3, 9, 0.8).at(0, 0, 0), "iron", tone=-0.06)
    p.add(plate([(-3.6, -7), (3.6, -7), (2.6, -4), (3.6, -1), (-3.6, -1), (-2.6, -4)], 6), "iron", tone=-0.14)
    p.add(box(17.4, 4.6, 8.6, 0.2).at(2.7, -9.2, 0), "iron", tone=-0.02)
    p.add(plate([(-5, -7), (7, -7), (3.4, -4.6), (-3.4, -4.6)], 7), "iron", tone=-0.16)
    p.add(tube([(-4.6, -8.4, 0), (-10, -8.9, 0), (-16.6, -10.8, 0)], [3.1, 2.6, 0.5]).size(1, 1, 1.25), "iron", tone=0.04)
    p.paint(box(17.6, 1.2, 8.8).at(2.7, -11.4, 0), "steel", tone=0.04)
    p.paint(box(1.8, 3, 1.8).at(8.6, -11.4, 0.6), "dark_iron", tone=-0.3)
    p.add(rod((12.6, 12.6, 9), (11, -4, 6.4), 1.0), "old_pale", tone=0.02, skin=grain(5))  # The hammer leans on it, so the anvil's own shape shows.
    p.add(box(7, 4.4, 4.4, 0.7).turn(z=-8).at(12.6, 12.4, 9), "steel", tone=-0.06)
    ground(p, 16, 12, 15, 3)
    return p


def rack():
    """A rack of weapons: a sword, an axe and a spear, with a shield leaning on it."""
    p = Piece((64, 64), fit=62, yaw=-20, pitch=12, **STANDS)
    for x in (-17, 17):
        p.add(rod((x, 18, 5), (x * 0.94, -12, 0), 1.7), "old_wood", skin=grain(2))
        p.add(rod((x, 18, -6), (x * 0.94, -9, -1), 1.5), "old_wood", tone=-0.14, skin=grain(3))
        p.add(ball(2.2).at(x * 0.94, -13, 0), "dark_iron", tone=0.08)
    for y, z in ((-7, 1.6), (9, 4.6)):
        p.add(box(40, 3, 2.6, 0.5).at(0, y, z), "old_wood", tone=0.05, skin=grain(5, "x"), lies="x")
    for x in (-12, 0, 11):
        p.add(box(4.6, 1.6, 3, 0.4).at(x, -7, 3.4), "dark_iron", tone=0.1)
    # sword
    b = plate([(-1.7, -3), (-1.7, 18), (0, 21.6), (1.7, 18), (1.7, -3)], 1.4, bevel=0.6).at(-12.6, -6, 5)
    p.add(b, "steel", tone=0.08)
    p.paint(box(0.7, 17, 6).at(-12.6, 2, 6), "steel", tone=-0.2)
    p.add(box(8.6, 1.8, 2.2, 0.6).at(-12.6, -9.6, 5), "old_gold", tone=0.1)
    p.add(rod((-12.6, -10.6, 5), (-12.6, -15.6, 5), 1), "leather", skin=folds(1.2))
    p.add(ball(1.6).at(-12.6, -17, 5), "old_gold", tone=0.12)
    # axe
    p.add(rod((-0.6, 17, 6.4), (0.4, -24, 4.6), 1.05), "old_wood", tone=0.12, skin=grain(8))
    p.add(
        plate([(-0.6, -14.6), (-4, -13.4), (-7.4, -11.4), (-8.6, -17.4), (-7.6, -23.4), (-4, -21.6), (-0.6, -19)], 2, bevel=0.8).at(0, -3, 4.8),
        "iron",
        tone=0.06,
    )
    p.paint(plate([(-6.4, -11), (-9, -11), (-9, -24), (-6.6, -24), (-7.2, -17.4)], 6).at(0, -3, 4.8), "steel", tone=0.16)
    p.add(plate([(0.4, -15), (4.2, -17), (0.4, -18.6)], 1.6).at(0, -3, 4.8), "iron")
    # spear
    p.add(rod((11.6, 18, 6.4), (10.6, -20, 4.6), 0.95), "old_pale", tone=-0.06, skin=grain(9))
    p.add(plate([(0, -31.6), (2.7, -25), (1.2, -20.6), (-1.2, -20.6), (-2.7, -25)], 1.4, bevel=0.8).at(10.5, 0, 4.6), "steel", tone=0.08)
    p.add(rod((10.5, -20.8, 4.6), (10.6, -18, 4.6), 1.5), "dark_iron", tone=0.1)
    p.add(cloth([(11, -16.4, 5.4), (13.6, -15.6, 5.4), (16, -12.6, 5.4), (17, -8.4, 5.4)], 4, 5, 2.6, 0.8, 2, 1), "old_red", tone=0.06)
    for y in (-17.6, -14.8):
        p.add(rod((10.6, y, 4.6), (10.6, y + 1.2, 4.6), 1.8), "old_red", tone=0.2)
    # shield
    s = turned([(0.1, -2.2), (6, -1.4), (9.6, 0.4), (9.6, 1.4), (0.1, 1.0)]).turn(x=90).turn(x=-14).at(9, 9.4, 12.4)
    p.add(s, "cloth_red", tone=0.02)
    p.add(ring(9.4, 1.05).turn(x=-14).at(9, 9.4, 12.6), "iron", tone=0.08)
    p.add(ball(2.8, 2.8, 2).at(9, 9.4, 14.8), "old_gold", tone=0.08)
    q = lambda s: s.turn(x=-14).at(9, 9.4, 12)
    p.paint(q(box(2, 30, 20) | box(30, 2, 20)), "canvas", tone=0.06)
    ground(p, 25, 11, 18, 4, 0.6, 8)
    return p


FACE = ("x.x.....", ".x...xx.", "x.x..xx.", "........", ".s.s.s..", "ssssssss")


def dummy():
    """A straw training dummy, much hit."""
    p = Piece((48, 64), fit=62, yaw=-18, pitch=10, **STANDS)
    straw = lambda s: fibers(1.3, 0.8, 0.18, s, 8)
    p.add(rod((0, 20, 0), (0, -20, 0), 1.7), "old_wood", tone=-0.16, skin=grain(2))
    p.add(rod((-17, -6.4, 0), (17, -8, 0), 1.6), "old_wood", tone=0.05, skin=grain(4))
    for a in (20, 140, 260):
        r = math.radians(a)
        p.add(rod((0, 13, 0), (9 * math.sin(r), 20.4, 9 * math.cos(r)), 1.4), "old_wood", tone=-0.16, skin=grain(a))
    p.add(turned([(2, -13), (6.6, -11.4), (7.4, -7.6), (5.4, -3), (7, 1), (7.2, 4), (5.2, 7), (0.1, 8)]).size(1, 1, 0.8), "straw", skin=straw(3))
    for y, big, count in ((-1.6, 6, 11), (8.4, 5.8, 11)):
        for i in range(count):
            a = i * 2 * math.pi / count + y
            tip = (big + 1.8 + 0.8 * (i % 2)) * math.sin(a), y + 4.2 + 1.4 * (i % 3) * 0.6, 0.8 * (big + 1.8) * math.cos(a)
            p.add(tube([(big * 0.8 * math.sin(a), y - 1, big * 0.64 * math.cos(a)), tip], 1.5, 0.5), "straw", tone=-0.04 + 0.1 * (i % 2), skin=straw(i))
        p.add(turned([(6, y - 2), (7, y - 1.6), (7, y - 0.2), (6, y + 0.2)]).size(1, 1, 0.86), "old_red", tone=0.16)
    for sx in (-1, 1):
        p.add(rod((sx * 8, -7.2, 0), (sx * 14.6, -7.4, 0), 3.1, 2.6), "straw", tone=0.02, skin=straw(7))
        p.add(ring(3, 0.8).turn(y=90).at(sx * 13, -7.4, 0), "old_red", tone=0.14)
        for d in (-1.6, 0, 1.6):
            p.add(cone(1, 4.4).turn(z=-90 * sx).at(sx * 15.4, -7.4 + d, d * 0.6), "straw", tone=0.08, seam=False)
    p.add(turned([(5.6, -26), (6.8, -21), (6.8, -17), (3.8, -14), (4.8, -12.4), (0.1, -12.4)]).size(1, 1, 0.94), "canvas", tone=0.2, skin=folds(3.2, "y", 0.16))
    p.add(turned([(3.9, -14.4), (4.6, -14), (4.6, -13.2), (3.9, -12.8)]), "rope", tone=0.05)
    p.stamp((-1.9, -20.8, 6), FACE, {"x": ("black", 1), "s": ("black", 1)}, shade=False)
    p.add(turned([(7.6, -23.4), (8.2, -22.6), (6.6, -22)]) | turned([(6.6, -22.6), (6.2, -26.4), (3.6, -29), (0.1, -29.8)]), "dark_iron", tone=0.12)
    p.add(tube([(0, -30, 5), (0, -31, 0), (0, -28, -6)], 1.0), "iron", tone=0.05)
    # an old sword cut and arrow
    p.add(rod((4, 1, 4), (13, -3, 17), 0.55), "old_pale", tone=0.05)
    p.add(plate([(0, -1.8), (3.2, -1.8), (4, 0), (3.2, 1.8), (0, 1.8)], 0.6).turn(y=-56).turn(z=-12).at(11.6, -2.4, 15), "old_red", tone=0.12)
    p.paint(rod((-6, -3, 8), (1, 3, 8), 0.7).size(1, 1, 3), "leather", tone=-0.3)
    ground(p, 14, 10, 20.4, 5, 0.5)
    return p


def lantern():
    """A lantern on a crooked post."""
    p = Piece((40, 64), fit=62, yaw=-20, pitch=8, **STANDS)
    p.add(tube([(5, 22, 0), (4.4, 8, 0), (5.4, -6, 0), (4.6, -22, 0)], [2.4, 2, 1.9, 1.6]), "old_wood", skin=bark(2))
    p.add(tube([(4.8, -16, 0), (-2, -20.4, 0), (-7.4, -20.4, 0)], [1.5, 1.2, 1.0]), "old_wood", tone=0.06, skin=grain(4))
    p.add(rod((4.6, -9, 0), (-1.4, -18.6, 0), 0.9), "old_wood", tone=-0.05)
    p.add(tube([(-6.6, -20.4, 0), (-6.8, -17.4, 0)], 0.5), "dark_iron")
    L = (-6.8, -9, 0)
    p.add(turned([(0.1, -8.6), (1.6, -7.8), (4.6, -4.8), (4.8, -3.8), (0.1, -3.8)]).at(*L), "dark_iron", tone=0.12)
    p.add(turned([(4.4, 4), (4.8, 4.8), (3.6, 6), (0.1, 6)]).at(*L), "dark_iron", tone=0.1)
    p.add(turned([(3.6, -4), (3.9, 0), (3.6, 4.2), (0.1, 4.2)]).at(*L), "ember", tone=-0.2)
    front = lambda shape: shape.turn(y=-20).at(*L)  # The post is turned; the flame faces the viewer all the same.
    p.paint(front(ball(2.7, 3.4, 30).at(0, 1, 0)), "ember", tone=0.0)
    p.paint(front(plate([(0.3, -3), (1.4, 0.8), (1.1, 2.8), (0, 3.4), (-1.1, 2.8), (-1.4, 0.8)], 30).at(0, 0.6, 0)), "ember", tone=0.35)
    for a in (-62, 62, 180):
        r = math.radians(a)
        p.add(front(rod((4.3 * math.sin(r), -4, 4.3 * math.cos(r)), (4.3 * math.sin(r), 4.2, 4.3 * math.cos(r)), 0.55)), "dark_iron", tone=0.05)
    p.lamp((L[0], L[1], 4), 24, "ember", 1.7)
    for a in (-60, 20, 75):
        r = math.radians(a)
        p.add(rod((5 + 1.6 * math.sin(r), 14, 1.6 * math.cos(r)), (5 + 5.6 * math.sin(r), 22.6, 5.6 * math.cos(r)), 1.1), "old_wood", tone=0.02)
    ground(p, 12, 8, 22.4, 6, 0.3, 7, 4)
    return p


def chop():
    """A chopping block with an axe in it and split logs by it."""
    p = Piece((56, 48), fit=54, yaw=-16, pitch=18, **STANDS)
    p.add(turned([(10, 0), (10.4, 5), (11, 10), (12.6, 13), (0.1, 13)]).at(5, 0, 0), "old_wood", tone=-0.02, skin=bark(6))
    p.add(turned([(9.8, -0.6), (9.8, 0.4), (0.1, 0.4)]).at(5, 0, 0), "old_pale", tone=-0.04)
    for r in (7.4, 5, 2.4):
        p.paint(ring(r, 0.34).turn(x=90).at(5, -0.4, 0), "old_pale", tone=-0.32)
    p.add(rod((7.4, -4.4, 1), (-9.6, -17, 3), 1.15), "old_wood", tone=0.14, skin=grain(3))
    p.add(
        plate([(-2.6, -3.6), (2.4, -4.4), (3.8, 4.6), (0, 6.4), (-3.8, 4.6)], 2.4, bevel=1).turn(z=24).turn(y=8).at(7.6, -4.6, 1), "iron", tone=0.08
    )
    p.paint(plate([(-5, 3), (5, 3), (5, 8), (-5, 8)], 10).turn(z=24).at(7.6, -4.6, 1), "steel", tone=0.14)
    for x, y, z, a, t in ((-13, 10, 4, 14, 0), (-15, 10, -5, -6, -0.06), (-13.6, 4.6, 0, 30, 0.05)):
        lg = rod((-7, 0, 0), (7, 0, 0), 3.2).turn(y=a).at(x, y, z)
        p.add(lg, "old_wood", tone=t, skin=fibers(1.5, 0.6, 0.1, int(a), 7))
        p.add(
            turned([(2.8, -0.5), (2.8, 0.5), (0.1, 0.5), (0.1, -0.5)])
            .turn(z=90)
            .turn(y=a)
            .at(x - 9.4 * math.cos(math.radians(a)), y, z + 9.4 * math.sin(math.radians(a))),
            "old_pale",
            tone=0.02,
        )
    for x, z, a in ((-4, 11, 20), (14, 11, -40), (0, 13, 70)):
        p.add(box(3.6, 0.9, 1.3, 0.3).turn(y=a).at(x, 13, z), "old_pale", tone=0.04)
    ground(p, 25, 13, 13, 7, 0.8, 6, -2, 3)
    return p


def crates():
    """Supplies: two crates, a sack and an apple basket."""
    p = Piece((60, 56), fit=58, yaw=-28, pitch=16, **STANDS)

    def crate(at, s, a, t):
        g = lambda q: q.turn(y=a).at(*at)
        p.add(g(box(s, s, s, 0.4)), "crate", tone=t, lies="xz")
        for k in (-0.25, 0.02, 0.28):
            p.paint(g(box(s * 1.2, 1.05, s * 1.2).at(0, k * s, 0)), "crate", tone=t - 0.34)
        b = s * 0.5
        w = s * 0.17
        for x in (-1, 1):
            for z in (-1, 1):
                p.add(g(box(w, s + 1, w, 0.3).at(x * (b - w * 0.36), 0, z * (b - w * 0.36))), "crate", tone=t + 0.1)
            for y in (-1, 1):
                p.add(g(box(s, w, w, 0.3).at(0, y * (b - w * 0.3), x * (b - w * 0.36))), "crate", tone=t + 0.07, lies="x")
                p.add(g(box(w, w, s, 0.3).at(x * (b - w * 0.36), y * (b - w * 0.3), 0)), "crate", tone=t + 0.07, lies="z")
        p.add(g(rod((-b * 0.7, b * 0.7, b), (b * 0.7, -b * 0.7, b), w * 0.42)), "crate", tone=t + 0.04)

    crate((-7, 5, -2), 17, 0, 0)
    crate((-5, -9.6, -3), 12, 22, 0.06)
    sk = turned([(2, -10), (3.6, -8.6), (2.2, -7.2), (5.6, -4), (7.6, 2), (7.6, 7), (5.6, 9.4), (0.1, 9.6)]).at(11, 4, 6)
    p.add(sk, "canvas", tone=-0.04, skin=folds(3, deep=0.7, seed=5))
    p.add(turned([(2.5, -8), (3.3, -7.4), (2.5, -6.6)]).at(11, 4, 6), "old_red", tone=0.08)
    p.add(turned([(5.2, -3), (4.6, 2), (4, 3.4), (0.1, 3.4)]).at(-1, 10, 16), "old_pale", tone=-0.04, skin=scales(1.7, 1.5))
    p.add(ring(5.1, 0.8).turn(x=90).at(-1, 7, 16), "old_pale", tone=0.1)
    for x, z, t in ((-2.6, 2, 0), (1.6, 2.4, 0.08), (-0.4, -1.4, -0.04), (0.2, 3.8, 0.04)):
        p.add(ball(2.1).at(-1 + x, 6.2, 16 + z - 1), "red" if t != 0.08 else "leaf", tone=t)
    ground(p, 25, 17, 13.6, 8, 0.7, 7, 0, 3)
    return p


def sign():
    """A signpost with three boards."""
    p = Piece((56, 64), fit=62, yaw=-14, pitch=8, **STANDS)
    p.add(tube([(0, 22, 0), (0.8, 4, 0), (-0.6, -24, 0)], [2.4, 2.1, 1.9]), "old_wood", skin=bark(9))
    p.add(cone(2.4, 3.4).at(-0.6, -24, 0), "old_wood", tone=0.08)

    def board(y, l, d, a, t, splits):
        P = [(-6, -3), (l - 3, -3.2), (l + 1, 0), (l - 3, 3.2), (-6, 3)]
        P = [(d * x, yy) for x, yy in P]
        p.add(
            plate(P if d > 0 else P[::-1], 1.7, bevel=0.3).turn(z=a).turn(y=-10 * d).at(0, y, 2.8),
            "old_pale",
            tone=t,
            skin=fibers(1.3, 0.4, 0.1, int(y) + 40, 9, along="x"),
            lies="x",
        )
        for x, yy, w in splits:  # Dark along the grain. Letters this small only look like damage.
            p.carve(box(w, 1, 9).at(d * x, yy, 0).turn(z=a).turn(y=-10 * d).at(0, y, 3))
        p.paint(ball(0.8, 0.8, 5).at(d * -3.4, 0, 0).turn(z=a).at(0, y, 3.4), "dark_iron")

    board(-18, 18, 1, -5, 0.1, ((-3, -1.2, 5), (6, 0.8, 5), (13, -0.4, 3)))
    board(-9.4, 17, -1, 4, 0.0, ((-1, 0.8, 4), (6, -0.4, 6), (12.6, 1.2, 2)))
    board(-1, 14, 1, 6, 0.02, ((-2.6, 0.8, 4), (6, -0.6, 4)))
    for i, (x, y, z, w, h) in enumerate(((4.6, 20, 4, 10, 8), (-4, 21, 5.4, 7.6, 5.6))):
        p.add(rock(w, h, w * 0.8, 3 + i).at(x, y, z), "stone", tone=0.14)
    p.add(ball(2.6, 1, 2.4).at(6.6, 16.6, 3), "moss", tone=0.06)
    # a raven's feather of cloth tied to it
    p.add(cloth([(-0.8, 8, 3), (-3.6, 9.4, 3.4), (-5, 12.6, 3.4), (-6, 17.4, 3.4)], 3, 5, 3.4, 0.8, 2, 2), "old_red", tone=0.04)
    p.add(turned([(2.1, 6), (3, 6.8), (3, 8.8), (2.1, 9.6)]).at(0.6, 0, 0), "old_red", tone=0.1)
    p.add(ball(1.7, 1.5, 1.4).at(-1, 7.8, 3.6), "old_red", tone=0.16)
    ground(p, 13, 8, 23, 9, 0.2, 6)
    return p


CHAIN = (".a.", ".b.", ".a.", ".b.", ".a.", ".b.", ".a.", "a..", "a.c", ".c.")


def spit():
    """A pot of stew on a tripod over coals."""
    p = Piece((56, 64), fit=62, yaw=-10, pitch=14, **STANDS)
    for a in (55, 128, 285):
        r = math.radians(a)
        p.add(
            rod((19 * math.sin(r), 19, 17 * math.cos(r)), (-1.4 * math.sin(r), -24, -1.4 * math.cos(r)), 1.35, 1.1),
            "old_wood",
            tone=0.02 + 0.08 * math.cos(r),
            skin=grain(a),
        )
    p.add(turned([(1.6, -21.6), (2.6, -21), (2.6, -18.6), (1.8, -18)]), "leather", tone=0.06, skin=folds(1))
    p.add(tube([(-7.4, 0.6, 0), (-5.8, -5, 0), (0, -8, 0), (5.8, -5, 0), (7.4, 0.6, 0)], 0.7), "iron", tone=0.0)
    p.stamp((0, -18, 1), CHAIN, {"a": ("iron", 4), "b": ("iron", 2), "c": ("iron", 3)})
    p.vessel([(8.4, -0.4), (7.8, 1.2), (9.4, 4.8), (8.8, 9), (5.8, 11.6), (0.1, 12.2)], (0, 0.6, 0), "dark_iron", "leather", ("red", "old_pale", "leaf", "canvas", "red"), tone=0.1, lean=16, wall=1.1)
    for i in range(9):
        a = i * 2 * math.pi / 9
        p.add(rock(6.6, 4.8, 5.6, i).at(11 * math.sin(a), 19.4, 11 * math.cos(a)), "stone", tone=0.08 + 0.06 * (i % 2))
    for a in (20, 80, 140):
        r = math.radians(a)
        p.add(rod((-8 * math.sin(r), 19, -8 * math.cos(r)), (8 * math.sin(r), 17.6, 8 * math.cos(r)), 1.5), "old_wood", tone=-0.16, skin=bark(a))
    p.fire((0, 19, 5), 13, 10, 4, glow=0.8)
    p.add(rod((3, 1.6, 2), (10, -8, 6), 0.9), "old_pale", tone=0.1)
    ground(p, 20, 16, 20.4, 10, 0.8, 5)
    return p


LADLE = (".b.", ".a.", ".b.", ".b.", ".b.", "cbb", "abb", ".b.")
HERBS = ("..r..", "..r..", ".mrm.", "mnmm.", "nmnml", ".mnml", "nm.ml", ".l.l.")


LOGS = ("...bab...", "..bdabc..", "..babbc..", ".kkbcckk.", ".babkbab.", "bdabcdabc", "babbcabbc", "kbcckbcck")


def stove():
    """A stone range: a fire under an arch, its wood beside it, a pot and a pan on the iron top, a chimney behind."""
    p = Piece((64, 64), fit=62, yaw=-20, pitch=16, **STANDS)
    hearth = (-7.6, 15, 7.4, 20.4)
    # the chimney breast, narrowing to its stack
    p.add(plate([(-15, 1), (-15, -12), (-7.6, -20), (-7.6, -28), (7.6, -28), (7.6, -20), (15, -12), (15, 1)], 9).at(0, 0, -7), "cut_stone", tone=0.04, skin=masonry(11, 8, 0.05, seed=3))
    p.add(box(18.4, 3, 11.6, 0.4).at(0, -28, -7), "cut_stone", tone=0.18)
    # the body: coursed at the side, plain in front, so the arch and the log store are what's seen; both sooty within
    fire, logs = archway(*hearth, 18).at(0, 0, 6), box(11, 8.6, 18, 0.5).at(13, 16.4, 6)
    p.add(box(42, 21, 20).at(0, 11.5, 1) - fire - logs, "cut_stone", tone=0.08, skin=masonry(16, 9.4, 0.03, seed=1))
    p.add(box(41, 20, 1).at(0, 11.5, 11) - fire - logs, "cut_stone", tone=0.2)
    p.paint(archway(*hearth, 17).at(0, 0, 1.4).round(0.3) | box(11.6, 9.2, 17).at(13, 16.4, 1.4), "stone", tone=-0.3)
    p.arch(*hearth, 11.6, "hearth_stone")
    p.add(box(15.4, 3, 3, 0.4).at(13, 10.8, 12), "old_wood", tone=0.06, skin=grain(6, "x"), lies="x")
    p.add(box(44, 2.6, 22, 0.4).at(0, 21.4, 1.4), "cut_stone", tone=0.04, lies="x")
    # the fire and its wood
    for a, b in (((-13, 19.2, 8), (-2.4, 18.2, 3)), ((-2, 19.2, 8), (-12.6, 18.2, 3))):
        p.add(rod(a, b, 1.6), "old_wood", tone=-0.1)
    p.fire((-7.6, 19.8, 6), 11.4, 10.4, 4, glow=1.7, front=0.6)
    p.stamp((13, 12.4, 11), LOGS, {"a": ("old_wood", 4), "b": ("old_wood", 3), "c": ("old_wood", 2), "d": ("old_pale", 4), "k": ("stone", 0)}, shade=False)
    # the iron top, a pot and a pan
    p.add(box(44, 2.6, 24, 0.4).at(0, 0, 2.4), "cut_stone", tone=0.2, lies="x")  # Well proud of the front, or its shadow comes and goes.
    p.add(box(36, 1.4, 15, 0.3).at(0, -1.6, 4), "dark_iron", tone=-0.06)
    p.paint(box(29, 16, 12).at(0, -8, 0), "stone", tone=0.08)  # Soot, so what hangs there and stands before it is seen.
    p.vessel([(5.8, -10.4), (5.2, -9.2), (6.8, -6), (6.6, -3), (4.8, -1), (0.1, -1)], (-9, -1, 4.4), "bronze", "blood", ("old_pale", "leaf"), tone=-0.02)
    p.add(rod((-8, -11, 5), (-4, -16.6, 5), 0.8), "old_pale", tone=0.1)
    p.vessel([(6.2, -2.6), (5, 0), (0.1, 0)], (8.4, -2, 6), "dark_iron", "black", tone=0.1, full=0.3)
    p.add(ball(3.4, 1, 2.8).turn(x=-14).at(7.8, -4, 6.6), "white", tone=0.02, seam=False)
    p.add(ball(1.5, 1.2, 1.4).at(8, -5, 7.2), "sand", tone=0.05, seam=False)
    p.add(rod((14, -4.2, 7), (22, -5.8, 10), 1), "old_wood", tone=0.05)
    # the mantel and what hangs from it
    p.add(box(33, 2.8, 5, 0.4).at(0, -17, -1), "old_wood", tone=0.08, skin=grain(3, "x"), lies="x")
    p.stamp((3.4, -15.4, 2.4), LADLE, {"a": ("iron", 4), "b": ("iron", 3), "c": ("steel", 4)})
    p.stamp((10.6, -15.4, 2.4), HERBS, {"r": ("rope", 2), "m": ("moss", 3), "n": ("moss", 4), "l": ("moss", 2)})
    ground(p, 25, 14, 22.4, 15, 0.7, 0)
    for x, l in ((-22, -1.6), (-20.4, 0.8), (20.4, 1.4), (22.4, -0.6)):
        p.add(tube([(x, 22.8, 12), (x + l * 0.35, 19.8, 12), (x + l, 17.4, 12)], 0.75, 0.3), "moss", tone=0.2, seam=False)
    return p


def well():
    """A stone well under a shingled roof, its bucket on the rope."""
    p = Piece((56, 64), fit=62, yaw=-22, pitch=16, **STANDS)
    p.add(turned([(11.6, 6), (12.4, 20), (0.1, 20)]) - turned([(9, 4), (9, 13)]), "cut_stone", tone=0.14, skin=masonry(8.4, 5, 0.06, seed=4))
    p.paint(turned([(9.2, 7), (9.2, 14)]), "cut_stone", tone=-0.4)
    p.add(turned([(9, 11.6), (9, 12.4), (0.1, 12.4)]), "sapphire", tone=-0.34, seam=False)
    for i in range(11):  # The rim: stones side by side round it.
        a = 360 * i / 11
        p.add(box(6.4, 3, 4.6, 0.6).at(0, 5, 11.2).turn(y=a), "stone", tone=0.16 + 0.08 * (i % 2))
    for sx in (-1, 1):
        p.add(box(2.8, 25, 2.8, 0.4).at(sx * 11.4, -6, 0), "old_wood", tone=0.06, skin=grain(3 + sx))
        p.add(rod((sx * 11, -9, 0), (sx * 5.6, -16, 0), 0.9), "old_wood", tone=-0.06)
    p.add(rod((-13.4, -8, 0), (14.6, -8, 0), 1.5), "old_wood", tone=0.1, lies="y")
    p.add(tube([(14.6, -8, 0), (17.4, -8, 0), (17.4, -3.6, 0), (19.6, -3.6, 0)], 0.75), "dark_iron", tone=0.2)
    p.add(rod((-3.4, -8, 0), (3, -8, 0), 2.3), "rope", tone=0.0, skin=fibers(1.1, 0.7, 0.2, along="x"))
    p.add(rod((0.4, -6, 1.6), (0.4, -1.6, 1.6), 0.7), "rope", tone=0.1)
    p.add(turned([(3.5, -1.6), (2.9, 4), (0.1, 4)]).at(0.4, 0, 1.6), "board", tone=0.04)
    for y in (-0.6, 2.6):
        p.add(turned([(3.3, y - 0.6), (3.8, y - 0.3), (3.7, y + 0.5), (3.1, y + 0.7)]).at(0.4, 0, 1.6), "dark_iron", tone=0.14)
    for side in (1, -1):  # The roof, three rows of boards to a side, each lapping the next.
        for i in range(3):
            row = box(33 - 0.6 * i, 1.7, 6.4, 0.3).at(0, 0, side * (2.6 + 4.6 * i)).turn(x=-side * 0).at(0, 0, 0)
            p.add(row.turn(x=-side * 38).at(0, -24 + 0.9 * i, 0), "old_wood", tone=(0.12, 0.04, 0.0)[2 - i] if side > 0 else -0.2, skin=both(planks(5.4, "x", 0.1, 0.09)), lies="z")
    p.add(rod((-17.4, -24.6, 0), (17.4, -24.6, 0), 1.6), "old_pale", tone=0.02)
    p.overgrow(0.44, 5, on="stone")
    ground(p, 20, 15, 20.4, 21, 0.4, 8)
    return p


PAW = (".a.a.", "a...a", ".aaa.", "aaaaa", ".a.a.")


def cat_bed():
    """A bed for the camp's cats: a wicker basket with a plump red cushion, a ball of yarn beside it."""
    p = Piece((48, 40), fit=46, yaw=-8, pitch=32, **STANDS)

    def weave(q):  # Withies over and under one another.
        around, row = np.arctan2(q[:, 0], q[:, 2]) * 13 / 2.5, np.floor(q[:, 1] / 2.1 + 50)
        t = around + (row % 2) * 0.5
        near = np.abs(t - np.floor(t) - 0.5)
        return -near * 1.2, near > 0.42, 0.16 * ((q[:, 1] / 2.1 + 50 - row) < 0.45) - 0.08

    bowl = turned([(13, 0), (14, 4), (13, 9), (11, 12), (0.1, 12)]) - turned([(11.4, -2), (11.4, 6)]) - ball(6.4, 5, 7).at(0, -1.4, 13)
    p.add(bowl.size(1.14, 1, 0.9), "old_pale", tone=-0.04, skin=weave)
    p.add(ball(12.4, 5, 9.6).at(0, 3.2, 0), "cloth_red", tone=0.02)
    p.add(ball(8.6, 2.6, 6.2).at(-0.4, 0.2, 0.4), "cloth_red", tone=0.12)
    rim = [(14.8 * math.sin(a), -0.4 + 3.4 * max(0, math.cos(a)) ** 8, 11.8 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 25)]
    p.add(tube(rim, 1.7, steps=3), "old_pale", tone=-0.06, skin=fibers(1.5, 0.7, 0.1, long=2, along="x"))
    p.stamp((-0.4, -3.6, 0), PAW, {"a": ("old_gold", 5)}, shade=False)
    p.add(ball(4.2).at(18, 9, 8), "cloth_blue", tone=0.16)
    for a in (-50, 0, 50):
        p.paint(ring(4.3, 0.42).turn(y=74).turn(z=a).at(18, 9, 8), "cloth_blue", tone=-0.24)
    p.add(tube([(16, 12.4, 11), (11, 12.8, 15), (6, 12.6, 13.6), (1, 12.8, 16)], 0.6), "cloth_blue", tone=0.2, seam=False)
    ground(p, 22, 15, 13, 12, 0.3, 5)
    return p


MAP = (
    "..gg........w...", ".gggg..i...w....", "..ii..i.i.w..x.x", ".....i...ww...x.", "...ii....w...x.x", "..i.....ww..i...", "........w..ii...", ".......ww.......",
)


def map_table():
    """A plank table with a map spread on it, held down by a dagger, a candle and a mug."""
    p = Piece((60, 52), fit=58, yaw=-24, pitch=26, **STANDS)
    for x in (-14, 14):
        for z in (-6, 6):
            p.add(box(3, 17, 3, 0.4).at(x, 8, z), "old_wood", tone=0.0 if z > 0 else -0.16, skin=grain(int(x + z)))
    for z in (-6, 6):
        p.add(box(28, 2.4, 1.8, 0.3).at(0, 11, z), "old_wood", tone=-0.06, lies="x")
    for i in range(4):
        p.add(box(38, 2.4, 5, 0.4).at((0, 0.7, -0.6, 0.2)[i], -1.4, -7.8 + 5.2 * i), "board", tone=(-0.2, -0.12, -0.17, -0.1)[i], lies="x")
    sheet = plate([(-10, -6.6), (-3, -7.4), (4, -6.6), (10.6, -7.2), (10, 0), (10.8, 6.4), (2, 7), (-4, 6.2), (-10.4, 7), (-9.6, 0)], 0.9).turn(x=90)
    p.add(sheet.at(-1, -3.2, 0.4), "paper", tone=-0.2)
    p.stamp((-1, -4, -2.6), MAP, {"i": ("leather", 2), "g": ("moss", 4), "x": ("red", 3), "w": ("cloth_blue", 3)}, shade=False)
    p.add(tube([(-11.6, -4, -6), (-11.2, -4, 0), (-11.8, -4, 6.6)], 1.2), "paper", tone=0.0)
    p.add(plate([(-1.4, -2), (1.4, -2), (1.2, 6), (0, 8.6), (-1.2, 6)], 1.2, bevel=0.6).turn(z=16).at(9.6, -11, 4.6), "steel", tone=0.06)
    p.add(rod((7.2, -13.8, 4.6), (13.4, -12, 4.6), 0.9), "old_gold", tone=0.1)
    p.add(rod((10.6, -14, 4.6), (11.8, -18, 4.6), 1.1), "leather", tone=0.1)
    p.add(turned([(3, -3.2), (3.4, -2.4), (0.1, -2.4)]).at(-14.4, 0, -5), "old_gold", tone=0.05)
    p.add(turned([(1.8, -10), (1.9, -3), (0.1, -3)]).at(-14.4, 0, -5), "bone", tone=0.06)
    p.add(plate([(0, -4.6), (1.5, -1.4), (0.9, 0.6), (-0.9, 0.6), (-1.5, -1.4)], 2).turn(y=-24).at(-14.4, -11, -5), "ember", tone=0.05, seam=False)
    p.lamp((-14.4, -13, -3), 17, "ember", 1.0)
    p.vessel([(2.7, -8.4), (2.9, -3), (0.1, -3)], (15.6, 0, -5), "bronze", "sand", tone=0.0, wall=0.8, full=0.2)
    p.add(ring(1.8, 0.65).at(19.2, -5.4, -5), "bronze", tone=0.06)
    ground(p, 24, 14, 16.6, 13, 0.6, 6)
    return p


CREST = (
    "....rbr....", "...rbacr...", "....rcr....", "....rbr....", ".rbbbacccr.", "rbcrrbdrrcr", ".rrrabcrrr.", "...rabcr...", "...rabcr...", "...rabcr...", "...rabcr...", "...rabcr...", "...rabcr...", "....rbr....", ".....r.....",
)


def banner():
    """The knight's colors on a spear in the ground: torn red cloth with a gold sword on it."""
    p = Piece((44, 64), fit=62, yaw=-14, pitch=8, **STANDS)
    p.add(rod((0, 23, 0), (0, -23, 0), 1.35), "old_wood", tone=0.06, skin=grain(5))
    p.add(plate([(0, -33.4), (3.2, -27), (1.4, -22.6), (-1.4, -22.6), (-3.2, -27)], 1.8, bevel=1), "steel", tone=0.08)
    p.add(turned([(1.6, -23.4), (2.3, -22.8), (2.3, -21), (1.6, -20.4)]), "old_gold", tone=0.1)
    p.add(rod((-10.6, -18, 1.4), (10.6, -18, 1.4), 1.15), "old_wood", tone=0.12, lies="y")
    for x in (-10.8, 10.8):
        p.add(ball(1.7).at(x, -18, 1.4), "old_gold", tone=0.1)
    flag = cloth([(0, -17.4, 3), (0.2, -8, 3.2), (-0.4, 2, 3.4), (0.6, 10.6, 3.6)], 18.4, 17, 6.4, 0.6, 3.4, 4)
    p.add(flag, "cloth_red", tone=0.08)
    edge = box(1.3, 60, 30)
    p.paint(edge.at(-7.6, 0, 0) | edge.at(7.6, 0, 0), "old_gold", tone=-0.04)
    p.stamp((0.2, -14, 5), CREST, {"a": ("old_gold", 5), "b": ("old_gold", 4), "c": ("old_gold", 3), "d": ("old_gold", 1), "r": ("cloth_red", 0)}, shade=False)  # On folds this deep only what's drawn by hand reads.
    for x in (-7, -2.4, 2.4, 7):
        p.add(rod((x, -19.6, 2.2), (x, -16.4, 3.6), 0.8), "leather", tone=0.1, seam=False)
    for i, (x, z, w, h) in enumerate(((-3.6, 4, 8, 6), (4.4, 3.6, 9, 7), (0.6, 6.4, 6, 4.6))):
        p.add(rock(w, h, w * 0.8, 11 + i).at(x, 21, z), "stone", tone=0.12)
    ground(p, 14, 9, 23.4, 17, 0.4, 7)
    return p


CAMP = (tent, anvil, rack, dummy, lantern, chop, crates, sign, spit, stove, well, cat_bed, map_table, banner)
