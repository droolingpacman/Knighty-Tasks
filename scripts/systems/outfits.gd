class_name Outfits
extends RefCounted
## Outfits: headgear and capes earned by logging tasks, never bought. Two
## tracks: your best logging streak (days in a row with at least one task) and
## the total number of tasks you've ever logged. Pick one on Hero › Look.
##
## Art: tools/art/hero.py (HEADGEAR, mantle, cape). Colors fill the u/U/v/x slots.

const LIST := [
	{"id": "wayfarer", "name": "Wayfarer's Hood", "track": "streak", "goal": 3,
		"front": ["hood"], "cape": false, "hides_hair": true,
		"colors": ["#5a4632", "#7a6248", "#3a2c20", "#3a2c20"]},
	{"id": "squire_helm", "name": "Squire's Helm", "track": "total", "goal": 50,
		"front": ["helm"], "cape": false, "hides_hair": true,
		"colors": ["#6b7480", "#a3adba", "#454b55", "#a08040"]},
	{"id": "ashen_hood", "name": "Ashen Hood", "track": "streak", "goal": 30,
		"front": ["hood"], "cape": false, "hides_hair": true,
		"colors": ["#4a4c52", "#6a6d75", "#2a2b30", "#f0a040"]},
	{"id": "bone_mask", "name": "Bone Mask", "track": "total", "goal": 250,
		"front": ["mask"], "cape": false, "hides_hair": false,
		"colors": ["#d8d0bc", "#f4ecdc", "#6a6050", "#d8d0bc"]},
	{"id": "crimson_mantle", "name": "Crimson Mantle", "track": "streak", "goal": 60,
		"front": ["mantle"], "cape": true, "hides_hair": false,
		"colors": ["#7a1717", "#a83030", "#4a0e0e", "#e0b84a"]},
	{"id": "grave_crown", "name": "Grave Crown", "track": "total", "goal": 1000,
		"front": ["crown"], "cape": false, "hides_hair": false,
		"colors": ["#8a7a48", "#c8b880", "#5a4e2c", "#5ae08a"]},
	{"id": "void_shroud", "name": "Voidwalker Shroud", "track": "streak", "goal": 180,
		"front": ["hood", "mantle"], "cape": true, "hides_hair": true,
		"colors": ["#24182e", "#3c2a4e", "#120a18", "#a95fe0"]},
	{"id": "legend_helm", "name": "Legend's Helm", "track": "streak", "goal": 365,
		"front": ["greathelm", "mantle"], "cape": true, "hides_hair": true,
		"colors": ["#c9a24a", "#f4e0a0", "#8a6a2a", "#f4f0e8"]},
]


static func find(id: String) -> Dictionary:
	for o in LIST:
		if o["id"] == id:
			return o
	return {}


## How far along an outfit's track you are.
static func progress(journal: Journal, outfit: Dictionary) -> int:
	return journal.best_day_streak() if outfit["track"] == "streak" else journal.total_logged()


static func is_unlocked(journal: Journal, id: String) -> bool:
	var o := find(id)
	return not o.is_empty() and progress(journal, o) >= o["goal"]


## Unlocked outfit ids, in list order.
static func unlocked(journal: Journal) -> Array:
	var streak := journal.best_day_streak()
	var total := journal.total_logged()
	var out := []
	for o in LIST:
		if (streak if o["track"] == "streak" else total) >= o["goal"]:
			out.append(o["id"])
	return out


## "30-day logging streak" / "250 tasks logged"
static func requirement(outfit: Dictionary) -> String:
	if outfit["track"] == "streak":
		return "%d-day logging streak" % outfit["goal"]
	return "%d tasks logged" % outfit["goal"]


## The first outfit (in list order) still locked, or {}.
static func next_locked(journal: Journal) -> Dictionary:
	var have := unlocked(journal)
	for o in LIST:
		if not o["id"] in have:
			return o
	return {}
