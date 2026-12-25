"""Turns PixelLab frames (tools/art/pixellab/, made by pixellab.py) into game sprite sheets.

Run from anywhere (no network, no cost):
    python3 tools/art/characters.py [--preview out.png]

Here it writes the enemies: assets/sprites/enemies/<kind>.png, a row per animation (walk, attack, death, a boss's special), facing left, in
full color; and enemies.json, their measures, which scripts/battle/enemy_sprite.gd reads. The ordinary ones have 64x64 frames, a boss's are
128x128, a trial monster's as big as it needs.

The knight's sheets are made by player.py with index_hero() below. They're indexed: the red channel holds palette slot x 4, so the shader can
recolor him. The .json beside a sheet is its palette: {"slots": [[color, material], ...], "refs": {material: color}}. HeroLook shifts each
material's colors so that its ref lands on the chosen color.
"""

import json
import os
import sys

from PIL import Image

from pixel import dither

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(HERE, "pixellab")
INK = (11, 12, 16)
MAX_SLOTS = 63  # Slot 0 stays empty (transparent).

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


def hard_edged(im):
	"""The picture with every pixel either solid or clear."""
	px = im.load()
	for y in range(im.height):
		for x in range(im.width):
			r, g, b, a = px[x, y]
			px[x, y] = (r, g, b, 255) if a > 110 else (0, 0, 0, 0)
	return im


def index_hero(sheet, materials):
	"""Indexes the hero sheet: each (color, material) pair becomes a palette slot, merging the closest
	colors of a material until they fit. Returns the indexed image and the palette description.
	`materials`: {pixel: material}, "" for a color of its own."""
	px = sheet.load()
	counts, where = {}, {}
	for y in range(sheet.height):
		for x in range(sheet.width):
			p = px[x, y]
			if not p[3]:
				continue
			key = (p[:3], materials[(x, y)])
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
	"""A sheet of the knight's (such as "body/coat") in its drawn colors, or a material in `tint`'s color instead."""
	path = os.path.join(ROOT, "assets", "sprites", "player", layer)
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


if __name__ == "__main__":
	main()
