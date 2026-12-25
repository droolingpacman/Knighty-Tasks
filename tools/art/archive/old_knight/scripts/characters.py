"""Turns PixelLab frames (tools/art/pixellab/, made by pixellab.py) into game sprite sheets.

Run from anywhere (no network, no cost):
    python3 tools/art/characters.py [--preview out.png] [--gif out.gif]

The knight's and the ordinary enemies' sheets have 64x64 frames with the feet on row 59.

Here it writes the enemies; armor.py takes the hero's frames apart into layers with the tools below. His sheets
have rows idle, run and attack, 9 columns, facing right, and are indexed: the red channel holds palette slot x 4,
so the shader can recolor him. The .json beside a sheet is its palette: {"slots": [[color, material], ...],
"refs": {material: color}}. HeroLook shifts each material's colors so that its ref lands on the chosen color.
assets/sprites/enemies/<kind>.png: a row per animation (walk, attack, death, a boss's special), facing left, in full color;
enemies.json: their measures, which scripts/battle/enemy_sprite.gd reads. A boss's frames are 128x128, a trial monster's as big as it needs.
"""

import colorsys
import json
import os
import sys

from PIL import Image

from pixel import dither

import weapons

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(HERE, "pixellab")
FRAME = 64
FEET_ROW = 59
INK = (11, 12, 16)
MAX_SLOTS = 63  # Slot 0 stays empty (transparent).

# Frames used from each PixelLab animation (frame 0 is the start pose PixelLab keeps), and the column of
# the body's center in the game frame (BattleView HERO_ANCHOR).
HERO = {
	"rows": [("idle", [0, 1, 2, 3]), ("run", [1, 2, 3, 4, 5, 6, 7, 8]), ("attack", [4, 6, 7, 8, 8])],
	"anchor": 28,
	"cols": 9,
}
# The enemies are images of images.json, folder "enemies", with their animations. Here: the frame each blow lands on, and how
# high one that flies hovers, or over how many rows smoke that PixelLab cut off at the top thins out.
ENEMIES = {
	"boar": {"attack": 6}, "wolf": {"attack": 5}, "old_tusker": {"attack": 5, "special": 7},
	"goblin": {"attack": 5}, "cave_rat": {"attack": 6}, "goblin_king": {"attack": 4, "special": 3},
	"bandit": {"attack": 5}, "bandit_brute": {"attack": 5}, "bandit_captain": {"attack": 4, "special": 4},
	"spore_hag": {"attack": 5}, "blight_spider": {"attack": 5}, "rot_stag": {"attack": 5, "special": 5},
	"drowned_knight": {"attack": 4}, "bog_leech": {"attack": 5}, "bog_troll": {"attack": 5, "special": 4},
	"frost_wight": {"attack": 5}, "ice_wolf": {"attack": 5}, "frost_giant": {"attack": 4, "special": 4},
	"ghoul": {"attack": 6}, "wraith": {"attack": 3, "lift": 6}, "fallen_castellan": {"attack": 3, "special": 4},
	"plague_doctor": {"attack": 5}, "rat_swarm": {"attack": 5}, "gravekeeper": {"attack": 5, "special": 5},
	"skeleton_raider": {"attack": 6}, "bone_scorpion": {"attack": 3}, "bone_colossus": {"attack": 4, "special": 4},
	"harpy": {"attack": 5, "lift": 8}, "storm_gargoyle": {"attack": 4}, "wyvern": {"attack": 4, "special": 4},
	"cinder_imp": {"attack": 6}, "forge_husk": {"attack": 4}, "cinder_golem": {"attack": 5, "special": 5, "smoke": 14},
	"ink_horror": {"attack": 5}, "living_grimoire": {"attack": 5, "lift": 10}, "archivist": {"attack": 5, "special": 4},
	"hollow_priest": {"attack": 6}, "glass_sentinel": {"attack": 6}, "hollow_saint": {"attack": 4, "special": 4},
	"void_stalker": {"attack": 5}, "eye_spawn": {"attack": 5, "lift": 6}, "spires_maw": {"attack": 3, "special": 5},
}
# The monsters of the promotion trials: images.json, folder "trials". Bigger than the rest up to twice a boss, each in frames that fit it.
# "depth": how many rows higher its far feet are drawn than its near ones. It stands that much nearer on the road, so that the
# far feet touch the road too, instead of hanging over it.
TRIALS = {
	"dire_badger": {"attack": 4, "special": 7, "depth": 4}, "dire_bear": {"attack": 3, "special": 6, "depth": 5}, "ogre": {"attack": 5, "special": 5, "depth": 3},
	"burrow_wyrm": {"attack": 6, "special": 6, "depth": 2}, "griffon": {"attack": 3, "special": 6, "depth": 2},
	"basilisk": {"attack": 4, "special": 5, "depth": 3}, "elder_treant": {"attack": 3, "special": 5, "depth": 2},
	"hydra": {"attack": 2, "special": 5, "depth": 5}, "frozen_mammoth": {"attack": 3, "special": 5, "depth": 3},
	"chimera": {"attack": 4, "special": 3, "depth": 9}, "bone_dragon": {"attack": 4, "special": 4, "depth": 3},
	"storm_cyclops": {"attack": 5, "special": 5, "depth": 6}, "ash_dragon": {"attack": 3, "special": 4, "depth": 5},
	"leviathan": {"attack": 1, "special": 4, "depth": 8}, "fallen_seraph": {"attack": 3, "special": 6, "depth": 5},
	"void_titan": {"attack": 2, "special": 4, "depth": 5}, "world_eater": {"attack": 4, "special": 4, "depth": 12},
}
ENEMY_ROWS = ("walk", "attack", "death", "special", "enter")
REACH = 14  # An enemy's front stands this many columns nearer the knight than its place on the road.
# A material's ref is the color HeroLook moves onto the chosen one: the weighted mean of its colors, or for
# the blade its commonest color, the glow, since the white core would hide it.
REF_IS_COMMONEST = ("blade",)
HEAD_ROWS = 18  # Navy pixels this close to the top of the frame are hair; below, the coat.


def load(name, anim):
	spec = json.load(open(os.path.join(HERE, "characters.json")))[name]
	folder = os.path.join(RAW, name, "Idle", "animations", anim, spec["facing"])
	frames = []
	for f in sorted(os.listdir(folder)):
		frames.append(hard_edged(Image.open(os.path.join(folder, f)).convert("RGBA")))
	return frames


def hard_edged(im):
	"""The picture with every pixel either solid or clear."""
	px = im.load()
	for y in range(im.height):
		for x in range(im.width):
			r, g, b, a = px[x, y]
			px[x, y] = (r, g, b, 255) if a > 110 else (0, 0, 0, 0)
	return im


def placement(frames, anchor):
	"""Offset that puts the feet on FEET_ROW and the center of the feet on `anchor`, from the row's first frame."""
	first = frames[0]
	bottom = first.getbbox()[3] - 1
	cols = [x for x in range(first.width) for y in range(bottom - 5, bottom + 1) if first.getpixel((x, y))[3]]
	return anchor - (min(cols) + max(cols)) // 2, FEET_ROW - bottom


def hero_frames():
	"""[(animation, [(PixelLab frame number, image), ...]), ...] as drawn, the old sword in hand."""
	out = []
	for anim, used in HERO["rows"]:
		frames = load("hero", anim)
		out.append((anim, [(i, frames[i]) for i in used]))
	return out


def build_sheet(rows, anchor, cols, placed_by=None):
	"""`placed_by`: rows of frames whose feet set the placement instead (for a layer that has no feet)."""
	sheet = Image.new("RGBA", (cols * FRAME, len(rows) * FRAME))
	for r, frames in enumerate(rows):
		dx, dy = placement((placed_by or rows)[r], anchor)
		for c, im in enumerate(frames):
			cell = Image.new("RGBA", (FRAME, FRAME))
			cell.paste(im, (dx, dy), im)
			sheet.alpha_composite(cell, (c * FRAME, r * FRAME))
	return sheet


def material(rgb, y, top):
	"""Which recolorable part a hero pixel belongs to, or "" to keep its color."""
	h, s, v = colorsys.rgb_to_hsv(*[c / 255 for c in rgb])
	h *= 360
	if v < 0.14:
		return "ink"
	if (h >= 320 or h < 5) and s > 0.75:
		return "scarf"
	if 200 <= h <= 225 and s > 0.5 and v > 0.55:
		return "eyes"
	if 160 <= h <= 200 and v > 0.85:
		return "blade"
	if 180 <= h <= 215 and s < 0.32 and v > 0.5:
		return "armor"
	if 215 <= h <= 242 and v < 0.7:
		return "hair" if y < top + HEAD_ROWS else "coat"
	if h < 40 and v > 0.7 and s < 0.66:
		return "skin"
	return ""


def index_hero(sheet, materials=None):
	"""Indexes the hero sheet: each (color, material) pair becomes a palette slot, merging the closest
	colors of a material until they fit. Returns the indexed image and the palette description.
	`materials` ({pixel: material}) says what each pixel is instead of going by its color (armor.py)."""
	px = sheet.load()
	tops = {}
	for cy in range(sheet.height // FRAME):
		for cx in range(sheet.width // FRAME):
			box = sheet.crop((cx * FRAME, cy * FRAME, (cx + 1) * FRAME, (cy + 1) * FRAME)).getbbox()
			tops[(cx, cy)] = (box[1] + cy * FRAME) if box else 0
	counts, where = {}, {}
	for y in range(sheet.height):
		for x in range(sheet.width):
			p = px[x, y]
			if not p[3]:
				continue
			key = (p[:3], materials[(x, y)] if materials else material(p[:3], y, tops[(x // FRAME, y // FRAME)]))
			if key[1] == "ink":
				key = (INK, "ink")
			counts[key] = counts.get(key, 0) + 1
			where[(x, y)] = key
	merged = {k: k for k in counts}
	live = dict(counts)
	while len(live) > MAX_SLOTS:
		best = None
		keys = list(live)
		for i, a in enumerate(keys):
			for b in keys[i + 1:]:
				if a[1] != b[1]:
					continue
				d = sum((p - q) ** 2 for p, q in zip(a[0], b[0]))
				if best is None or d < best[0]:
					best = (d, a, b)
		_, a, b = best
		keep, drop = (a, b) if live[a] >= live[b] else (b, a)
		live[keep] += live.pop(drop)
		for k, v in merged.items():
			if v == drop:
				merged[k] = keep
	slots = sorted(live, key=lambda k: (k[1], sum(k[0])))
	index = {k: i + 1 for i, k in enumerate(slots)}
	out = Image.new("RGBA", sheet.size)
	opx = out.load()
	for (x, y), key in where.items():
		opx[x, y] = (index[merged[key]] * 4, 0, 0, 255)
	refs = {}
	for mat in sorted({k[1] for k in slots if k[1] not in ("", "ink")}):
		members = [(k, n) for k, n in live.items() if k[1] == mat]
		total = sum(n for _, n in members)
		if mat in REF_IS_COMMONEST:
			rgb = max(members, key=lambda m: m[1])[0][0]
		else:
			rgb = tuple(round(sum(k[0][i] * n for k, n in members) / total) for i in range(3))
		refs[mat] = "#%02x%02x%02x" % rgb
	info = {"slots": [["#%02x%02x%02x" % k[0], k[1]] for k in slots], "refs": refs}
	return out, info


def in_color(layer, tint=None):
	"""A layer of the hero (such as "body/coat") in its drawn colors, or a material in `tint`'s color instead."""
	path = os.path.join(ROOT, "assets", "sprites", "hero", layer)
	im = Image.open(path + ".png").convert("RGBA")
	info = json.load(open(path + ".json"))
	px = im.load()
	for y in range(im.height):
		for x in range(im.width):
			if px[x, y][3]:
				color, mat = info["slots"][px[x, y][0] // 4 - 1]
				c = [int(color[i:i + 2], 16) for i in (1, 3, 5)]
				if tint and mat in tint:
					ref = [int(info["refs"][mat][i:i + 2], 16) for i in (1, 3, 5)]
					c = [min(255, max(0, round(t * max(c) / max(ref)))) for t in tint[mat]]
				px[x, y] = tuple(c) + (255,)
	return im


def stacked(layers, hand, rank):
	"""The hero's layers in color, bottom to top, holding the weapon of a rank in the `hand` layer. 96x96 frames, as the
	weapon has (weapons.CELL)."""
	held = Image.open(os.path.join(ROOT, "assets", "sprites", "hero", "held", "weapon_%d.png" % rank)).convert("RGBA")
	big, margin = weapons.CELL, weapons.MARGIN
	out = Image.new("RGBA", held.size)
	for im in layers + [held, hand]:
		if im is held:
			out.alpha_composite(held)
			continue
		for i in range(HERO["cols"] * len(HERO["rows"])):
			c, r = i % HERO["cols"], i // HERO["cols"]
			out.alpha_composite(im.crop((c * FRAME, r * FRAME, (c + 1) * FRAME, (r + 1) * FRAME)), (c * big + margin, r * big + margin))
	return out


def attack_frames(layers, hand, rank):
	"""The five frames of his attack with a weapon, 112x96: its slash, or its thrust (weapons.THRUST), as HeroSprite
	plays them. `layers` as for stacked(), the slash arc last."""
	big, margin = weapons.CELL, weapons.MARGIN
	thrusts = rank in weapons.THRUSTS
	whole = None if thrusts else stacked(layers, hand, rank)
	held = Image.open(os.path.join(ROOT, "assets", "sprites", "hero", "held", "weapon_%d.png" % rank)).convert("RGBA")
	out = []
	for n, ((r, c), move, _, _) in enumerate(weapons.THRUST):
		frame = Image.new("RGBA", (big + 16, big))
		if not thrusts:
			frame.paste(whole.crop((n * big, 2 * big, (n + 1) * big, 3 * big)), (8, 0))
			out.append(frame)
			continue
		for im in layers[:-1] + [held, hand]:
			at, size = ((r, c), FRAME) if im is not held else ((0, weapons.THRUST_COLUMN + n), big)
			cell = im.crop((at[1] * size, at[0] * size, (at[1] + 1) * size, (at[0] + 1) * size))
			frame.alpha_composite(cell, (8 + move + (margin if im is not held else 0), margin if im is not held else 0))
		out.append(frame)
	return out


def sample_gif(path):
	"""The hero in his drawn colors playing idle, run and attack (docs/screenshots/hero-sample.gif)."""
	sheet = stacked([in_color(n) for n in ("cape/plain", "body/coat", "head/spiky", "arc")], in_color("hand/coat"), 8)
	big = weapons.CELL
	frames = []
	for row, (_, used) in enumerate(HERO["rows"]):
		for _ in range(2 if row < 2 else 1):
			for col in range(len(used)):
				img = Image.new("RGB", (big, big), (16, 18, 22))
				one = sheet.crop((col * big, row * big, (col + 1) * big, (row + 1) * big))
				img.paste(one, (0, 0), one)
				frames.append(img.crop((8, 24, big, 80)).resize(((big - 8) * 3, 56 * 3), Image.NEAREST))
	frames[0].save(path, save_all=True, append_images=frames[1:], duration=100, loop=0)


def save_json(obj, path):
	with open(path, "w") as f:
		json.dump(obj, f, indent=1)
		f.write("\n")


def thin_smoke(im, top, rows):
	"""The grey smoke over a head, thinned to nothing over the given rows from the top."""
	px = im.load()
	for y in range(im.height):
		for x in range(im.width):
			r, g, b, a = px[x, y]
			if a and y < top + rows and max(r, g, b) - min(r, g, b) < 24 and not dither(x, y, (y - top) / rows):
				px[x, y] = (0, 0, 0, 0)
	return im


def enemy_sheet(name, spec, folder="enemies"):
	"""A row for each animation an enemy has, the standing frame first in each, and its measures for EnemySprite."""
	base = os.path.join(RAW, folder, name + "_")
	rows = [r for r in ENEMY_ROWS if os.path.isdir(base + r)]
	made = []
	for row in rows:
		files = sorted(os.listdir(base + row))
		made.append([hard_edged(Image.open(os.path.join(base + row, f)).convert("RGBA")) for f in files])
	if "smoke" in spec:
		top = made[0][0].getbbox()[1]
		made = [[thin_smoke(im, top, spec["smoke"]) for im in frames] for frames in made]
	size, cols = made[0][0].width, len(made[0])
	sheet = Image.new("RGBA", (size * cols, size * len(rows)))
	for y, frames in enumerate(made):
		for x, im in enumerate(frames):
			sheet.paste(im, (x * size, y * size))
	left, top, right, bottom = made[0][0].getbbox()
	depth = spec.get("depth", 0)
	measures = {"cols": cols, "rows": rows, "strike": {k: v for k, v in spec.items() if k in ENEMY_ROWS}, "boss": "special" in rows, "anchor": left + REACH, "feet": bottom - 1 - depth,
		"top": top, "body": [min((left + right) // 2, left + 26), (top + bottom) // 2], "floats": "lift" in spec, "lift": spec.get("lift", 0)}
	if folder == "trials": # the columns its feet stand in, and the rows between the far ones and the near
		feet = made[0][0].crop((0, bottom - depth - 3, size, bottom)).getbbox()
		measures["shadow"] = [feet[0], feet[2], depth]
	return sheet, measures


def main():
	folder = os.path.join(ROOT, "assets", "sprites", "enemies")
	sheets, infos = [], {}
	for name, spec in ENEMIES.items():
		sheet, infos[name] = enemy_sheet(name, spec)
		sheets.append((name, sheet))
	for name, spec in TRIALS.items():
		sheet, infos[name] = enemy_sheet(name, spec, "trials")
		sheets.append((name, sheet))
	for name, sheet in sheets:
		sheet.save(os.path.join(folder, name + ".png"))
	save_json(infos, os.path.join(folder, "enemies.json"))
	sheets = [sheet for _, sheet in sheets]
	if "--preview" in sys.argv:
		path = sys.argv[sys.argv.index("--preview") + 1]
		w = max(s.width for s in sheets)
		prev = Image.new("RGBA", (w, sum(s.height for s in sheets)), (42, 37, 48, 255))
		y = 0
		for s in sheets:
			prev.alpha_composite(s, (0, y))
			y += s.height
		prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(path)
	if "--gif" in sys.argv:
		sample_gif(sys.argv[sys.argv.index("--gif") + 1])


if __name__ == "__main__":
	main()
