"""A looping picture of the knight in every armor grade, each with its weapon and icon: idle, run and attack.
Made to spot flicker and mismatches between an icon and what he wears.

    python3 tools/art/knight_preview.py out.gif [--strip out.png] [--star 1-4]

--strip also writes every idle and run frame side by side, one row per grade, zoomed in below the head.
"""

import os
import sys

from PIL import Image, ImageDraw

import characters

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sprites", "")
GRADES = ["Rusted", "Iron", "Steel", "Moonsteel", "Ashen", "Abyssal", "Hallowed", "Eclipsed", "Primordial"]
GLOW = ["#6a5a4a", "#c8d0da", "#4f9fe0", "#a95fe0", "#f0a040", "#e03a3a", "#f0dc8c", "#2fd6b0", "#ff5ad2"]  # HeroLook.BLADE_BY_GRADE


def rgb(c):
	return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def knight(g, star):
	"""The knight in a grade's armor, with the slash arc in the grade's color and its weapon of a star (0 to 3) in hand."""
	return characters.stacked([characters.in_color(n, {"blade": rgb(GLOW[g])})
		for n in ("cape/plain", "body/armor_%d" % g, "head/spiky", "arc")], characters.in_color("hand/armor_%d" % g), g * 4 + star)


def main():
	star = int(sys.argv[sys.argv.index("--star") + 1]) - 1 if "--star" in sys.argv else 0
	sheets = [knight(g, star) for g in range(9)]
	idle, run, attack = ([(r, c) for c in range(n)] for r, n in ((0, 4), (1, 8), (2, 5)))
	frames = []
	for r, c in idle * 2 + run * 2 + attack + idle:
		page = Image.new("RGB", (1500, 620), (58, 46, 60))
		draw = ImageDraw.Draw(page)
		for g, sheet in enumerate(sheets):
			x, y = g % 5 * 300, g // 5 * 310
			for i, slot in enumerate(("weapon", "armor")):
				look = g * 4 + star if slot == "weapon" else g
				icon = Image.open(R + f"icons/gear/{slot}_{look}.png").convert("RGBA").resize((64, 64), Image.NEAREST)
				page.paste(icon, (x + 6 + 68 * i, y + 6), icon)
			f = sheet.crop((c * 96 + 16, r * 96 + 16, c * 96 + 90, r * 96 + 80)).resize((296, 256), Image.NEAREST)
			page.paste(f, (x + 2, y + 30), f)
			draw.text((x + 100, y + 290), GRADES[g], fill="white")
		frames.append(page)
	frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:], duration=100, loop=0)
	if "--strip" in sys.argv:
		strip = Image.new("RGB", (12 * 150, 9 * 150), (90, 84, 98))
		draw = ImageDraw.Draw(strip)
		for g, sheet in enumerate(sheets):
			for k, (r, c) in enumerate(idle + run):
				f = sheet.crop((c * 96 + 24, r * 96 + 46, c * 96 + 60, r * 96 + 78)).resize((144, 128), Image.NEAREST)
				strip.paste(f, (k * 150, g * 150 + 18), f)
				draw.text((k * 150 + 4, g * 150 + 4), f"{GRADES[g]} {('idle', 'run')[r]} {c}", fill="white")
		strip.save(sys.argv[sys.argv.index("--strip") + 1])


if __name__ == "__main__":
	main()
