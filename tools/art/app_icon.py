"""Makes the app's icon: Vesper's lantern, the one that opens her Favors, on a night sky's glow.

Run from the project root:
    python3 tools/art/app_icon.py [--preview out.png]

Writes to assets/app_icon/, from the menu's lantern (nav_icons.py), its pixels scaled by whole numbers:
    foreground.png  the lantern alone, clear around it (432x432, 8 screen pixels per art pixel)
    background.png  the glow behind it (432x432). Android lays the two together and cuts them round or square: only
                    the middle two thirds are sure to show, and a circle of 33 art pixels is never cut
    themed.png      one color, for phones that tint their icons to the wallpaper (432x432)
    icon.png        both in one, corners cut, for Android before 8 and the editor (192x192)
    splash.png      the lantern for the start-up screen, as big as Android's own just before it on a usual phone (756x756)
and the reminders' small white lantern to native/, which Android draws from a vector (24x24).
"""

import sys
from pathlib import Path

from PIL import Image

from nav_icons import lantern

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/app_icon"
REMINDER = ROOT / "native/android-notify/src/main/res/drawable/ic_stat_knight.xml"
GRID = 54  # Art pixels across a layer, of which a phone shows about 36.
SHOWN = 36
GLOW, NIGHT = (58, 52, 88), (14, 16, 24)
STEPS = 5  # Rings in the glow.

# The lantern in one color, for the reminders and the tinted icon: the drawing itself turns muddy.
SMALL = """
.........######.........
........##....##........
........#......#........
........##....##........
.........######.........
..........####..........
........########........
.......##########.......
......############......
........................
.....##.########.##.....
....##..#......#..##....
....#...#..##..#...#....
....#...#..##..#...#....
....#...#.####.#...#....
....#...#.####.#...#....
....##..#..##..#..##....
.....##.########.##.....
......#..........#......
......############......
........########........
......############......
.....##############.....
.....##############.....
""".split()


def glow(grid):
    im = Image.new("RGBA", (grid, grid))
    middle = (grid - 1) / 2
    for y in range(grid):
        for x in range(grid):
            far = min(1.0, ((x - middle) ** 2 + (y - middle) ** 2) ** 0.5 / (SHOWN * 0.62))
            far = round(far * STEPS) / STEPS
            im.putpixel((x, y), tuple(round(a + (b - a) * far) for a, b in zip(GLOW, NIGHT)) + (255,))
    return im


def small():
    """SMALL as a picture, in white."""
    im = Image.new("RGBA", (24, 24))
    for y, row in enumerate(SMALL):
        for x, c in enumerate(row):
            if c == "#":
                im.putpixel((x, y), (255, 255, 255, 255))
    return im


def middle_of(size, im):
    out = Image.new("RGBA", (size, size))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def cut_corners(im, radius):
    """A square with stepped round corners."""
    im = im.copy()
    n = im.width
    for y in range(n):
        for x in range(n):
            dx, dy = max(radius - x - 0.5, x + 0.5 - (n - radius), 0), max(radius - y - 0.5, y + 0.5 - (n - radius), 0)
            if dx * dx + dy * dy > radius * radius:
                im.putpixel((x, y), (0, 0, 0, 0))
    return im


def reminder():
    """SMALL as an Android vector: a rectangle for each run of pixels."""
    runs = []
    for y, row in enumerate(SMALL):
        x = 0
        while x < len(row):
            end = x
            while end < len(row) and row[end] == "#":
                end += 1
            if end > x:
                runs.append(f"M{x},{y}h{end - x}v1h-{end - x}z")
            x = end + 1
    return f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Status-bar icon: a white lantern (Android tints it). Made by tools/art/app_icon.py. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:pathData="{" ".join(runs)}" />
</vector>
"""


def big(im, scale):
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def main():
    drawing = lantern()
    art = drawing.crop(drawing.getbbox())
    whole = Image.alpha_composite(glow(38), middle_of(38, art))
    made = {
        "foreground": big(middle_of(GRID, art), 8),
        "background": big(glow(GRID), 8),
        "themed": middle_of(GRID * 8, big(small(), 10)),
        "icon": middle_of(192, big(cut_corners(whole, 8), 5)),
        "splash": big(middle_of(GRID, art), 14),
    }
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in made.items():
        im.save(OUT / f"{name}.png")
    REMINDER.parent.mkdir(parents=True, exist_ok=True)
    REMINDER.write_text(reminder())
    if "--preview" in sys.argv:
        board(made).save(sys.argv[sys.argv.index("--preview") + 1])


def board(made):
    """How a phone shows them: round, square, tinted, the old icon, and the reminder's, large and at about their real size."""
    whole = Image.alpha_composite(made["background"], made["foreground"])
    tinted = Image.new("RGBA", whole.size, (48, 62, 92, 255))
    ink = Image.new("RGBA", whole.size, (190, 208, 245, 255))
    tinted.paste(ink, (0, 0), made["themed"])
    shown = [im.crop((72, 72, 360, 360)) for im in (whole, whole, tinted)]
    row = [cut_corners(shown[0], 144), cut_corners(shown[1], 72), cut_corners(shown[2], 144), made["icon"], big(small(), 8)]
    out = Image.new("RGBA", (5 * 308 + 20, 520), (38, 48, 66, 255))
    for i, im in enumerate(row):
        out.alpha_composite(im, (20 + i * 308 + (288 - im.width) // 2, 20 + (288 - im.height) // 2))
        real = im.resize((158, 158), Image.LANCZOS) if i < 4 else big(small(), 2)
        out.alpha_composite(real, (20 + i * 308 + (288 - real.width) // 2, 340 + (158 - real.height) // 2))
    return out


if __name__ == "__main__":
    main()
