"""A looping picture of the knight in every armor grade, each with its weapon and icon: idle, run and attack.
Made to spot flicker and mismatches between an icon and what he wears.

    python3 tools/art/knight_preview.py out.gif [--strip out.png]

--strip also writes every idle and run frame side by side, one row per grade, zoomed in below the head.
"""

import json
import os
import sys

from PIL import Image, ImageDraw

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sprites", "")
GRADES = ["Rusted", "Iron", "Steel", "Moonsteel", "Ashen", "Abyssal", "Hallowed", "Eclipsed", "Primordial"]
GLOW = ["#6a5a4a", "#c8d0da", "#4f9fe0", "#a95fe0", "#f0a040", "#e03a3a", "#f0dc8c", "#2fd6b0", "#ff5ad2"]  # HeroLook.BLADE_BY_GRADE


def rgb(c):
	return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def knight(g):
	"""The grade's armor sheet in its drawn colors, the slash arc in the grade's, and its weapon in hand."""
	im = Image.open(R + f"hero/armor/armor_{g}.png").convert("RGBA")
	slots = json.load(open(R + f"hero/armor/armor_{g}.json"))["slots"]
	px = im.load()
	for y in range(im.height):
		for x in range(im.width):
			if px[x, y][3]:
				color, material = slots[px[x, y][0] // 4 - 1]
				c = rgb(color)
				if material == "blade":
					w = min(1, max(0, (c[0] - 110) / 125))
					c = tuple(round(q * (1 - w) + 255 * w) for q in rgb(GLOW[g]))
				px[x, y] = c + (255,)
	im.alpha_composite(Image.open(R + f"hero/held/weapon_{g}.png").convert("RGBA"))
	return im


def main():
	sheets = [knight(g) for g in range(9)]
	idle, run, attack = ([(r, c) for c in range(n)] for r, n in ((0, 4), (1, 8), (2, 5)))
	frames = []
	for r, c in idle * 2 + run * 2 + attack + idle:
		page = Image.new("RGB", (1300, 540), (58, 46, 60))
		draw = ImageDraw.Draw(page)
		for g, sheet in enumerate(sheets):
			x, y = g % 5 * 260, g // 5 * 270
			icon = Image.open(R + f"icons/gear/armor_{g}.png").convert("RGBA").resize((64, 64), Image.NEAREST)
			page.paste(icon, (x + 6, y + 10), icon)
			f = sheet.crop((c * 64, r * 64, c * 64 + 64, r * 64 + 64)).resize((256, 256), Image.NEAREST)
			page.paste(f, (x + 4, y - 15), f)
			draw.text((x + 100, y + 245), GRADES[g], fill="white")
		frames.append(page)
	frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:], duration=100, loop=0)
	if "--strip" in sys.argv:
		strip = Image.new("RGB", (12 * 150, 9 * 150), (90, 84, 98))
		draw = ImageDraw.Draw(strip)
		for g, sheet in enumerate(sheets):
			for k, (r, c) in enumerate(idle + run):
				f = sheet.crop((c * 64 + 8, r * 64 + 30, c * 64 + 44, r * 64 + 62)).resize((144, 128), Image.NEAREST)
				strip.paste(f, (k * 150, g * 150 + 18), f)
				draw.text((k * 150 + 4, g * 150 + 4), f"{GRADES[g]} {('idle', 'run')[r]} {c}", fill="white")
		strip.save(sys.argv[sys.argv.index("--strip") + 1])


if __name__ == "__main__":
	main()
