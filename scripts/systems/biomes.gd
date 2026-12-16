class_name Biomes
## Which background the battle shows. On the year-long pace (tests/sim_year.gd)
## the knight reaches each land around day 0, 7, 25, 70, 105, 180, 240 and 330:
## quick changes early, slower ones later. The art is drawn by
## tools/art/world.py and tools/art/biomes.py.

## tint: multiplies the enemies' colors so they look native to the land.
## motes: drifting particles: color, how many, drift in screen px/s, wobble px, flicker (0-1).
const LIST := [
	{"id": "keep", "name": "The Ashen Keep", "from": 1, "tint": Color(1, 1, 1),
		"motes": {"color": Color("8a7f7a"), "count": 16, "drift": Vector2(-14, 10), "wobble": 6.0, "flicker": 0.0}},
	{"id": "blightwood", "name": "The Blightwood", "from": 6, "tint": Color(0.82, 1.0, 0.78),
		"motes": {"color": Color("d4dc72"), "count": 14, "drift": Vector2(-4, -3), "wobble": 14.0, "flicker": 0.8}},
	{"id": "mire", "name": "The Drowned Mire", "from": 10, "tint": Color(0.8, 0.92, 0.85),
		"motes": {"color": Color("e0b860"), "count": 7, "drift": Vector2(3, -2), "wobble": 22.0, "flicker": 0.6}},
	{"id": "frostpass", "name": "Frostfang Pass", "from": 13, "tint": Color(0.78, 0.9, 1.1),
		"motes": {"color": Color("e8eef6"), "count": 45, "drift": Vector2(-28, 38), "wobble": 8.0, "flicker": 0.0}},
	{"id": "bonewaste", "name": "The Bone Wastes", "from": 17, "tint": Color(1.05, 0.9, 0.72),
		"motes": {"color": Color("c8905a"), "count": 30, "drift": Vector2(-80, 5), "wobble": 4.0, "flicker": 0.2}},
	{"id": "emberhold", "name": "Emberhold", "from": 21, "tint": Color(1.1, 0.72, 0.62),
		"motes": {"color": Color("f49a44"), "count": 32, "drift": Vector2(10, -34), "wobble": 10.0, "flicker": 0.7}},
	{"id": "cathedral", "name": "The Hollow Cathedral", "from": 24, "tint": Color(0.88, 0.82, 1.05),
		"motes": {"color": Color("a898c0"), "count": 20, "drift": Vector2(4, 5), "wobble": 10.0, "flicker": 0.4}},
	{"id": "abyss", "name": "The Abyssal Spire", "from": 27, "tint": Color(0.72, 0.85, 1.1),
		"motes": {"color": Color("4fd1e0"), "count": 22, "drift": Vector2(0, -18), "wobble": 8.0, "flicker": 0.8}},
]
const LAYERS := ["sky", "far", "mid", "fog", "ground"]

static var _textures := {}


static func chapter_of(stage: int) -> int:
	return stage / Balance.STAGES_PER_CHAPTER + 1


static func for_chapter(chapter: int) -> Dictionary:
	var found: Dictionary = LIST[0]
	for b in LIST:
		if chapter >= b["from"]:
			found = b
	return found


static func for_stage(stage: int) -> Dictionary:
	return for_chapter(chapter_of(stage))


## The biome's five layer textures, by layer name. Loaded once.
static func layers(id: String) -> Dictionary:
	if not _textures.has(id):
		var t := {}
		for layer in LAYERS:
			t[layer] = load("res://assets/sprites/world/%s/%s.png" % [id, layer])
		_textures[id] = t
	return _textures[id]
