"""The forge's small pictures of the holidays, for their days in Past pages: named after Talk's holidays.

At 14x14 with the outline, everything is set pixel by pixel in the forge's tones, as the Ledger's flame is. See forge.py.
"""

from PIL import Image

from forge import MATERIALS
from forge_draw import outlined

# A letter's color: a material and which of its tones.
INKS = {
    "k": ("black", 1), "K": ("black", 3), "e": ("black", 4),
    "g": ("leaf", 1), "G": ("leaf", 3), "L": ("leaf", 4), "h": ("leaf", 2),
    "o": ("ember", 1), "O": ("ember", 2), "Q": ("ember", 3), "q": ("ember", 4),
    "d": ("red", 1), "r": ("red", 3), "R": ("red", 4), "P": ("red", 5),
    "y": ("gold", 2), "Y": ("gold", 3), "z": ("gold", 4), "Z": ("gold", 5),
    "w": ("wood", 1), "W": ("wood", 2), "x": ("wood", 3), "X": ("wood", 4),
    "b": ("bone", 2), "B": ("bone", 4), "n": ("bone", 3),
    "s": ("white", 1), "S": ("white", 3), "T": ("white", 4),
    "i": ("ice", 2), "I": ("ice", 3), "j": ("ice", 4), "J": ("ice", 5),
    "v": ("violet", 2), "V": ("violet", 3), "u": ("violet", 4), "U": ("violet", 5),
}

ROWS = {
    "new_year": (  # a firework
        ".....z......",
        ".r...Z...i..",
        "..R..z..I...",
        "...P...j....",
        "............",
        "zZz..T..zZz.",
        "............",
        "...j...P....",
        "..I..z..R...",
        ".i...Z...r..",
        ".....z......"),
    "valentine": (  # a rose
        "...rRRr.....",
        "..rRPrRr....",
        "..RrdRrd....",
        "..rRrdrd....",
        "..drrrdd....",
        "...gddg.....",
        "....Gg..GL..",
        ".LG.Gg.GLg..",
        "..GgGgGg....",
        "...gGg......",
        "....Gg......",
        "....Gg......"),
    "april_fools": (  # a fool's cap, three horns with bells
        ".....zy.....",
        ".....Zy.....",
        ".....Gg.....",
        ".uu.GGLg.RR.",
        "uVVuGLGgRrrR",
        "VvVVVGGrrrdr",
        "V..VVVrrr..r",
        "zy.VVVrrr.zy",
        "Zy.vVVrrd.Zy",
        "...zZzzZy...",
        "...yYyyYy..."),
    "easter": (  # a painted egg
        "...Vuu....",
        "..uuuuu...",
        ".uuuuuuV..",
        ".zuzuzuz..",
        "uzzzzzzzV.",
        "SSSSSSSSs.",
        "SISISISIs.",
        "SSSSSSSSs.",
        "uzzzzzzyV.",
        ".uzuzuzV..",
        ".VuuuuVv..",
        "...VVVv..."),
    "solstice_summer": (  # a sunflower on its stem
        "...zz.zz...",
        ".zzYz.zYzz.",
        ".zYxWWWxYz.",
        "..xWwXwWx..",
        "zzWwXwXwWzY",
        ".zWXwwwXWY.",
        "..xWwXwWx..",
        ".zYxWWWxYy.",
        ".zyYy.yYyy.",
        "...y.G.y.L.",
        "..LG.GgGg..",
        "...gGG....."),
    "halloween": (  # a carved pumpkin
        "......GL....",
        ".....hG.....",
        "..OOQQOOOo..",
        ".OQQOQQOOOo.",
        "OQqkOQQkkOOo",
        "OQkkOQOkkkOo",
        "OQOOOkOOOOOo",
        "OQkOOOOOkOoo",
        ".OkkkOkkkOo.",
        "..OOkkkOOo..",
        "...ooOooo..."),
    "thanksgiving": (  # a drumstick
        "...xXXXx....",
        "..xXqXXxx...",
        ".xXqXXxxxw..",
        ".xXXXxxxxW..",
        ".xXXxxxxWw..",
        ".xxxxxxWWw..",
        "..xxxxWWw...",
        "...wxWWwnn..",
        "....www.nBn.",
        ".........nBB",
        ".........BBn",
        "..........B."),
    "solstice_winter": (  # a snowflake
        ".....j.....",
        "...I.j.I...",
        ".I..IjI..I.",
        "..I..j..I..",
        ".I.I.j.I.I.",
        "jjjjjJjjjjj",
        ".I.I.j.I.I.",
        "..I..j..I..",
        ".I..IjI..I.",
        "...I.j.I...",
        ".....j....."),
    "christmas_eve": (  # a stocking
        "...TTTTTTs.",
        "...TTTTTss.",
        "....rRrrd..",
        "....rRrrd..",
        "....rRrrd..",
        "....rRrrd..",
        "...rRRrrd..",
        ".rRRRrrrd..",
        "TTRrrrrTs..",
        "TTrrrrdTs..",
        ".sddddd...."),
    "christmas": (  # a fir with a star
        ".....Z.....",
        "....zZz....",
        ".....L.....",
        "....LGh....",
        "...LGGhg...",
        "....LGh....",
        "...LRGhg...",
        "..LGGGZhg..",
        "...LGGhg...",
        "..LZGGRhg..",
        ".LGGGGGhhg.",
        ".....W....."),
    "new_year_eve": (  # an hourglass, its sand run out
        "yYzZzYYy",
        ".yYYYYy.",
        ".j....i.",
        ".j....i.",
        "..j..i..",
        "...ji...",
        "..j.zi..",
        ".j..z.i.",
        ".jzZzzi.",
        ".zZzzyY.",
        ".yYYYYy.",
        "yYzZzYYy"),
    "friday_13": (  # a black cat
        ".e.......e.",
        ".KK.....KK.",
        ".KvK...KvK.",
        ".KKKeeeKKK.",
        "eKKKKKKKKKk",
        "eZZKKKKKZZk",
        "KZkZKKKZkZk",
        "eKZKKPKKZKk",
        ".KKKkKkKKk.",
        "..KKKKKkk..",
        "...kkkkk..."),
}


def drawn(name):
    rows = ROWS[name]
    im = Image.new("RGBA", (14, 14))
    left, top = (14 - len(rows[0])) // 2, (14 - len(rows)) // 2
    for y, row in enumerate(rows, top):
        for x, ink in enumerate(row, left):
            if ink != ".":
                material, tone = INKS[ink]
                im.putpixel((x, y), (*MATERIALS[material].tones[tone], 255))
    return outlined(im)


HOLIDAYS = {f"day_{name}": lambda name=name: drawn(name) for name in ROWS}
