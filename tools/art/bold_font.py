"""Makes the bold body font: DotGothic16 with its dots joined and its strokes thickened, and every letter as wide as it's drawn.

Run from the project root (needs fontTools: pip install fonttools):
    python3 tools/art/bold_font.py [--preview out.png]

Reads assets/fonts/dotgothic16.ttf and writes assets/fonts/dotgothic16_bold.ttf.

DotGothic16 draws each pixel as a separate square with a thin gap around it, and its
strokes are one pixel wide. On a phone that reads as thin, grainy text. Each glyph is
drawn into a bitmap at font-unit resolution, the gaps are filled, every stroke is
widened to the right by WIDEN units (about 0.6 of a pixel), and the result is traced
back into rectangles. Doing it here rather than with the engine's embolden keeps the
emoji and symbol fallback fonts untouched (the engine would thicken those too, and
color emoji vanish when thickened).

The original gives every letter the same slot, so narrow ones (i, l, full stops) stood in gaps that looked like stray
spaces. Here a letter takes the width it's drawn at and SIDE on each side.
"""

import sys
from pathlib import Path

import numpy as np
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "fonts" / "dotgothic16.ttf"
OUT = ROOT / "assets" / "fonts" / "dotgothic16_bold.ttf"
GAP = 12     ## Font units between DotGothic16's dots; filled in both directions.
WIDEN = 36   ## Extra stroke width to the right, in font units (a pixel is 62.5).
SIDE = 38    ## Room on each side of a glyph, in font units.
SPACE = 340  ## Width of a space.
FAMILY = "DotGothic16 Knightly Bold"


def rasterize(coords, ends, x0, y0, w, h):
    """Nonzero-winding fill of a glyph's contours into a w x h bool array (y up)."""
    winding = np.zeros((h, w), dtype=np.int16)
    start = 0
    for end in ends:
        pts = [(x - x0, y - y0) for x, y in coords[start:end + 1]]
        start = end + 1
        if len(pts) < 3:
            continue
        area = sum(ax * by - bx * ay for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]))
        mask = Image.new("1", (w, h), 0)
        # Pixel (i, j) covers units [i, i+1); filling the polygon minus a hair on the
        # right/top keeps shapes exactly their size.
        ImageDraw.Draw(mask).polygon([(x, y) for x, y in pts], fill=1, outline=0)
        winding += np.array(mask, dtype=np.int16) * (1 if area < 0 else -1)
    return winding != 0


def dilate(bits, dx, dy):
    """OR of the bitmap shifted right by 0..dx and up by 0..dy units."""
    out = bits.copy()
    acc = bits.copy()
    for _ in range(dx):
        acc = np.pad(acc, ((0, 0), (1, 0)))[:, :-1]
        out |= acc
    acc = out.copy()
    for _ in range(dy):
        acc = np.pad(acc, ((1, 0), (0, 0)))[:-1, :]
        out |= acc
    return out


def rectangles(bits):
    """Covers the set bits with rectangles: horizontal runs, merged down identical rows."""
    rects = []
    open_runs = {}
    h, w = bits.shape
    for y in range(h + 1):
        runs = set()
        if y < h:
            row = np.concatenate(([0], bits[y].astype(np.int8), [0]))
            edges = np.flatnonzero(np.diff(row))
            runs = set(zip(edges[::2], edges[1::2]))
        for run in list(open_runs):
            if run not in runs:
                rects.append((run[0], open_runs.pop(run), run[1], y))
        for run in runs:
            open_runs.setdefault(run, y)
    return rects


def bold_glyph(glyf, name):
    g = glyf[name]
    coords, ends, _ = g.getCoordinates(glyf)
    xs = [x for x, _ in coords]
    ys = [y for _, y in coords]
    x0, y0 = min(xs), min(ys)
    w, h = max(xs) - x0, max(ys) - y0
    pad = GAP + WIDEN + 2
    bits = rasterize(coords, ends, x0, y0, w + pad, h + pad)
    bits = dilate(bits, GAP + WIDEN, GAP)
    pen = TTGlyphPen(None)
    for left, bottom, right, top in rectangles(bits):
        l, b, r, t = left + x0, bottom + y0, right + x0, top + y0
        pen.moveTo((l, b)); pen.lineTo((l, t)); pen.lineTo((r, t)); pen.lineTo((r, b)); pen.closePath()
    return pen.glyph()


def space_out(font):
    """Gives every glyph the width it's drawn at plus SIDE on each side, in place of the original's equal slots."""
    glyf, hmtx = font["glyf"], font["hmtx"]
    for name in font.getGlyphOrder():
        g = glyf[name]
        if g.numberOfContours == 0:
            if hmtx[name][0] > 0:
                hmtx[name] = (SPACE, 0)
            continue
        g.recalcBounds(glyf)
        width, shift = g.xMax - g.xMin, SIDE - g.xMin
        if g.isComposite():
            for part in g.components:
                part.x += shift
        else:
            g.coordinates.translate((shift, 0))
        g.recalcBounds(glyf)
        hmtx[name] = (width + 2 * SIDE, SIDE)
    # Its ligatures (fi, ffi) were drawn to fill whole slots, and its kerning is for them.
    for table in ("GSUB", "GPOS"):
        if table in font:
            del font[table]
    font["hhea"].advanceWidthMax = max(adv for adv, _ in hmtx.metrics.values())


def main():
    font = TTFont(SRC)
    glyf, hmtx = font["glyf"], font["hmtx"]
    for name in font.getGlyphOrder():
        g = glyf[name]
        if g.isComposite() or g.numberOfContours <= 0:
            continue
        glyf[name] = bold_glyph(glyf, name)
    space_out(font)
    names = font["name"]
    for rec in names.names:
        if rec.nameID in (1, 4, 16):
            rec.string = FAMILY
        elif rec.nameID == 6:
            rec.string = FAMILY.replace(" ", "")
    font["OS/2"].usWeightClass = 700
    font.save(OUT)
    print("wrote", OUT)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else "bold_preview.png"
        from PIL import ImageFont
        img = Image.new("RGB", (720, 140), "#1d2026")
        d = ImageDraw.Draw(img)
        for row, (src, label) in enumerate(((SRC, "regular"), (OUT, "bold"))):
            f = ImageFont.truetype(str(src), 26)
            d.text((10, 10 + row * 64), f"{label}: Personal · Medium  +6  Lv 14  37/5", font=f, fill="#d8d4c8")
        img.save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
