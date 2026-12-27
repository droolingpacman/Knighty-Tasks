"""The knight's tent in the camp, later on: the same one, grown cozy. A sample, not in the game.

It's drawn over the tent he has (camp.py's), whose canvas, poles, ropes and patch stay as they are. New: both flaps tied back, a lantern, a cot with a
blanket and pillow, a floor, a rug, a band round the cap, and his shield by the door. Where it stands in the camp: 4 further left, its foot where the
old one's is, and the grass kept off columns 172 to 212.
"""

import math

import numpy as np
from PIL import Image

import camp
from forge import MATERIALS
from forge_draw import Sheet, outlined

W, H, M = 84, 61, (4, 0)  # The picture's size, and where the old tent's corner lies in it: coordinates here are the old one's.


def _now():
    """The tent as it is, on the new picture's size."""
    im = Image.new("RGBA", (W, H))
    im.paste(camp.tent(), M)
    return im


def P(s, points, tone, material=None):
    s.plane(points, tone, material, only=False, rough=False)


def sheet(m):
    s = Sheet(W, H, m, rough=0)
    s.move = M
    return s




def inside():
    """The lamplit back wall and a floor of planks, in the shape of the mouth."""
    s = sheet("lamplit")
    hole = [(33.4, 16), (36, 18), (51, 40), (52, 54), (17, 54), (18.6, 38), (28, 27)]
    P(s, hole, 1)
    lamp = (33.6, 30.5)
    for r, t in ((18, 2), (11.6, 3), (7.4, 4), (4.4, 5)):
        ring = [
            (lamp[0] + r * 1.0 * math.cos(a) * (1 + 0.07 * math.sin(5 * a)), lamp[1] + r * 0.98 * math.sin(a) * (1 + 0.07 * math.cos(4 * a)))
            for a in np.linspace(0, 2 * math.pi, 26)[:-1]
        ]
        s.plane(ring, t, rough=False)
    # the back wall's seams and the ridge going back
    for x0, x1 in ((33, 26), (34, 31), (36, 38), (37, 44)):
        s.line([(x0, 20), (x1, 44)], 2 if x0 < 37 else 1)
    # floor of planks
    P(s, [(18, 47), (51.6, 47), (52, 54), (17, 54)], 1)
    for y, t in ((48, 2), (50, 3), (52, 2)):
        s.line([(18.5, y), (51, y)], t)
    for x, y in ((24, 49), (33, 51), (44, 49), (29, 53), (47, 53)):
        s.line([(x, y), (x, y + 1)], 0)
    return s


def bed(s):
    """A low cot, and a blanket turned down at the top."""
    P(s, [(23, 46), (50, 46), (50, 48), (23, 48)], 1, "tent_floor")
    s.line([(23, 46), (50, 46)], 3, "tent_floor")
    for x in (24,):
        s.line([(x, 42), (x, 51)], 3, "tent_floor")
        s.line([(x + 1, 43), (x + 1, 51)], 1, "tent_floor")
    P(s, [(26, 43), (47, 43), (47, 46), (26, 46)], 2, "sail")
    s.line([(26, 45), (47, 45)], 1, "sail")
    P(s, [(25.6, 43.6), (26, 41.6), (27.6, 40.6), (31, 40.6), (32.6, 41.8), (32.4, 44), (26.4, 44.4)], 4, "sail")
    s.line([(27, 41), (31, 41)], 5, "sail")
    s.line([(26, 42), (30, 42)], 5, "sail")
    s.line([(26, 44), (32, 44)], 2, "sail")
    P(
        s,
        [
            (33, 42),
            (35, 40.4),
            (39, 39.4),
            (43, 39.6),
            (46.4, 41),
            (48, 44),
            (48, 48),
            (45.6, 47.4),
            (43, 48.6),
            (39.6, 47.6),
            (36.6, 48.8),
            (33, 47.6),
        ],
        2,
        "wool_red",
    )
    P(s, [(33.6, 42), (36, 40.4), (39, 39.6), (43, 39.8), (46, 41.4), (45, 43), (40, 43.4), (36, 44), (34, 45)], 3, "wool_red")
    s.line([(36, 40), (42, 40)], 4, "wool_red")
    s.line([(35, 41), (38, 41)], 4, "wool_red")
    P(s, [(33, 42.6), (35, 41), (36, 41.6), (35, 44), (35, 47.6), (33, 47.6)], 3, "faded")
    s.line([(35, 42), (34, 44), (34, 47)], 3, "old_gold")
    s.line([(39, 44), (38.4, 47)], 1, "wool_red")
    s.line([(43, 43), (43.4, 47)], 1, "wool_red")


def lamp(s):
    """A small lantern hung from the ridge."""
    s.line([(34, 18), (34, 22)], 0, "lamplit")
    s.line([(33, 22), (33, 24)], 1, "old_gold")
    s.dots([(34, 22)], 1, "old_gold")
    s.line([(32, 25), (34, 25)], 2, "old_gold")
    s.line([(31, 26), (35, 26)], 3, "old_gold")
    P(s, [(31, 27), (36, 27), (36, 31), (31, 31)], 3, "ember")
    P(s, [(32, 27), (35, 27), (35, 31), (32, 31)], 4, "ember")
    s.line([(33, 28), (33, 30)], 5, "ember")
    s.dots([(32, 28), (32, 29)], 5, "ember")
    s.line([(31, 31), (35, 31)], 2, "old_gold")
    s.line([(32, 32), (34, 32)], 1, "old_gold")


def rug():
    """Woven, faded and trodden: its near edge worn."""
    s = sheet("faded")
    P(
        s,
        [(24, 51), (46, 51), (48, 54), (50.4, 57.4), (47, 58.6), (43, 58), (39, 58.8), (33, 57.8), (28, 58.8), (24, 58.4), (18.6, 58.4), (21, 55)],
        2,
    )
    P(s, [(24, 51), (46, 51), (47.4, 54), (22, 54)], 3)
    s.line([(29, 51), (39, 51)], 4)
    s.line([(28, 52), (38, 52)], 4)
    s.line([(20.4, 56), (49, 56)], 3, "old_gold")
    s.dots([(27, 56), (34, 56), (41, 56), (45, 56), (46, 56)], 2, "old_gold")  # One stripe, worn through in places.
    for x in (24, 30, 36, 42):
        s.dots([(x, 53), (x + 1, 52), (x + 2, 53), (x + 1, 54)], 1)
        s.dots([(x + 1, 53)], 4, "old_gold")
    s.dots([(29, 57), (30, 57), (38, 57)], 1)
    s.shade([(46, 50), (50, 50), (53, 59), (48, 59)], -1)
    a = np.array(outlined(s.image()))
    a[M[1] + 47 : M[1] + 51, M[0] + 24 : M[0] + 46] = (0, 0, 0, 0)
    im = np.array(s.image())[..., 3] > 0
    edge = (a[..., 3] > 0) & ~im
    yy = np.mgrid[:H, :W][0]
    a[edge & (yy >= M[1] + 57)] = (*MATERIALS["faded"].tones[0], 255)
    for x, t in ((20, 1), (22, 0), (26, 1), (28, 1), (31, 0), (35, 1), (38, 1), (41, 0), (45, 1), (47, 0)):
        a[M[1] + 59, M[0] + x] = (*MATERIALS["rope"].tones[t], 255)
    return Image.fromarray(a)


def pole(s):
    """The front pole, as it always stood."""
    P(s, [(46, 38), (52, 38), (52, 47), (47, 47)], 1, "lamplit")
    for x, t in ((35, 1), (34, 2), (33, 3)):
        s.line([(x, 17), (x + 7, 33), (x + 13.4, 51)], t, "rope")
    s.line([(36, 18), (43, 33), (49.4, 51)], 0, "lamplit")


def drapes():
    """Both flaps, swept back and tied."""
    s = sheet("sail")
    # left: his own canvas to the edge of the mouth, then swept back into the tie
    P(s, [(31, 17), (32.6, 17), (29.6, 25), (25, 32), (20.4, 38), (17.6, 39), (15.4, 37), (15.6, 35), (22, 29), (27.4, 23)], 4)
    P(s, [(31.6, 18), (32.6, 17), (29.6, 25), (25, 32), (20.4, 38), (19, 38), (24, 31), (28.4, 24.6)], 2)
    P(s, [(20, 31.6), (23, 29), (24, 30), (18.6, 38), (17.4, 38)], 5)
    P(s, [(16, 35), (19, 33), (17, 38), (16, 37.4)], 3)
    # gathered at the cord, then loose, its hem uneven: folds that fan out from it
    P(
        s,
        [
            (17, 37.6),
            (20, 37.6),
            (19.8, 41),
            (22.6, 45),
            (24.4, 50),
            (22.6, 53),
            (20, 51.8),
            (17.6, 54.6),
            (14.6, 52.6),
            (12, 53.4),
            (12.4, 48),
            (16.4, 41.4),
        ],
        3,
    )
    P(s, [(17.4, 41), (18.4, 41), (18, 46), (16.6, 53.6), (14.6, 52.6), (12.4, 53), (13, 48)], 4)
    s.line([(17.4, 41), (15, 46), (14, 51)], 5)
    P(s, [(18.6, 41.6), (19.4, 41.6), (21, 46.6), (20.4, 51.6), (18.4, 53), (19.4, 47)], 4)
    s.line([(18, 42), (18, 47), (17, 53)], 1)
    s.line([(19.6, 41), (22, 46.6), (21.8, 52)], 1)
    # right: the same from under the roof's edge, in its shade
    P(s, [(37, 19), (38.6, 20), (45, 28.6), (53, 39.4), (50.6, 41), (46, 36), (41, 27.6)], 1)
    s.line([(38.4, 21.4), (43, 28.4), (48, 35), (52, 40)], 2)
    P(
        s,
        [
            (50.6, 39.6),
            (53.4, 39.6),
            (53.2, 43),
            (56.6, 47),
            (58, 51.6),
            (56, 53.6),
            (53.8, 52.4),
            (51.6, 54.6),
            (49.4, 52.4),
            (47.4, 52.6),
            (48.2, 47),
            (51, 43),
        ],
        2,
    )
    P(s, [(51, 42.6), (51.8, 42.6), (50.8, 47), (50, 52.4), (47.6, 52.4), (48.6, 47)], 4)
    P(s, [(52.4, 43), (54, 47), (53.4, 52), (52, 53.6), (52, 48)], 3)
    s.line([(51.8, 43), (51.4, 48), (51, 53)], 1)
    s.line([(52.8, 43), (55, 48), (54.8, 52)], 1)
    s.line([(53.2, 43), (56.6, 48), (57, 52)], 0)
    # the cords, pulled up toward the poles
    for q in ([(16.4, 39.6), (20, 38.6)], [(50.4, 40.4), (53.4, 41.4)]):
        s.line(q, 3, "rope")
        s.line([(x, y + 1) for x, y in q], 0, "rope")
    s.line([(20, 40), (20.6, 42)], 3, "rope")
    s.line([(50.4, 42), (50, 43)], 2, "rope")
    # the lamp on the edges that face it
    s.line([(23, 46), (24, 50)], 4, "lamplit")
    s.line([(48, 47), (47.4, 51)], 4, "lamplit")
    a = np.array(s.image())
    out = np.array(outlined(s.image()))
    # Inked where it stands before the mouth or the night; it runs on from the canvas behind it.
    hole = np.array(inside().image())[..., 3] > 0
    add = (out[..., 3] > 0) & (a[..., 3] == 0)
    yy, xx = np.mgrid[:H, :W]
    out[add & ~(hole | (yy > M[1] + 39))] = 0
    out[(yy < M[1] + 35) & ~hole & (np.array(_now())[..., 3] > 0)] = 0  # His own canvas stays.
    return Image.fromarray(out)


def dress(im):
    """What's new on its canvas: a faded band round the cap, and stitches round the patch."""
    a = np.array(im)

    def put(x, y, m, t):
        a[M[1] + y, M[0] + x] = (*(MATERIALS[m].tones[t] if m else (6, 5, 9)), 255)

    # the cap's ragged edge gets a red band, cut in scallops
    for x in range(26, 53):
        y = round(13.4 + 0.13 * (x - 26) if x < 35 else 15.4 - (x - 35) * 0.17 + 1.5 * math.sin(math.pi * (x - 35) / 18))
        lit = 1 if x < 35 else 0 if x < 46 else -1
        for k in (1, 2):
            a[M[1] + y - k, M[0] + x] = (
                (*MATERIALS["sail"].tones[4 if x < 35 else 2], 255)
                if a[M[1] + y - k, M[0] + x, :3].sum() < 40 and 28 < x < 50 and x != 34 and x != 35
                else a[M[1] + y - k, M[0] + x]
            )
        if a[M[1] + y, M[0] + x, 3] == 0 or 0 in a[M[1] + y : M[1] + y + 3, M[0] + x - 1 : M[0] + x + 2, 3]:
            continue
        fold = x in (29, 33, 39, 44, 49)
        t = 2 + (lit > 0) - fold
        put(x, y, "faded", min(4, t + 1))
        put(x, y + 1, "faded", t)
        put(x, y + 2, None, 0)
        if a[M[1] + y + 3, M[0] + x, :3].sum() > 150:
            put(x, y + 3, "sail", 1)
    # stitches round the old patch
    for x, y in ((52, 26), (54, 30), (56, 26), (58, 30)):
        put(x, y, "sail", 4)
    return Image.fromarray(a)


def shield():
    """His shield, against the flap: oak boards, an iron rim and boss."""
    s = sheet("steel")
    c = lambda r, x=13.4, y=48.4: [(x + r * 0.88 * math.cos(t), y + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 25)[:-1]]
    P(s, c(5.9), 1)
    P(s, c(4.6), 2, "verdigris")
    s.shade([(13.4, 40), (20, 40), (20, 56), (13.4, 56)], -1, "verdigris")
    s.line([(13, 44), (13, 53)], 3, "old_gold")
    s.line([(9, 48), (17, 48)], 3, "old_gold")
    s.line([(8, 47), (9, 45), (11, 43), (14, 43)], 3)
    s.line([(17, 45), (18, 48), (17, 51)], 1)
    s.line([(11, 53), (15, 53)], 1)
    P(s, c(1.8), 3)
    s.dots([(12, 47), (13, 47)], 5)
    s.dots([(14, 49), (13, 49)], 1)
    return outlined(s.image())


def cozy_tent():
    """The whole tent."""
    im = dress(_now())
    s = inside()
    bed(s)
    pole(s)
    lamp(s)
    im.alpha_composite(s.image())
    im.alpha_composite(drapes())
    im.alpha_composite(rug())
    im.alpha_composite(shield())
    return im
