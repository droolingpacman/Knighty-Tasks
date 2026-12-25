"""Pictures of the knight in his gear, to check by eye before it goes in the game. Not art: nothing reads them.

    python3 tools/art/knight_preview.py out.gif [--star 1-4]    every armor with a weapon of its grade and both icons:
                                                                idle, run and attack
    python3 tools/art/knight_preview.py --strip out.png         every idle and run frame of every armor side by side,
                                                                zoomed in below the head, to spot flicker
    python3 tools/art/knight_preview.py --weapons out.png       every weapon: icon, solid outline, held and landing a
                                                                blow, with names. Can each be told by its outline alone?
"""

import os
import re
import sys

from PIL import Image, ImageDraw

import characters
import weapons

R = os.path.join(characters.ROOT, "assets", "sprites", "")
BACK = (58, 46, 60)


def listed(script, after):
	"""The names in quotes of a list in the game's scripts."""
	text = open(os.path.join(characters.ROOT, "scripts", "systems", script)).read()
	return re.findall(r'"([^"]+)"', text[text.index(after) + len(after):].split("]")[0])


GRADES = listed("balance.gd", "const GRADES := [")


def layers(g):
	"""What he wears in a grade's armor, with the slash arc in the grade's glow, and his gloves."""
	glow = weapons.glows()[g][1]
	return ([characters.in_color(n, {"blade": glow}) for n in ("cape/plain", "body/armor_%d" % g, "head/spiky", "arc")],
		characters.in_color("hand/armor_%d" % g))


def cell(sheet, r, c):
	return sheet.crop((c * 96, r * 96, c * 96 + 96, r * 96 + 96))


def paste(page, im, at, zoom):
	im = im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)
	page.paste(im, at, im)


def icon(slot, look):
	return Image.open(R + "icons/gear/%s_%d.png" % (slot, look)).convert("RGBA")


def armors(path, star):
	knights = []
	for g in range(len(GRADES)):
		worn, hand = layers(g)
		sheet = characters.stacked(worn, hand, g * 4 + star)
		idle, run = ([cell(sheet, r, c).crop((0, 0, 96, 96)) for c in range(n)] for r, n in ((0, 4), (1, 8)))
		attack = [f.crop((8, 0, 112, 96)) for f in characters.attack_frames(worn, hand, g * 4 + star)]
		knights.append(idle * 2 + run * 2 + attack + idle)
	pages = []
	for n in range(len(knights[0])):
		page = Image.new("RGB", (1500, -(-len(GRADES) // 5) * 310), BACK)
		draw = ImageDraw.Draw(page)
		for g, frames in enumerate(knights):
			x, y = g % 5 * 300, g // 5 * 310
			for i, (slot, look) in enumerate((("weapon", g * 4 + star), ("armor", g))):
				paste(page, icon(slot, look), (x + 6 + 68 * i, y + 6), 2)
			paste(page, frames[n].crop((14, 28, 104, 90)), (x + 2, y + 100), 3)
			draw.text((x + 100, y + 290), GRADES[g], fill="white")
		pages.append(page)
	pages[0].save(path, save_all=True, append_images=pages[1:], duration=100, loop=0)


def strip(path):
	page = Image.new("RGB", (12 * 150, len(GRADES) * 150), (90, 84, 98))
	draw = ImageDraw.Draw(page)
	for g in range(len(GRADES)):
		sheet = characters.stacked(*layers(g), g * 4)
		for k, (r, c) in enumerate([(0, c) for c in range(4)] + [(1, c) for c in range(8)]):
			paste(page, cell(sheet, r, c).crop((24, 46, 60, 78)), (k * 150, g * 150 + 18), 4)
			draw.text((k * 150 + 4, g * 150 + 4), "%s %s %d" % (GRADES[g], ("idle", "run")[r], c), fill="white")
	page.save(path)


def board(path):
	page = Image.new("RGB", (4 * 470, len(GRADES) * 180), BACK)
	draw = ImageDraw.Draw(page)
	for rank, name in enumerate(listed("gear_db.gd", '\t"weapon": [\n')):
		x, y = rank % 4 * 470, rank // 4 * 180
		worn, hand = layers(rank // 4)
		im = icon("weapon", rank)
		paste(page, im, (x + 6, y + 6), 2)
		solid = Image.new("RGBA", im.size, (235, 230, 220, 255))
		solid.putalpha(im.getchannel("A"))
		paste(page, solid, (x + 6, y + 76), 2)
		paste(page, cell(characters.stacked(worn[:-1], hand, rank), 0, 0).crop((24, 24, 92, 80)), (x + 74, y), 3)
		paste(page, characters.attack_frames(worn, hand, rank)[2].crop((14, 28, 112, 88)), (x + 272, y + 20), 2)
		draw.text((x + 8, y + 156), "%s %s, %d star" % (GRADES[rank // 4], name, rank % 4 + 1), fill="white")
	page.save(path)


def main():
	def after(option):
		return sys.argv[sys.argv.index(option) + 1] if option in sys.argv else None
	if after("--strip"):
		strip(after("--strip"))
	if after("--weapons"):
		board(after("--weapons"))
	if len(sys.argv) > 1 and not sys.argv[1].startswith("--"):
		armors(sys.argv[1], int(after("--star") or 1) - 1)


if __name__ == "__main__":
	main()
