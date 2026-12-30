"""Makes the borders of the days around a holiday in Past pages, drawn in code.

    python3 tools/art/day_borders.py [--preview OUT.png]

Writes assets/sprites/ui/day_<occasion>.png, one for each of Wardrobe's occasions and for the holidays that are only a day.
Each is a whole 42x32 frame round a day's cell, shown at 2x: a band two pixels wide between lines of ink, in the holiday's
stuff (fir, vine, ribbon...), with something of it at the corners. They stay calm, since Christmas has nineteen of them.
"""

import sys
from pathlib import Path

from PIL import Image

W, H = 42, 32
ROOT = Path(__file__).resolve().parents[2]
INK = "#0b0c10"

# For each: its colors, the band (its outer row, then its inner one, repeated all the way round) and the ornaments, each
# with the corners it's set in (left/right, top/bottom; mirrored to suit).
THEMES = {
    "new_year": ({"1": "#26386e", "2": "#1a2750", "3": "#c89a3c", "4": "#f0d684", "5": "#8fa4d8"},
        ("1111311115", "2222222222"),
        [("lt rb", ("..3..", "..4..", "34443", "..4..", "..3.."))]),
    "valentine": ({"1": "#8a3048", "2": "#5c1c30", "3": "#c04a62", "4": "#eaa0a8"},
        ("1113", "2222"),
        [("lt rt lb rb", (".3.3.", "34333", "33333", ".333.", "..3.."))]),
    "easter": ({"1": "#9a88b8", "2": "#6c5c8c", "3": "#d8cc78", "4": "#88b890", "5": "#cfc4e4"},
        ("113111411", "222222222"),
        [("lt rb", (".55.", "5511", "3333", "1111", ".11.")), ("rt lb", (".44.", "4433", "5555", "4444", ".44."))]),
    "midsummer": ({"1": "#5a8038", "2": "#3a5a2a", "3": "#e0b040", "4": "#6a4020", "5": "#88ac50"},
        ("1151121", "2212222"),
        [("lt rt lb rb", (".3.3.", "33433", ".444.", "33433", ".3.3."))]),
    "halloween": ({"1": "#6a4488", "2": "#432a5c", "3": "#d06a20", "4": "#f0a040", "5": "#9890a4"},
        ("11111113", "22222222"),
        [("lt", ("5555555", "55..5..", "5.55...", "5.55...", "55.....", "5......", "5......")),
         ("rt lb rb", ("..1..", ".343.", "33433", "33333", ".333."))]),
    "thanksgiving": ({"1": "#8a5a30", "2": "#5a3820", "3": "#c06428", "4": "#e0a03c", "5": "#983820"},
        ("111112", "222222"),
        [("lt rb", ("3.4..", ".343.", "34433", ".3443", "..33.")), ("rt lb", ("5.3..", ".535.", "53355", ".5335", "..55."))]),
    "christmas": ({"1": "#3c6c3c", "2": "#26482c", "3": "#c03030", "4": "#5a8c48", "5": "#f08070"},
        ("14114121", "21221221"),
        [("lt rt lb rb", ("4.44..", "443543", ".53334", "4333..", "44354.", ".3.4.."))]),
    "april_fools": ({"1": "#7a4aa0", "2": "#c09038", "3": "#e8c860"},
        ("111222", "111222"),
        [("lt rt lb rb", (".3.", "333", ".2."))]),
    "friday_13": ({"1": "#5c5e6c", "2": "#3a3b48", "3": "#0b0c10", "4": "#7c8090"},
        ("111411131", "222222232"),
        [("lt rb", ("44.4", "4433", ".34.", "43.."))]),
}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def border(name):
    colors, (outer, inner), corners = THEMES[name]
    colors = {k: rgb(c) for k, c in colors.items()}
    im = Image.new("RGBA", (W, H))
    for ring, color in ((0, INK), (3, INK)):
        for x in range(ring, W - ring):
            for y in range(ring, H - ring):
                if x in (ring, W - 1 - ring) or y in (ring, H - 1 - ring):
                    im.putpixel((x, y), rgb(color))
    for ring, band in ((1, outer), (2, inner)):
        w, h = W - 1 - 2 * ring, H - 1 - 2 * ring  # clockwise from the top left
        round_ = [(i, 0) for i in range(w)] + [(w, i) for i in range(h)] + [(w - i, h) for i in range(w)] + [(0, h - i) for i in range(h)]
        for i, (x, y) in enumerate(round_):
            im.putpixel((x + ring, y + ring), colors[band[i % len(band)]])
    for places, rows in corners:
        for place in places.split():
            put(im, rows, colors, place)
    for x, y in ((0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)):
        if im.getpixel((x, y)) == rgb(INK):
            im.putpixel((x, y), (0, 0, 0, 0))
    return im


def put(im, rows, colors, place):
    """An ornament in a corner, with ink round it."""
    w, h = len(rows[0]), len(rows)
    at = {}
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                at[(x if place[0] == "l" else W - 1 - x, y if place[1] == "t" else H - h + y)] = colors[c]
    for x, y in at:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in at and 0 <= q[0] < W and 0 <= q[1] < H:
                im.putpixel(q, rgb(INK))
    for q, c in at.items():
        im.putpixel(q, c)


def main():
    out = ROOT / "assets/sprites/ui"
    made = {name: border(name) for name in THEMES}
    for name, im in made.items():
        im.save(out / f"day_{name}.png")
    print("wrote", ", ".join(made), "to", out)
    if "--preview" in sys.argv:
        board = Image.new("RGBA", (len(made) * (W + 3), H + 6), (22, 24, 28, 255))
        for i, im in enumerate(made.values()):
            board.alpha_composite(im, (i * (W + 3) + 1, 3))
        board.resize((board.width * 4, board.height * 4), 0).save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
