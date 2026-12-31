"""What the forge can draw: one function per piece, its name the piece's. See forge.py for the shapes and materials.

The camp's are in forge_camp.py and forge_tent.py, a grade of armor in forge_starfallen.py, a demon in forge_demon.py, a land in forge_land.py. Only the Ledger's flame and pin, the padlock and the holidays
(nav_icons.py) are in the game: the rest are samples to judge the forge by. The game's own lands (forge_lands.py) are listed too, so that they can be compared like the rest."""

import math

from PIL import Image

from forge import MATERIALS, Piece, ball, box, cone, fibers, folds, gem, horn, plate, ring, rod, shard, smooth, tube, turned
from forge_camp import CAMP
from forge_demon import demon
from forge_land import coast
from forge_draw import outlined
from forge_crests import CRESTS, VERSIONS
from forge_holidays import HOLIDAYS
from forge_lands import BEATS, LANDS, flying_book
from forge_scene import whole
from forge_starfallen import starfallen, stride, suit
from forge_tent import cozy_tent


# --- Icons -----------------------------------------------------------------------------------------------------------

def sharpen():
    """A dagger drawn over a whetstone."""
    p = Piece(yaw=-18, pitch=26)
    p.add(box(28, 4.6, 14, 0.8).at(0, 11.4, 0), "wood", tone=0.04, lies="x")
    p.add(box(24, 7, 10, 1).at(0, 6.4, 0), "stone", tone=0.06)
    p.paint(box(9, 1.2, 40).turn(z=-9).at(2, 3.6, 0), "stone", tone=0.24)
    blade = plate([(-3.7, 1), (3.7, 1), (3.5, -17), (0, -24), (-3.5, -17)], 3, bevel=3.4)
    def held(shape):
        return shape.turn(z=56).at(-7, -3.4, 8)
    p.add(held(blade), "steel", tone=0.12)
    p.add(held(rod((-5.6, 1.8), (5.6, 1.8), 1.6)), "gold")
    p.add(held(rod((0, 3), (0, 7.6), 2)), "leather", tone=0.08)
    p.add(held(ball(2.5).at(0, 9.4)), "gold")
    star = plate([(0, -4.4), (1.1, -1.1), (4.4, 0), (1.1, 1.1), (0, 4.4), (-1.1, 1.1), (-4.4, 0), (-1.1, -1.1)], 1)
    p.add(star.at(5.4, -5.6, 14), "ember", seam=False)  # Where the edge meets the stone.
    return p


def iron_hide():
    """An iron buckler that stopped an arrow."""
    p = Piece(yaw=-12, pitch=8)
    p.add(ball(14, 14, 4), "iron", tone=-0.1)
    p.paint(ring(9.2, 0.55).size(1, 1, 20), "iron", tone=-0.42)
    p.add(ring(13, 1.7), "dark_iron", tone=0.12)
    for i in range(8):
        a = math.radians(45 * i + 22)
        p.add(ball(1.15).at(13 * math.cos(a), 13 * math.sin(a), 1.6), "old_gold", seam=False)
    p.add(ball(4.6, 4.6, 3.6).at(0, 0, 3.4), "iron")
    for crack in ([(-8, 5.4), (-5.6, 7), (-6, 9.4)], [(3.4, -7), (4.6, -8.8), (3.8, -11)]):
        p.paint(tube(crack, 0.45, 0.25).size(1, 1, 30), "iron", tone=-0.6)
    p.add(rod((5, 5, 3), (15, -7, 13), 0.95), "pale_wood")
    vane = plate([(-0.2, 0), (2.6, -1.6), (2.6, -6.4), (-0.2, -4.6)], 0.9)
    p.add((vane | vane.size(-1, 1, 1)).turn(z=42).at(13, -5, 11.5), "cloth_red", tone=0.15)
    return p


def plunder():
    """A small chest, too full to shut."""
    p = Piece(yaw=-28, pitch=20)
    p.add(box(20, 10, 13, 0.6).at(0, 5, 0), "wood", lies="x")
    for x in (-8.4, 8.4):
        p.add(box(2.6, 10.8, 13.8, 0.3).at(x, 5, 0), "old_gold")
    p.add(box(20.6, 1.8, 13.6, 0.3).at(0, 0.6, 0), "old_gold")
    lid = (rod((-10, 0, 0), (10, 0, 0), 6.6) & box(20, 14, 14).at(0, -7, 0))
    bands = (rod((-9.7, 0, 0), (-7.1, 0, 0), 7.1) | rod((7.1, 0, 0), (9.7, 0, 0), 7.1)) & box(24, 16, 16).at(0, -8, 0)
    p.add(lid.turn(x=62).at(0, -3.6, -6.4), "wood")
    p.add((bands & box(19.6, 40, 40)).turn(x=62).at(0, -3.6, -6.4), "old_gold")
    for x, y, z, r in ((-5, -0.6, 1, 3.4), (0, -1.6, -1, 4), (5, -0.6, 1, 3.4), (-2.4, -0.2, 3.6, 2.6), (3, -0.2, 3.8, 2.6)):
        p.add(ball(r, r * 0.8, r).at(x, y, z), "gold")
    p.add(gem(2.6, 5).at(1.4, -5.2, 0.6), "red")
    p.add(box(3.4, 4, 1.4, 0.3).at(0, 2.6, 7.2), "gold")
    p.add(box(1, 1.8, 2).at(0, 2.9, 7.6), "black")
    return p


def keen_eye():
    """A wide open eye in a gold setting."""
    p = Piece()
    almond = smooth([(-15, 0), (-8, -6.6), (0, -9), (8, -6.6), (15, 0), (8, 6.6), (0, 9), (-8, 6.6)])
    p.add(plate(almond, 3, puff=1.5), "gold")
    inner = [(x * 0.79, y * 0.75) for x, y in almond]
    p.add(plate(inner, 6, puff=1.2), "white", tone=-0.12)
    p.add(ball(5.6, 5.6, 2.6).at(0, 0, 3.6), "ice")
    p.paint(ball(2.3, 4.6, 9).at(0, 0, 5), "black")
    for i, a in enumerate((-46, -23, 0, 23, 46)):
        x, y = 16 * math.sin(math.radians(a)), -13.5 * math.cos(math.radians(a)) + 1.5
        p.add(plate([(-1.5, 1.4), (0, -4.6 if i == 2 else -3.4), (1.5, 1.4), (0, 3)], 2, bevel=1.4).turn(z=a).at(x * 0.95, y, 0), "gold")
    p.add(rod((-4.5, 11.4), (4.5, 11.4), 0.1) | gem(2.2, 5, 4).at(0, 12.5, 0), "ice")
    return p


def focus():
    """A seer's ball in a clawed stand."""
    p = Piece(pitch=8)
    p.add(ball(9.8).at(0, -0.6, 0), "violet", tone=-0.1)
    swirl = tube([(-4.4, 3.6), (-1, 5.2), (3.8, 3), (4.4, -1), (1.4, -3), (-1.2, -0.8), (0.8, 1.2)], 0.9, 0.5)
    p.paint(swirl.size(1, 1, 30), "violet", tone=0.34)
    p.add(turned([(5.5, 9), (6.6, 10.4), (4.2, 11.8), (4.6, 13), (9, 14.6), (9.4, 16.4), (0.1, 16.4)]), "old_gold")
    for a in (-84, -34, 34, 84):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        p.add(tube([(5.5 * s, 11, 5.5 * c), (9.6 * s, 8, 9.6 * c), (10.8 * s, 4, 10.8 * c), (10.4 * s, 0.6, 10.4 * c)], 1.5, 0.5), "old_gold")
    return p


def butcher():
    """A cleaver that has been used."""
    p = Piece()
    blade = plate([(-7.6, -13), (6.4, -14), (7.6, -12.6), (7.6, 4), (5, 5.4), (-7.6, 5)], 2.4, bevel=1.3) - rod((-4.6, -9.6, -9), (-4.6, -9.6, 9), 1.5)
    turn = dict(z=38)
    p.add(blade.turn(**turn), "steel", tone=-0.06)
    for nick in ([(-3, 2), (-1.4, -1), (-2, -3)], [(0, -13), (1, -10.4)]):
        p.paint(tube(nick, 0.45, 0.3).size(1, 1, 30).turn(**turn), "steel", tone=-0.4)
    stain = smooth([(9, -9), (3.5, -8), (4.4, -4.5), (0.8, -2.5), (3, 0.5), (1.5, 3), (4, 7), (10, 7)])
    p.paint(plate(stain, 20).turn(**turn), "blood")
    p.add(box(4.2, 2.6, 4, 0.5).at(-4.6, 6.2, 0).turn(**turn), "old_gold")
    p.add(tube([(-4.6, 7.4), (-4.9, 12), (-4.2, 17), (-4.8, 19)], 2.1, 2.4).turn(**turn), "wood")
    for y in (10.4, 14.6):
        p.add(ball(0.9).at(-4.6, y, 2).turn(**turn), "old_gold", seam=False)
    return p


def quick_mind():
    """An hourglass, its sand running."""
    p = Piece(pitch=9)
    for y in (-14.2, 14.2):
        p.add(turned([(8.6, y - 1.6), (9.6, y - 0.8), (9.6, y + 0.8), (8.6, y + 1.6)]), "old_gold")
    glass = turned([(6.6, -12.6), (7, -9), (5.6, -5), (1.5, -1), (1.5, 1), (5.6, 5), (7, 9), (6.6, 12.6)])
    p.add(glass, "ice", tone=-0.16)
    p.paint(box(30, 7.4, 30).at(0, -3.4, 0), "sand")
    p.paint(cone(9.6, 7.5).at(0, 12.8, 0) | box(1.6, 14, 30).at(0, 4, 0), "sand")
    for x in (-8.2, 8.2):
        p.add(rod((x, -13), (x, 13), 1.1) | ball(1.8).at(x, 0, 0), "old_gold")
    return p


def rhythm():
    """A war bell, mid swing, its clapper out to one side."""
    p = Piece(pitch=-24)
    swing = dict(z=-14)
    walls = turned([(0.1, -11), (3.6, -10.8), (5.6, -9.4), (6.4, -6.4), (6.7, -1), (7.6, 4), (9.6, 7.8), (12.4, 10.4), (12.2, 11.8), (10.6, 12), (0.1, 12)])
    hollow = turned([(0.1, 5), (6.4, 5), (8.6, 8.6), (10.6, 13), (0.1, 13)])
    p.add((walls - hollow).turn(**swing), "bronze", tone=-0.02)
    p.add(turned([(11.4, 9), (12.8, 10.2), (12.7, 11.8), (11.2, 12.1)]).turn(**swing), "gold", tone=-0.04)
    p.add(turned([(6.2, -4.6), (7.3, -4), (7.4, -2.6), (6.4, -2)]).turn(**swing), "gold", tone=-0.04)
    p.paint(turned([(0.1, 5), (6.5, 5), (8.7, 8.6), (10.7, 13), (0.1, 13)]).turn(**swing), "bronze", tone=-0.6)
    p.add(ball(3.2).at(5.6, 13.6, 3), "iron", tone=0.14)
    p.add(ring(3, 1.3).at(0, -13.6, 0).turn(**swing), "iron", tone=0.04)
    return p


def tenacity():
    """A healing draught."""
    p = Piece(pitch=10)
    flask = turned([(2.9, -10), (2.9, -6), (4, -4), (8.2, 0.5), (9.8, 6), (8.6, 11), (5.5, 13.4), (0.1, 13.6)])
    p.add(flask, "ice", tone=-0.1)
    p.paint(box(40, 20, 40).at(0, 11.4, 0), "red")
    p.add(turned([(3.4, -10.8), (4, -10), (4, -9), (3.4, -8.4)]), "old_gold")
    p.add(turned([(2.7, -15), (3.1, -14), (2.5, -10.5)]), "pale_wood")
    p.add(ring(4.4, 0.9, 0.6).turn(x=80).at(0, -4.4, 0), "leather")
    heart = smooth([(0, 3.4), (-3.4, 0), (-3, -2.6), (-1.2, -2.9), (0, -1.6), (1.2, -2.9), (3, -2.6), (3.4, 0)])
    p.add(plate(heart, 3, puff=0.8).at(0.6, 6.4, 9), "gold")
    return p


def mastery():
    """A hammer on the anvil."""
    p = Piece(yaw=-24, pitch=16)
    p.add(plate([(-6.4, -2.2), (11, -2.2), (11, 2), (4.4, 5), (-3.6, 5), (-6.4, 2.6)], 9, bevel=0.6), "dark_iron", tone=0.12)
    p.add(tube([(-5, 1, 0), (-10.4, 0.6, 0), (-16.4, -1.6, 0)], [3.2, 2.7, 0.5]).size(1, 1, 1.3), "dark_iron", tone=0.16)
    p.paint(box(17.8, 1.5, 9.4).at(2.3, -1.8, 0), "iron", tone=0.12)
    p.add(turned([(3.6, 4), (3.2, 7), (4.4, 10), (0.1, 10)]), "dark_iron", tone=0.05)
    p.add(box(15, 3.6, 11, 0.8).at(-1, 11.6, 0), "dark_iron", tone=0.1)
    p.add(rod((-1, -7.2, 2), (13, -17.4, 4), 1.35), "wood")
    head = box(5.8, 9, 5.8, 0.7).turn(z=53).at(-1.8, -8, 2)
    p.add(head, "steel")
    p.add(plate([(0, -2.6), (0.7, -0.7), (2.6, 0), (0.7, 0.7), (0, 2.6), (-0.7, 0.7), (-2.6, 0), (-0.7, -0.7)], 1).at(-10.6, -7.4, 6), "ember", seam=False)
    return p


def arcana():
    """A burning skull."""
    p = Piece(yaw=16, pitch=-2)
    flame = smooth([(-8.6, 2), (-10.4, -6), (-7.2, -11), (-6.8, -16), (-3, -12.6), (0.6, -20), (3.4, -13), (7, -17), (7.8, -10), (10.6, -5), (8.6, 2)])
    p.add(plate(flame, 2, puff=5).at(0, 0, -5), "ember", tone=-0.08)
    skull = ball(8.4, 8, 8).melt(box(9.4, 7, 7, 2).at(0, 7, 2.4), 3)
    eyes = ball(2.6, 2.5, 4).at(3.6, 1.8, 7.2).mirror()
    nose = plate([(0, 3.8), (1.5, 6.8), (-1.5, 6.8)], 12).at(0, 0, 8)
    p.add(skull - eyes - nose, "bone", tone=-0.1)
    p.add(ball(1.7).at(3.5, 1.9, 6.2).mirror(), "ember")
    for x in (-3, -1, 1, 3):
        p.add(box(1.7, 3.2, 2, 0.5).at(x, 11, 5.4), "bone", tone=-0.1)
    return p


def fortune():
    """A gilded horseshoe."""
    p = Piece(yaw=-14, pitch=6)
    curve = [(-6, 13), (-10, 6), (-11, -2), (-7.4, -10), (0, -13), (7.4, -10), (11, -2), (10, 6), (6, 13)]
    p.add(tube(curve, 3.7).size(1, 1, 0.5), "gold", tone=-0.05)
    p.paint(tube(curve, 1.0).size(1, 1, 9), "gold", tone=-0.34)
    p.add(box(6.6, 3.4, 5, 0.6).at(-6, 13.4, 0) | box(6.6, 3.4, 5, 0.6).at(6, 13.4, 0), "gold")
    p.add(gem(3.2, 4.6, 6, 0.5).turn(x=-70).at(0, -13, 2.4), "emerald")
    return p


def _shoulders(p, metal, rim, sleeve, tone=0.06):
    """The game's armors all have them: a round one on each side, well clear of the chest, its rim along the bottom. A rim across its middle makes an eye of it."""
    for sx in (-1, 1):
        p.add(rod((sx * 11, 0, -1), (sx * 11.8, 6, -1), 2.7, 2.4), sleeve, tone=-0.12)
        cap = ball(5.3, 4.9, 5).at(sx * 11.4, -3, 1.4)
        p.add(cap, metal, tone=tone)
        p.paint((ball(5.6, 5.2, 9).at(sx * 11.4, -3, 1.4) - ball(5.8, 5.2, 12).at(sx * 11, -4.8, 1.4)), rim, tone=0.06)


def antlered():
    """Armor: a warden's plate of green old bronze, a stag's antlers on its shoulders and leaves for a skirt."""
    p = Piece(pitch=4)
    for sx in (-1, 1):
        p.add(horn([(sx * 9.6, -7, -1), (sx * 13, -10.4, -1), (sx * 15.8, -15, -1), (sx * 14.4, -21.4, -1)], 1.35, 0.75), "horn", tone=0.32)
        for a, b, c in (((10.8, -9), (10.4, -12.4), (11.4, -16.4)), ((14.8, -13), (18, -14), (19.6, -18))):
            p.add(horn([(sx * a[0], a[1], -1), (sx * b[0], b[1], -1), (sx * c[0], c[1], -1)], 1.05, 0.7), "horn", tone=0.26)
    p.add(plate([(-6, -7), (6, -7), (6.6, -1), (5.6, 7), (-5.6, 7), (-6.6, -1)], 5, puff=3), "verdigris", tone=0.12)
    p.paint(plate([(-7, 2.4), (0, 4.4), (7, 2.4), (7, 3.5), (0, 5.5), (-7, 3.5)], 40), "bronze", tone=0.0)
    p.add(ring(2.5, 0.95).at(0, -0.6, 5.8), "bronze", tone=0.16)
    p.add(ball(1.7, 1.7, 1.4).at(0, -0.6, 6), "emerald", tone=0.1, seam=False)
    _shoulders(p, "verdigris", "bronze", "leather")
    p.add(ball(4.2, 2.2, 4).at(0, -8.4, 1), "black")
    p.add(tube([(-5, -9.6, 2), (-3.6, -6.8, 4.6), (0, -5.6, 5.4), (3.6, -6.8, 4.6), (5, -9.6, 2)], 1.5), "fur", tone=0.12)
    for x, y, a, t in ((-6, 11.6, 16, 0.0), (6, 11.6, -16, -0.06), (-2.3, 13, 4, 0.12), (2.4, 13, -4, 0.04)):
        leaf = plate([(-2, -5), (2, -5), (2.9, -0.4), (0, 5.4), (-2.9, -0.4)], 1.6, bevel=1)
        p.add(leaf.turn(z=a).at(x, y, 2 + 0.8 * (abs(x) < 4)), "leaf", tone=t)
    p.add(box(12.6, 2.6, 8, 0.6).at(0, 7.6, 1), "leather", tone=0.12)
    p.add(box(3, 3, 2, 0.4).at(0, 7.6, 5.6), "bronze", tone=0.24)
    return p


def rimeguard():
    """Armor: frosted steel with a collar of white fur, ice grown up out of its shoulders."""
    p = Piece(pitch=4)
    for sx in (-1, 1):
        for x, y, h, a, t in ((13.6, -5, 9, 30, -0.1), (9.8, -6, 13, 8, 0.0)):
            p.add(shard(2.2, h, 4).turn(z=sx * a).at(sx * x, y, -0.6 + (x < 10)), "ice", tone=t)
    for x, y, a, t in ((-5.2, 11.4, 14, 0.02), (5.2, 11.4, -14, -0.06), (0, 12.2, 0, 0.1)):
        p.add(plate([(-2.5, -5), (2.5, -5), (3.2, 4), (1.2, 3), (0, 5.4), (-1.4, 3.2), (-3.2, 4.4)], 2).turn(z=a).at(x, y, 1.4 + (x == 0)), "cloth_blue", tone=t)
    p.add(plate([(-6, -7), (6, -7), (6.6, -1), (5.4, 7), (-5.4, 7), (-6.6, -1)], 5, puff=3), "steel", tone=-0.04)
    p.paint(plate([(-1, -9), (1, -9), (1, 9), (-1, 9)], 40), "steel", tone=0.06)
    p.add(gem(2.6, 4, 6, 0.5).turn(x=-70).at(0, 1.4, 6.4), "sapphire", tone=0.06)
    _shoulders(p, "steel", "ice", "cloth_blue", -0.06)
    p.add(ball(3.6, 2, 4).at(0, -8.8, 1), "black")
    p.add(tube([(-6, -9.4, 1.4), (-5, -6.4, 4), (0, -4.4, 5.6), (5, -6.4, 4), (6, -9.4, 1.4)], [1.8, 2.2, 2.1, 2.2, 1.8]), "white", tone=-0.08)
    p.add(box(12, 2.4, 8, 0.6).at(0, 7.4, 1), "leather", tone=0.02)
    p.add(box(3, 3, 2, 0.4).at(0, 7.4, 5.6), "steel", tone=0.1)
    return p


def chain_hook():
    """Skill: a barbed hook flung out on its chain."""
    p = Piece(fit=25, yaw=-8, pitch=4)
    p.add(tube([(3, -5, 0), (4.4, 3, 0), (0.6, 10.6, 0), (-7, 11.8, 0), (-12.4, 6.4, 0), (-12.6, -1, 0)], [2.6, 3.4, 3.7, 3.5, 2.9, 2]), "iron", tone=-0.06)
    p.add(plate([(-13.4, -12.4), (-9, -2.4), (-8.8, 1.4), (-15.6, 1.4), (-16, -2.6)], 3.6, bevel=1.8), "steel", tone=0.02)
    p.add(plate([(-10.4, -3.6), (-3.6, -0.4), (-9.4, 2.8)], 3, bevel=1.2), "steel", tone=-0.06)  # The barb, clean: with blood on it, it's a lipstick.
    p.add(box(7.6, 3.8, 6, 0.6).turn(z=-8).at(2.8, -6, 0), "old_gold", tone=0.06)
    for i, link in enumerate((ring(3.1, 1.5).size(0.9, 1.3, 1), box(3.2, 9, 2.6, 1))):  # One link facing the viewer, the next on edge.
        p.add(link.turn(z=45).at(5.6 + 5.2 * i, -11.4 - 5 * i, 1.4 * i), "cast_iron", tone=0.12 + 0.14 * i)
    return p


def frost_nova():
    """Skill: ice bursting out all ways from one bright heart."""
    p = Piece(fit=25)
    for i in range(10):
        a, long = 36 * i + 6, 15.6 if i % 2 == 0 else 10.4
        spike = plate([(-3.4, -4.4), (0, -long), (3.4, -4.4), (0, 0)] if i % 2 == 0 else [(-2.4, -4), (0, -long), (2.4, -4), (0, 0)], 4, bevel=2)
        p.add(spike.turn(z=a).at(0, 0, 1.6 * (i % 2 == 0)), "ice", tone=-0.04 if i % 2 == 0 else -0.24)
    p.add(gem(4.2, 5, 6, 0.6).turn(x=-80).at(0, 0, 4), "ice", tone=-0.04)
    p.paint(ball(1.5, 1.5, 30), "white", tone=0.4)
    return p


BOLT = ("....cw", "...cwb", "..cwb.", ".cwwwb", "..dwwb", "..cwb.", ".cwb..", ".wb...")
SPARK = ("..cwb", ".cwb.", "cwwwb", ".dwb.", ".cwb.", ".wb..", "cw...", "w....")


def thunder_maul():
    """Skill: a great maul called down with the lightning."""
    p = Piece(spot=(0.4, -1.2, 1.42))
    lean = lambda shape: shape.turn(y=-26).turn(z=-28).at(1, 2, 0)
    p.add(lean(rod((0, -2, 0), (0, 17, 0), 1.7)), "wood", tone=0.06)
    p.add(lean(ball(2.3).at(0, 17.4, 0)), "old_gold", tone=0.1)
    p.add(lean(box(18, 10.4, 10, 1.2).at(0, -4.6, 0)), "dark_iron", tone=0.16)
    for x in (-6.4, 6.4):
        p.add(lean(box(2.6, 11.6, 11.2, 0.5).at(x, -4.6, 0)), "old_gold", tone=0.06)
    for at, rows in (((-7, -19.4, 9), BOLT), ((13, -1.4, 9), SPARK)):
        p.stamp(at, rows, {"w": ("blue_fire", 5), "c": ("blue_fire", 4), "b": ("blue_fire", 2), "d": ("blue_fire", 1)})
    p.lamp((-9, -6, 10), 15, "blue_fire", 1.1, tone=2)
    return p


# --- Marks -------------------------------------------------------------------------------------------------------------

FLAME = (
    ".....1....",
    "....11....",
    "....121...",
    "...1221..1",
    "1..12221.1",
    "11.2232111",
    "1212332221",
    "1222343221",
    "1224344321",
    "0224354320",
    ".02345420.",
    "..002200..")


def streak():
    """The flame beside a task's streak. So small that it's set pixel by pixel, in tones of ember: sculpted, its foot is cut off flat and it goes pale."""
    im = Image.new("RGBA", (12, 14))
    for y, row in enumerate(FLAME, 1):
        for x, tone in enumerate(row, 1):
            if tone != ".":
                im.putpixel((x, y), (*map(int, MATERIALS["ember"].tones[int(tone)]), 255))
    return outlined(im)


LOCK = (
    "..sSSSss..",
    ".sS....sm.",
    ".sS....sm.",
    ".sS....sm.",
    "GggggggggG",
    "gbbbbbbbbn",
    "gbbbkkbbbn",
    "gbbbkkbbbn",
    "gbbbkkbbnn",
    "gbbbbbbbnn",
    "bnnnnnnnnd")


def lock():
    """The padlock on what isn't open yet. Set pixel by pixel, as the flame is."""
    inks = {"s": ("steel", 2), "S": ("steel", 4), "m": ("steel", 1), "G": ("old_gold", 5), "g": ("old_gold", 4), "b": ("old_gold", 3), "n": ("old_gold", 2), "d": ("old_gold", 1), "k": ("iron", 0)}
    im = Image.new("RGBA", (12, 13))
    for y, row in enumerate(LOCK, 1):
        for x, ink in enumerate(row, 1):
            if ink != ".":
                material, tone = inks[ink]
                im.putpixel((x, y), (*map(int, MATERIALS[material].tones[tone]), 255))
    return outlined(im)


def pin():
    """The push pin beside a pinned task, stuck in at a slant."""
    p = Piece(16)
    for shape, material, tone in (
            (rod((0, 4, 0), (0, 15, 0), 1.5, 1), "steel", 0.2),
            (ball(8.4, 2.7, 8.4).at(0, 3, 0), "red", 0),
            (rod((0, 2, 0), (0, -7, 0), 4.2, 4.6), "red", 0),
            (ball(7, 2.6, 7).at(0, -8, 0), "red", 0.1)):
        p.add(shape.turn(z=35), material, tone=tone)
    return p


# --- Scenery ----------------------------------------------------------------------------------------------------------

def barrel():
    """A banded barrel with a bung."""
    p = Piece((36, 44), fit=41, pitch=20, ground=True, kind="props")
    outline = [(9, -14), (10.6, -9), (11.6, -3), (11.6, 3), (10.6, 9), (9, 14)]
    p.add(turned(outline) - turned([(7.6, -16), (7.6, -12.4)]), "wood", tone=0.04)
    for i in range(12):
        a = 2 * math.pi * i / 12
        p.paint(box(0.7, 40, 30).at(0, 0, 15).turn(y=math.degrees(a)), "wood", tone=-0.3)
    for y, r in ((-10.4, 10.7), (-4.2, 11.8), (4.2, 11.8), (10.4, 10.7)):
        p.add(turned([(r, y - 1.1), (r + 0.5, y - 0.8), (r + 0.5, y + 0.8), (r, y + 1.1)]), "dark_iron")
    p.add(ball(1.7).at(2, 0.2, 11.6), "pale_wood")
    return p


def gravestone(pale=False):
    """A leaning grave, mossed over, its cross worn. `pale`: lighter stone, and a wider cut that shows its floor."""
    p = Piece((40, 44), fit=40, yaw=-22, pitch=14, ground=True, kind="props", stains=0.35)
    slab = plate([(-9, 14), (-9, -6), (-7.6, -11), (-4, -14), (0, -15), (4, -14), (7.6, -11), (9, -6), (9, 14)], 6, bevel=0.8)
    chip = ball(4).at(9.4, -10, 1)
    p.add((slab - chip).turn(z=-5), "stone", tone=0.32 if pale else 0.14)
    face = lambda shape: (shape & box(40, 40, 20).at(0, 0, 10)).turn(z=-5)
    cross = box(3, 12, 30).at(0, -3.6, 0) | box(9.4, 3, 30).at(0, -5.4, 0) if pale else box(2.2, 11.4, 30).at(0, -4, 0) | box(8.6, 2.2, 30).at(0, -5.8, 0)
    p.carve(face(cross), deep=not pale)
    for y, w in ((5.2, 9), (8.2, 6)) if pale else ((4.8, 9), (7.8, 6)):  # What's left of a name.
        p.carve(face(box(w, 1.05, 30).at(0, y, 0)), deep=not pale)
    p.carve(face(tube([(9.4, -3), (6.6, -1.6), (6.4, 0.6)], 0.5, 0.4).size(1, 1, 30)), deep=not pale)
    p.add(box(23, 4.4, 11, 1).at(0, 14, 0), "stone", tone=0.08)
    p.overgrow(0.52, 1)
    for x, z, lean in ((-12, 4, -2.4), (-10.6, 5, 0.6), (11, 5, 2.6), (9.6, 6, -0.4), (12.4, 4, 1)):
        p.add(tube([(x, 16.4, z), (x + lean * 0.4, 12.4, z), (x + lean, 9.4, z)], 0.8, 0.3), "moss", tone=0.16, seam=False)
    return p


def gravestone_pale():
    return gravestone(pale=True)


def cauldron():
    """A cauldron bubbling over a small fire."""
    p = Piece((48, 48), fit=46, pitch=16, ground=True, kind="props")
    p.vessel([(10.6, -7.4), (9.8, -4.8), (12.4, -1), (12.6, 3), (10, 8), (5, 10.4), (0.1, 10.8)], (0, 0, 0), "cast_iron", "emerald", ("bubble",) * 5, tone=0.08, wall=1.4, hot=1.0)
    for a in (-52, 52, 180):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        p.add(rod((7.4 * s, 7.4, 7.4 * c), (9.4 * s, 15, 9.4 * c), 1.6, 1.1), "cast_iron")
    p.add(ring(2.6, 0.8).turn(y=70).at(-12.6, -1.4, 3) | ring(2.6, 0.8).turn(y=-70).at(12.6, -1.4, 3), "cast_iron", tone=0.16)
    for a, b in (((-10, 16.4, 3), (6, 14.6, -3)), ((10, 16.4, 3), (-6, 14.8, -3)), ((0, 16.6, 8), (0, 14.4, -5))):
        p.add(rod(a, b, 1.7), "wood", tone=-0.06)
    p.fire((0, 16.4, 4), 15, 9.6, 6, glow=0)
    p.lamp((0, 15, 7), 11, "ember", 1.5, tone=-4)  # Close under it, so the light keeps to the curve of its belly.
    return p


# --- Creatures: a function of the frame -------------------------------------------------------------------------------

def mimic(frame=0):
    """A treasure chest that bites: it rears up, gapes and snaps shut to the left."""
    gape = (16, 12, 30, 54, 66, 40, 4, 10)[frame]
    lunge = (0, 1, 2.4, 1, -3, -7, -6, -2)[frame]
    lift = (0, 0.6, 1.2, -2, -4, -2, 0.6, 0)[frame]
    lean = (0, 3, 8, 4, -5, -9, -4, 0)[frame]
    p = Piece((64, 64), yaw=52, pitch=16, ground=True, kind="creatures", spot=(0, -6, 0.62), nicks=False)
    def body(shape):
        return shape.turn(x=lean).at(0, lift, -lunge)
    def lid(shape):
        return body(shape.at(0, 0, 6.5).turn(x=gape).at(0, -5, -6.5))
    p.add(body(box(22, 10, 13, 0.6)), "wood", lies="xz")
    p.add(body(box(2.8, 10.8, 13.8, 0.3).at(8.6, 0, 0).mirror() | box(22.6, 1.8, 13.8, 0.3).at(0, -4.4, 0)), "old_gold")
    dome = rod((-11, 0, 0), (11, 0, 0), 6.6) & box(22, 14, 14).at(0, -7, 0)
    hoop = (rod((-11, 0, 0), (11, 0, 0), 7.2) & box(24, 16, 16).at(0, -8, 0)) & box(2.8, 40, 40).at(8.6, 0, 0).mirror() - rod((-11, 0, 0), (11, 0, 0), 5.4)
    p.add(lid(dome - (rod((-9.6, 0, 0), (9.6, 0, 0), 5.2) & box(19.4, 20, 20))), "wood")
    p.add(lid(hoop | box(22.6, 1.6, 13.8, 0.3).at(0, -0.6, 0) - box(19, 5, 10.6)), "old_gold")
    p.add(body(box(19, 1, 10).at(0, -4.6, 0)), "blood", tone=-0.2)
    for i in range(5):
        x = -8 + 4 * i
        p.add(body(cone(1.7, 4.2).at(x, -4.6, 5.6)), "bone")
        p.add(lid(cone(1.6, 3.8).turn(z=180).at(x + 1.4 if i < 4 else x, -0.4, 5.6)), "bone")
    for z in (-2, 2):
        p.add(body(cone(1.5, 3.6).at(-9.6, -4.6, z)), "bone")
    wag = (0, 1, 1.6, -1, -2, -1, 1, 1)[frame]
    if gape > 6:
        tongue = tube([(0, -4, -2), (1, -5.6, 5), (1.6 + wag, -3.4, 9.4), (1 + wag, 1.4, 10.4), (2 + wag * 1.6, 5, 11.6)], 2, 1.3)
        p.add(body(tongue), "blood", tone=0.05)
    p.add(lid(ball(2.2).at(4, -5.6, 3.6).mirror()), "ember", tone=-0.1)
    p.add(lid(ball(0.8, 1.5, 0.8).at(4, -6.2, 5.6).mirror()), "black", seam=False)
    for x, z in ((8, 5), (-8, 5), (8, -5), (-8, -5)):
        p.add((rod((x, 5 + lift, z - lunge), (x * 1.16, 9.6, z * 1.1 - lunge * 0.7), 1.7, 1.3)), "old_gold")
    return p


FRAMES = {"mimic": 8, "flying_book": BEATS}  # Those that move, and in how many frames.

TECHNIQUES = (sharpen, iron_hide, plunder, keen_eye, focus, butcher, quick_mind, rhythm, tenacity, mastery, arcana, fortune)

ARMORS = (antlered, rimeguard)
SKILLS = (chain_hook, frost_nova, thunder_maul)

PIECES = {f.__name__: f for f in (*TECHNIQUES, *ARMORS, *SKILLS, streak, pin, lock, barrel, gravestone, gravestone_pale, cauldron, mimic, *CAMP, cozy_tent, coast, starfallen, suit, stride, demon, flying_book)}
PIECES |= HOLIDAYS
PIECES |= {f"crest_{name}": f for name, f in (CRESTS | VERSIONS).items()}
PIECES |= {f"land_{land}": lambda paint=paint: whole(paint()) for land, paint in LANDS.items()}
DRAWN = {**{name: "icons" for name in HOLIDAYS}, **{f"crest_{name}": "crests" for name in CRESTS | VERSIONS}, **{f"land_{land}": "lands" for land in LANDS}, "coast": "lands", "tent": "props", "cozy_tent": "props", "starfallen": "icons", "streak": "icons", "lock": "icons", "suit": "creatures", "stride": "creatures", "demon": "creatures", "flying_book": "props"}  # Those that come as a finished picture, and their kind.
