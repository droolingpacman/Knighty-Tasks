class_name Biomes
## Which background the battle shows. When the year sim reaches each land is in
## docs/ART_DIRECTION.md (Biomes): quick changes early, slower ones later. The art is drawn by
## tools/art/world.py and tools/art/biomes.py.

## areas: a named place for each chapter of the land, shown with the stage's zone
## numeral ("Rotwood Hollow III"). Spare ones wait for the land to grow. The last land repeats its last area forever.
## enemies, boss: who fights there (EnemySprite's kinds). A boss with no art of its own is a regular enemy, drawn bigger.
## tint: multiplies the enemies' colors so they look native to the land.
## motes: drifting particles: color, how many, drift in screen px/s, wobble px, flicker (0-1).
const LIST := [
	{"id": "kingswood", "name": "The Kingswood", "from": 1,
		"areas": ["Acorn Trail", "Wolfsong Glade", "Tusker's Hollow"],
		"enemies": ["boar", "wolf"], "boss": "old_tusker",
		"tint": Color(1, 1, 1),
		"motes": {"color": Color("e0c860"), "count": 12, "drift": Vector2(-8, 9), "wobble": 16.0, "flicker": 0.3}},
	{"id": "warrens", "name": "The Goblin Warrens", "from": 4,
		"areas": ["Stick-Fort Gate", "Stewpot Row", "The King's Burrow"],
		"enemies": ["goblin", "cave_rat"], "boss": "goblin_king",
		"tint": Color(1, 1, 1),
		"motes": {"color": Color("f0a050"), "count": 14, "drift": Vector2(6, -20), "wobble": 9.0, "flicker": 0.6}},
	{"id": "blightwood", "name": "The Blightwood", "from": 7,
		"areas": ["Rotwood Hollow", "Sporefall Glade", "Witchroot Path", "The Weeping Grove"],
		"enemies": ["ghoul", "wraith"], "boss": "wraith",
		"tint": Color(0.82, 1.0, 0.78),
		"motes": {"color": Color("d4dc72"), "count": 14, "drift": Vector2(-4, -3), "wobble": 14.0, "flicker": 0.8}},
	{"id": "mire", "name": "The Drowned Mire", "from": 10,
		"areas": ["Sunken Causeway", "Lantern Fen", "The Drowned Abbey"],
		"enemies": ["ghoul", "wraith"], "boss": "ghoul",
		"tint": Color(0.8, 0.92, 0.85),
		"motes": {"color": Color("e0b860"), "count": 7, "drift": Vector2(3, -2), "wobble": 22.0, "flicker": 0.6}},
	{"id": "frostpass", "name": "Frostfang Pass", "from": 13,
		"areas": ["Rimeward Climb", "Wolfjaw Ledge", "The Frozen Stair", "Frostfang Summit"],
		"enemies": ["ghoul", "wraith"], "boss": "wraith",
		"tint": Color(0.78, 0.9, 1.1),
		"motes": {"color": Color("e8eef6"), "count": 45, "drift": Vector2(-28, 38), "wobble": 8.0, "flicker": 0.0}},
	{"id": "keep", "name": "The Ashen Keep", "from": 15,
		"areas": ["Ashen Gate", "Cinder Yard", "Gallows Walk", "Broken Chapel", "The Burnt Hall"],
		"enemies": ["ghoul", "wraith"], "boss": "ghoul",
		"tint": Color(1, 1, 1),
		"motes": {"color": Color("8a7f7a"), "count": 16, "drift": Vector2(-14, 10), "wobble": 6.0, "flicker": 0.0}},
	{"id": "bonewaste", "name": "The Bone Wastes", "from": 17,
		"areas": ["Ash Dunes", "Ribcage Flats", "Marrow Pits", "The Colossus Bed"],
		"enemies": ["ghoul", "wraith"], "boss": "wraith",
		"tint": Color(1.05, 0.9, 0.72),
		"motes": {"color": Color("c8905a"), "count": 30, "drift": Vector2(-80, 5), "wobble": 4.0, "flicker": 0.2}},
	{"id": "emberhold", "name": "Emberhold", "from": 20,
		"areas": ["Slag Gate", "Cinder Forges", "The Molten Throne"],
		"enemies": ["ghoul", "wraith"], "boss": "ghoul",
		"tint": Color(1.1, 0.72, 0.62),
		"motes": {"color": Color("f49a44"), "count": 32, "drift": Vector2(10, -34), "wobble": 10.0, "flicker": 0.7}},
	{"id": "cathedral", "name": "The Hollow Cathedral", "from": 23,
		"areas": ["Hollow Nave", "Choir of Echoes", "The Bell Tower"],
		"enemies": ["ghoul", "wraith"], "boss": "wraith",
		"tint": Color(0.88, 0.82, 1.05),
		"motes": {"color": Color("a898c0"), "count": 20, "drift": Vector2(4, 5), "wobble": 10.0, "flicker": 0.4}},
	{"id": "abyss", "name": "The Abyssal Spire", "from": 26,
		"areas": ["Void Steps", "Shattered Rampart", "Starless Bridge", "Abyssal Gallery", "Spire's Heart", "The Final Dark"],
		"enemies": ["ghoul", "wraith"], "boss": "ghoul",
		"tint": Color(0.72, 0.85, 1.1),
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


## Index in LIST of the land a stage belongs to.
static func index_for_stage(stage: int) -> int:
	return LIST.find(for_stage(stage))


## First stage index of land `i`.
static func first_stage(i: int) -> int:
	return (int(LIST[i]["from"]) - 1) * Balance.STAGES_PER_CHAPTER


## One past the last stage index of land `i`, or -1 for the last land (it goes on forever).
static func end_stage(i: int) -> int:
	return first_stage(i + 1) if i + 1 < LIST.size() else -1


## The named area of the stage's chapter.
static func area_name(stage: int) -> String:
	var b := for_stage(stage)
	var areas: Array = b["areas"]
	var k: int = chapter_of(stage) - int(b["from"])
	return areas[mini(k, areas.size() - 1)]


## The stage's zone inside its area: I to X.
static func zone(stage: int) -> String:
	return roman(stage % Balance.STAGES_PER_CHAPTER + 1)


## "Rotwood Hollow III": what the stage bar and the region map call a stage.
static func place_name(stage: int) -> String:
	return "%s %s" % [area_name(stage), zone(stage)]


static func roman(n: int) -> String:
	var out := ""
	for pair in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= pair[0]:
			out += pair[1]
			n -= pair[0]
	return out


## The biome's five layer textures, by layer name. Loaded once.
static func layers(id: String) -> Dictionary:
	if not _textures.has(id):
		var t := {}
		for layer in LAYERS:
			t[layer] = load("res://assets/sprites/world/%s/%s.png" % [id, layer])
		_textures[id] = t
	return _textures[id]
