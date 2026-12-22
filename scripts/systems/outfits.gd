class_name Outfits
extends RefCounted
## Outfits: headgear and capes earned by logging tasks, never bought. Two
## tracks: your best logging streak (days in a row with at least one task) and
## the total number of tasks you've ever logged. Pick one on Self › Look.
##
## Art: tools/art/heads.py. "hides_hair": his head is drawn anew (head/<id>); "over": something lies over his
## head or shoulders (gear/<id>); "mantle": the color his collar takes to match a mantle that replaces his
## cape (cape/<id>).

const LIST := [
	{"id": "wayfarer", "name": "Wayfarer's Hood", "track": "streak", "goal": 3, "hides_hair": true},
	{"id": "squire_helm", "name": "Squire's Helm", "track": "total", "goal": 50, "hides_hair": true},
	{"id": "ashen_hood", "name": "Ashen Hood", "track": "streak", "goal": 30, "hides_hair": true},
	{"id": "bone_mask", "name": "Bone Mask", "track": "total", "goal": 250, "over": true},
	{"id": "crimson_mantle", "name": "Crimson Mantle", "track": "streak", "goal": 60,
		"over": true, "mantle": "#6e1226"},
	{"id": "grave_crown", "name": "Grave Crown", "track": "total", "goal": 1000, "over": true},
	{"id": "void_shroud", "name": "Voidwalker Shroud", "track": "streak", "goal": 180,
		"hides_hair": true, "over": true, "mantle": "#3a1a52"},
	{"id": "legend_helm", "name": "Legend's Helm", "track": "streak", "goal": 365,
		"hides_hair": true, "over": true, "mantle": "#c9a24a"},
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
