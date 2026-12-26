"""Pictures of the player character put together as the game does it, to check by eye. Not art: nothing reads them.

    python3 tools/art/player_preview.py --anims out.png PIECE[+PIECE...] [weapon rank] [--zoom N]
                                          every frame of every animation, a row each, with the weapon in hand
    python3 tools/art/player_preview.py --pieces out.png     every piece of clothes, hair and headgear, standing
    python3 tools/art/player_preview.py --gear out.png       a grade a row: the armor's icon, then him in it with each of the
                                          grade's four weapons and its icon. Do they match, and is each grade a step up?
    python3 tools/art/player_preview.py --weapons out.png    every weapon: icon, solid outline, held and landing a blow, with names.
                                          Can each be told by its outline alone?
    python3 tools/art/player_preview.py --poses out.png PIECE[+PIECE...] [weapon rank]      one look big, in the poses that go wrong
                                          first, on a light ground: empty hands, both hands on a shaft, and the turns, crouches and raised arms of his blows
    python3 tools/art/player_preview.py --mixed out.png      random mixes of pieces from different sets, slot by slot
    python3 tools/art/player_preview.py --beside out.png PIECE[+PIECE...] [weapon rank]     him among the enemies and bosses
    python3 tools/art/player_preview.py --gif out.gif PIECE[+PIECE...] [weapon rank ...]    his animations one after another, and his blows with each weapon named
    python3 tools/art/player_preview.py --fit armor_4        him in mid-stride in an armor, as pixellab/player/clothes/armor_4_fit.png:
                                          what PixelLab draws again as armor_4_stride. Build the armor without its stride first.

A look is its pieces in order, a later one over an earlier: armor_2+long+plain. "base", "spiky" and "plain" are there already,
"bare" takes off the cape, and "own" puts on the scarf and cape the armor comes with: armor_9+own.
"""

import json
import os
import random
import re
import sys

from PIL import Image, ImageDraw

import capes
import characters
import player

BACK = (88, 84, 98)
RIG = json.load(open(os.path.join(player.OUT, "rig.json")))
F, HELD = RIG["frame"], RIG["weapon"]["cell"]
BIG = 128  # What a frame shows: his, and what reaches past it.
MARGIN = (BIG - F) // 2
_sheets = {}


def sheet(part, collar=None, glow=(240, 160, 64)):
	if (part, collar, glow) not in _sheets:
		tint = {"blade": glow}
		if collar:
			tint["collar"] = collar
		_sheets[(part, collar, glow)] = characters.in_color(part, tint)
	return _sheets[(part, collar, glow)]


def pieces(slot):
	folder = os.path.join(player.OUT, slot)
	return sorted(f[:-4] for f in os.listdir(folder) if f.endswith(".png")) if os.path.isdir(folder) else []


def dressed(look):
	"""{slot: sheet} for a look, as HeroLook.sheets, and the color of his collar if it isn't the drawn one."""
	out = {"arc": "arc"}
	for piece in ["base", "spiky", "plain"] + look.split("+"):
		if piece == "bare" or "own" in look and piece.startswith("armor"):  # Not every armor's own scarf has a cape.
			out.pop("cape", None)
		for slot in RIG["slots"]:
			if piece in pieces(slot) and slot != "weapon" and (slot not in ("cape", "scarf") or not piece.startswith("armor") or "own" in look):
				out[slot] = "%s/%s" % (slot, piece)
		if "own" in look and piece.startswith("armor"):
			out["collar"] = capes.collar(int(piece[6:]))
	return out


def as_held(anim, rank):
	"""The animation of the weapon's stance, if it has one (HeroRig.in_stance)."""
	own = "%s/%s" % (anim, RIG["stances"].get(str(rank), ""))
	return own if own in RIG["anims"] else anim


def frame(on, anim, n, rank=-1):
	"""One frame of an animation, as he stands with that weapon."""
	a = RIG["anims"][as_held(anim, rank)]
	im = Image.new("RGBA", (BIG, BIG))
	move = a.get("move", [0] * 99)[n]
	for slot in RIG["carried_slots" if a.get("carried") else "slots"]:
		if slot == "weapon" and rank >= 0:
			held = Image.open(os.path.join(player.OUT, "held", "weapon_%d.png" % rank)).convert("RGBA")
			c, cols = a["held"][n], RIG["weapon"]["cols"]
			cell = held.crop((c % cols * HELD, c // cols * HELD, (c % cols + 1) * HELD, (c // cols + 1) * HELD))
			moved = Image.new("RGBA", (BIG, BIG))
			moved.paste(cell, ((BIG - HELD) // 2 + a["at"][n][0] + move, (BIG - HELD) // 2 + a["at"][n][1]))
			im.alpha_composite(moved)
		elif slot in on:
			c, whole = a.get("arc", a["cells"])[n] if slot == "arc" else a["cells"][n], sheet(on[slot], on.get("collar"), on.get("glow", (240, 160, 64)))
			f = whole.width // RIG["cols"]
			cell = whole.crop((c % RIG["cols"] * f, c // RIG["cols"] * f, (c % RIG["cols"] + 1) * f, (c // RIG["cols"] + 1) * f))
			moved = Image.new("RGBA", (BIG, BIG))
			moved.paste(cell, ((BIG - f) // 2 + move, (BIG - f) // 2))
			im.alpha_composite(moved)
	return im


def paste(page, im, at, zoom):
	im = im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)
	page.paste(im, at, im)


def anims(path, look, rank, zoom):
	names = [n for n in RIG["anims"] if n != "thrust" and "/" not in n]
	box = (18, 16, 122, 98)
	w, h = (box[2] - box[0]) * zoom, (box[3] - box[1]) * zoom
	page = Image.new("RGB", (8 * w, len(names) * h), BACK)
	draw = ImageDraw.Draw(page)
	on = dressed(look)
	for y, name in enumerate(names):
		for x in range(len(RIG["anims"][as_held(name, rank)]["cells"])):
			paste(page, frame(on, name, x, rank).crop(box), (x * w, y * h), zoom)
		draw.text((4, y * h + 4), name, fill="white")
	page.save(path)


# Animation, frame, and whether he holds the weapon.
POSES = [("idle", 0, 0), ("idle", 4, 0), ("run", 0, 0), ("run", 2, 0), ("run", 3, 0), ("run", 4, 0), ("run", 5, 0),
	("run/empty_hands", 1, 0), ("run/empty_hands", 3, 0), ("run/empty_hands", 5, 0), ("idle", 0, 1), ("run", 2, 1), ("attack", 1, 1), ("attack", 2, 1),
	("attack", 0, 0), ("attack", 2, 0), ("stab", 2, 0), ("ram", 1, 0), ("hit", 0, 0), ("cast", 2, 0), ("death", 1, 0),
	("attack_rise", 2, 0), ("attack_sweep", 1, 0), ("attack/heavy", 1, 0), ("attack/heavy", 2, 0), ("attack_rise/heavy", 1, 0), ("attack_rise/heavy", 3, 0),
	("attack_sweep/heavy", 1, 0)]


def poses(path, look, rank, zoom=7):
	w, h = 44 * zoom, 46 * zoom
	page = Image.new("RGB", (7 * w, -(-len(POSES) // 7) * h), (150, 120, 170))
	on = dressed(look)
	for i, (anim, n, holds) in enumerate(POSES):
		paste(page, frame(on, anim, n, rank if holds else -1).crop((40, 48, 84, 94)), (i % 7 * w, i // 7 * h), zoom)
	page.save(path)


def icon(slot, look):
	return Image.open(os.path.join(characters.ROOT, "assets", "sprites", "icons", "gear", "%s_%d.png" % (slot, look))).convert("RGBA")


def listed(script, after, end="]"):
	"""The words in quotes of a list in the game's scripts."""
	text = open(os.path.join(characters.ROOT, "scripts", "systems", script)).read()
	return re.findall(r'"([^"]+)"', text[text.index(after) + len(after):].split(end)[0])


def left_of(rank):
	"""Where a picture of him standing starts: further back with a weapon over his shoulder."""
	return 28 if RIG["anims"][as_held("idle", rank)].get("carried") else 40


def weapon_board(path):
	grades, names = listed("balance.gd", "const GRADES := ["), listed("gear_db.gd", '\t"weapon": [\n')
	glows = listed("hero_look.gd", "const BLADE_BY_GRADE := [", "\n]")[1::3]
	page = Image.new("RGB", (4 * 490, len(grades) * 200), BACK)
	draw = ImageDraw.Draw(page)
	for rank, name in enumerate(names):
		x, y, grade = rank % 4 * 490, rank // 4 * 200, rank // 4
		on = {**dressed("armor_%d+own" % grade), "glow": tuple(int(glows[grade][i:i + 2], 16) for i in (1, 3, 5))}
		im = icon("weapon", rank)
		solid = Image.new("RGBA", im.size, (235, 230, 220, 255))
		solid.putalpha(im.getchannel("A"))
		paste(page, im, (x + 6, y + 6), 2)
		paste(page, solid, (x + 6, y + 76), 2)
		paste(page, frame(on, "idle", 0, rank).crop((left_of(rank), 34, left_of(rank) + 68, 96)), (x + 74, y - 6), 3)
		blow = "stab" if str(rank) in RIG["stab_grips"] else "attack"
		paste(page, frame(on, blow, RIG["anims"][as_held(blow, rank)]["hit"], rank).crop((24, 22, 128, 100)), (x + 280, y + 24), 2)
		draw.text((x + 8, y + 182), "%s %s, %d star" % (grades[grade], name, rank % 4 + 1), fill="white")
	page.save(path)


def gear(path, zoom=3):
	w, h = 100 * zoom, 64 * zoom
	page = Image.new("RGB", (40 * zoom + 4 * w, player.weapons.GRADES * h), BACK)
	for g in range(player.weapons.GRADES):
		paste(page, icon("armor", g), (4 * zoom, g * h + 16 * zoom), zoom)
		on = dressed("armor_%d+own" % g)
		for star in range(4):
			x, rank = 40 * zoom + star * w, g * 4 + star
			paste(page, icon("weapon", rank), (x, g * h + 16 * zoom), zoom)
			paste(page, frame(on, "idle", 0, rank).crop((left_of(rank), 32, left_of(rank) + 70, 96)), (x + 28 * zoom, g * h), zoom)
	page.save(path)


def gallery(path, looks, zoom=4, wide=8, rank=-1):
	page = Image.new("RGB", (wide * 60 * zoom, -(-len(looks) // wide) * 62 * zoom), BACK)
	draw = ImageDraw.Draw(page)
	for i, (label, on) in enumerate(looks):
		x, y = i % wide * 60 * zoom, i // wide * 62 * zoom
		paste(page, frame(on, "idle", 0, rank).crop((30, 32, 90, 94)), (x, y), zoom)
		draw.text((x + 4, y + 4), label, fill="white")
	page.save(path)


def all_pieces():
	return sorted({p for slot in RIG["slots"] if slot not in ("weapon", "arc") for p in pieces(slot)} - {"base", "plain"})


def mixed(path, count=32):
	rng = random.Random(7)
	looks = []
	for i in range(count):
		on = dressed("base")
		for slot in RIG["slots"]:
			if slot not in ("weapon", "arc", "face") and pieces(slot):
				on[slot] = "%s/%s" % (slot, rng.choice(pieces(slot)))
		looks.append(("", on))
	gallery(path, looks)


def beside(path, look, rank):
	info = json.load(open(os.path.join(characters.ROOT, "assets", "sprites", "enemies", "enemies.json")))
	row = [frame(dressed(look), "idle", 0, rank), frame(dressed(look), "attack", 2, rank)]
	for name in ("bandit", "goblin", "skeleton_raider", "drowned_knight", "bandit_captain", "fallen_castellan"):
		im = Image.open(os.path.join(characters.ROOT, "assets", "sprites", "enemies", name + ".png")).convert("RGBA")
		row.append(im.crop((0, 0, im.width // info[name]["cols"], im.height // len(info[name]["rows"]))))
	row = [im.crop(im.getbbox()) for im in row]
	high = max(im.height for im in row) + 8
	page = Image.new("RGB", (sum(im.width + 6 for im in row) * 4, high * 4), BACK)
	x = 3
	for im in row:
		paste(page, im, (x * 4, (high - 4 - im.height) * 4), 4)
		x += im.width + 6
	page.save(path)


def gif(path, look, ranks):
	on = dressed(look)
	frames, times = [], []
	rank = ranks[0]
	blows = lambda r: [(name, 1, r) for name in ("idle", *RIG["combos"]["stab" if str(r) in RIG["stab_grips"] else "attack"])]
	shown = [(n, k, rank) for n, k in (("idle", 1), ("run", 3))] + blows(rank) + [b for r in ranks[1:] for b in blows(r)] \
		+ [(n, k, rank) for n, k in (("cast", 1), ("raise", 1), ("ram", 1), ("hit", 2), ("death", 1))]
	for name, loops, rank in shown:
		a = RIG["anims"][as_held(name, rank)]
		for _ in range(loops):
			for n in range(len(a["cells"])):
				page = Image.new("RGB", (112 * 4, 98 * 4), BACK)
				paste(page, frame(on, name, n, rank).crop((14, 0, 126, 98)), (0, 0), 4)
				frames.append(page)
				times.append(round(1000 / a["fps"]) + (500 if name in ("death", "raise") and n == len(a["cells"]) - 1 else 0))
	frames[0].save(path, save_all=True, append_images=frames[1:], duration=times, loop=0)


def fit(name):
	n = RIG["anims"]["run"]["cells"].index(player.CELLS.index(player.STRIDE))
	x, y = MARGIN + player.AT[0], MARGIN + player.AT[1]
	frame(dressed(name), "run", n).crop((x, y, x + 48, y + 48)).save(os.path.join(player.RAW, "clothes", name + "_fit.png"))


def main():
	mode, path = sys.argv[1], sys.argv[2]
	zoom = int(sys.argv[sys.argv.index("--zoom") + 1]) if "--zoom" in sys.argv else 3
	rest = [a for i, a in enumerate(sys.argv[3:], 3) if a != "--zoom" and sys.argv[i - 1] != "--zoom"]
	look, rank = (rest + ["base"])[0], int(rest[1]) if len(rest) > 1 else 0
	if mode == "--anims":
		anims(path, look, rank, zoom)
	elif mode == "--pieces":
		gallery(path, [(p, dressed(p + "+own" if p.startswith("armor") else p)) for p in all_pieces()])
	elif mode == "--gear":
		gear(path)
	elif mode == "--weapons":
		weapon_board(path)
	elif mode == "--poses":
		poses(path, look, rank or 11)
	elif mode == "--mixed":
		mixed(path)
	elif mode == "--beside":
		beside(path, look, rank)
	elif mode == "--gif":
		gif(path, look, [int(r) for r in rest[1:]] or [rank])
	elif mode == "--fit":
		fit(path)


if __name__ == "__main__":
	main()
