"""Builds one 32x32 icon per skill in scripts/systems/skill_db.gd.

Run from the project root:
    python3 tools/art/skill_icons.py [--preview out.png]

Writes assets/sprites/icons/skills/<id>.png. Each is a dark rune tile with a border in the skill's grade color
and PixelLab's drawing of the skill (images.json "skills") in the middle, cut out of whatever plain
background it came with. Grade colors mirror Balance.GRADE_COLORS; keep the two in sync.
"""

import sys
from pathlib import Path

from PIL import Image

from pixel import Canvas, dither, preview

SIZE = 32
RAW = Path(__file__).resolve().parent / "pixellab" / "skills"
TRIM = {"moonwell": 9}  # Rows to leave off the top: a moon the frame would cut in half.
SMOKY = ("vigil",)  # Drawn with a second grey behind the subject, cut out too.
EDGE = 3  # How wide the frame is; the drawing stays inside it.

# Balance.GRADE_COLORS (base) plus a light and a dark shade for each.
GRADE = [
    ("#9aa0a8", "#d8dce2", "#5a5e66"),
    ("#5fbf5a", "#b0f0a8", "#2e6a2a"),
    ("#4a8fe0", "#a8d0ff", "#24508a"),
    ("#a95fe0", "#e0b8ff", "#5a2a8a"),
    ("#f0a040", "#ffe0a0", "#8a5418"),
    ("#e03a3a", "#ffb0b0", "#7a1418"),
]

# id -> grade, in SkillDB order.
SKILLS = {
    "cleave": 0, "lunge": 0, "heavy_blow": 0, "thrown_dagger": 0,
    "second_wind": 1, "whirlwind": 1, "vigil": 1, "shoulder_bash": 1,
    "battle_cry": 2, "rend": 2, "riposte": 2, "battle_tempo": 2, "breakthrough": 2,
    "moon_flurry": 3, "frenzy": 3, "moonwell": 3, "full_moon": 3,
    "ember_wave": 4, "bloodrite": 4, "cinderbrand": 4, "heartfire": 4, "cinder_step": 4,
    "void_rend": 5, "abyssal_pact": 5, "black_sun": 5, "void_heart": 5,
}


def tile(grade):
    """Dark beveled tile with a grade-colored frame."""
    base, light, dark = GRADE[grade]
    cv = Canvas(SIZE, SIZE, {"m": base, "n": light, "d": dark, "t": "#1a1b22", "T": "#24262f"})
    cv.rect(1, 1, 30, 30, "t")
    for y in range(2, 30):                     # faint diagonal gradient on the tile
        for x in range(2, 30):
            if dither(x, y, max(0.0, 1.0 - (x + y) / 40.0) * 0.6):
                cv.set(x, y, "T")
    for i in range(1, 31):                     # frame: light top-left, dark bottom-right
        cv.set(i, 1, "n"); cv.set(1, i, "n")
        cv.set(i, 30, "d"); cv.set(30, i, "d")
    for i in range(2, 30):
        cv.set(i, 2, "m"); cv.set(2, i, "m")
        cv.set(i, 29, "m"); cv.set(29, i, "m")
    for x, y in ((3, 3), (28, 3), (3, 28), (28, 28)):  # corner rivets
        cv.set(x, y, "n")
    cv.rect(0, 0, 31, 0, "O"); cv.rect(0, 31, 31, 31, "O")
    cv.rect(0, 0, 0, 31, "O"); cv.rect(31, 0, 31, 31, "O")
    return cv.image()


def subject(im, smoky):
    """The drawing without its plain grey background, also where a ring or crescent closes it in."""
    px = im.load()
    corner = px[0, 0]
    def plain(c):
        return c[3] < 128 or (max(c[:3]) - min(c[:3]) < 14 and 34 < max(c[:3]) < 112)
    def around(todo, wanted):
        seen = set()
        while todo:
            x, y = todo.pop()
            if (x, y) not in seen and 0 <= x < SIZE and 0 <= y < SIZE and wanted(px[x, y]):
                seen.add((x, y))
                todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        return seen
    every = [(x, y) for x in range(SIZE) for y in range(SIZE)]
    cut = around([q for q in every if 0 in q or SIZE - 1 in q], plain)
    if corner[3] >= 128 and plain(corner):
        for q in every:
            if q not in cut:
                pocket = around([q], lambda c: plain(c)
                    and (smoky or max(abs(a - b) for a, b in zip(c, corner)) < 22))
                if len(pocket) > 8:
                    cut |= pocket
    for q in cut:
        px[q] = (0, 0, 0, 0)
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return im


def icon(skill_id):
    out = tile(SKILLS[skill_id])
    drawn = subject(Image.open(RAW / f"{skill_id}.png").convert("RGBA"), skill_id in SMOKY)
    drawn = drawn.crop((0, TRIM.get(skill_id, 0), SIZE, SIZE))
    drawn = drawn.crop(drawn.getbbox())
    layer = Image.new("RGBA", (SIZE, SIZE))
    layer.paste(drawn, ((SIZE - drawn.width) // 2, (SIZE - drawn.height) // 2))
    inside = layer.crop((EDGE, EDGE, SIZE - EDGE, SIZE - EDGE))
    out.alpha_composite(inside, (EDGE, EDGE))
    return out


def main():
    root = Path(__file__).resolve().parents[2]
    out = root / "assets" / "sprites" / "icons" / "skills"
    out.mkdir(parents=True, exist_ok=True)
    imgs = []
    for sid in SKILLS:
        img = icon(sid)
        img.save(out / f"{sid}.png")
        imgs.append(img)
    print("wrote", len(imgs), "skill icons to", out)
    if "--preview" in sys.argv:
        i = sys.argv.index("--preview")
        path = sys.argv[i + 1] if len(sys.argv) > i + 1 else out / "preview.png"
        preview([imgs[:11], imgs[11:]], path, scale=6)
        print("wrote", path)


if __name__ == "__main__":
    main()
