class_name Biomes
## Which background the battle shows. The knight crosses a new land every few
## chapters, roughly one a month on the year-long pace; the art for each is
## drawn by tools/art/world.py and tools/art/biomes.py.

const LIST := [
	{"id": "keep", "name": "The Ashen Keep", "from": 1},
	{"id": "blightwood", "name": "The Blightwood", "from": 5},
	{"id": "mire", "name": "The Drowned Mire", "from": 9},
	{"id": "frostpass", "name": "Frostfang Pass", "from": 13},
	{"id": "bonewaste", "name": "The Bone Wastes", "from": 18},
	{"id": "emberhold", "name": "Emberhold", "from": 22},
	{"id": "cathedral", "name": "The Hollow Cathedral", "from": 27},
	{"id": "abyss", "name": "The Abyssal Spire", "from": 32},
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
