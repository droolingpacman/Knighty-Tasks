#!/usr/bin/env python3
"""Turn a run of numbered frames into an animated GIF and a contact sheet.

Usually run by `tools/dev/screenshots.sh capture`. The GIF is for people; the
contact sheet (OUT_sheet.png) lays the frames out in a grid so a still-image
viewer can check an animation frame by frame.

    python3 tools/dev/gif.py OUT.gif FPS FRAME [FRAME ...]

Needs Pillow. Frames are scaled by a whole number (nearest neighbour) so pixel
art stays sharp: down to fit MAX_WIDTH in the GIF, and smaller in the sheet.
"""
import math
import sys
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw

MAX_WIDTH = 480  # GIF width cap, px
SHEET_COLUMNS = 4
SHEET_TILE_WIDTH = 240  # each frame's width in the sheet, px
SHEET_MAX_TILES = 24


def shrink(img: Image.Image, max_width: int) -> Image.Image:
    """Divide the size by the smallest whole number that fits max_width."""
    factor = max(1, math.ceil(img.width / max_width))
    if factor == 1:
        return img
    return img.resize((img.width // factor, img.height // factor), Image.NEAREST)


def make_gif(frames: list[Image.Image], out: Path, fps: float) -> None:
    small = [shrink(f, MAX_WIDTH).convert("RGB") for f in frames]
    # One shared palette keeps colours from flickering between frames. It is built from a strip
    # of frames across the whole capture, so colours that only appear later (coins, effects)
    # get palette slots too.
    # Each color counts by the fourth root of its pixels, or a dark background takes most of the slots.
    counts = Counter()
    for f in small[:: max(1, len(small) // 32)]:
        counts.update({color: n for n, color in f.getcolors(f.width * f.height)})
    pixels = [color for color, n in counts.items() for _ in range(math.ceil(n ** 0.25))]
    strip = Image.new("RGB", (len(pixels), 1))
    strip.putdata(pixels)
    palette = strip.quantize(colors=255, method=Image.MEDIANCUT)
    quantized = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in small]
    quantized[0].save(out, save_all=True, append_images=quantized[1:],
                      duration=round(1000 / fps), loop=0, optimize=False, disposal=1)


def make_sheet(frames: list[Image.Image], out: Path, fps: float) -> None:
    # Long captures show an even sample, labelled with each frame's real number and time.
    step = max(1, math.ceil(len(frames) / SHEET_MAX_TILES))
    picked = list(range(0, len(frames), step))
    tiles = [shrink(frames[i], SHEET_TILE_WIDTH).convert("RGB") for i in picked]
    tw, th = tiles[0].size
    label_h = 14
    cols = min(SHEET_COLUMNS, len(tiles))
    rows = math.ceil(len(tiles) / cols)
    sheet = Image.new("RGB", (cols * tw, rows * (th + label_h)), (13, 15, 20))
    draw = ImageDraw.Draw(sheet)
    for i, tile in enumerate(tiles):
        x, y = (i % cols) * tw, (i // cols) * (th + label_h)
        draw.text((x + 3, y + 1), "#%d  %.2fs" % (picked[i], picked[i] / fps), fill=(216, 212, 200))
        sheet.paste(tile, (x, y + label_h))
    sheet.save(out)


def main() -> None:
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    fps = float(sys.argv[2])
    paths = sorted(Path(p) for p in sys.argv[3:])
    frames = [Image.open(p) for p in paths]
    make_gif(frames, out, fps)
    sheet = out.with_name(out.stem + "_sheet.png")
    make_sheet(frames, sheet, fps)
    print("%s (%d frames at %g fps, %.1f s) and %s" % (out, len(frames), fps, len(frames) / fps, sheet))


if __name__ == "__main__":
    main()
