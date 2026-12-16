class_name PlayerState
extends RefCounted
## Everything that gets saved: currencies, upgrades, gear, progress, appearance.
## Plain data only. Rules live in scripts/systems/.

const VERSION := 1

var gold := 0.0
var currencies := {"stars": 0, "ingots": 0, "crystals": 0, "hearts": 0, "scrolls": 0}
var growth := {"atk": 0, "hp": 0, "regen": 0, "crit_rate": 0, "crit_dmg": 0, "atk_speed": 0}
var training := {"power": 0, "vitality": 0}

## item id -> {"count": spare copies, "level": enhance level}. Present = unlocked forever.
var items := {}
## slot -> rank of the equipped item, or -1.
var equipped := {"weapon": -1, "armor": -1, "ring": -1, "amulet": -1}
## banner -> {"pulls": total pulls, "pity": pulls since last Moonsteel+}
var summons := {"weapon": {"pulls": 0, "pity": 0}, "armor": {"pulls": 0, "pity": 0}, "accessory": {"pulls": 0, "pity": 0}}

var stage := 0 ## Current stage index (0 = 1-1).
var best_stage := 0 ## Highest stage index reached.
var kills := 0 ## Kills on the current stage toward the boss.

var appearance := HeroLook.default_look()
var settings := {"auto_equip": true, "auto_boss": true}
var last_seen := 0 ## Unix time of the last save.


## A brand-new save: the knight starts with a rusty blade and a tattered coat.
static func new_game() -> PlayerState:
	var s := PlayerState.new()
	Armory.add_item(s, "weapon", 0)
	Armory.add_item(s, "armor", 0)
	return s


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"gold": gold,
		"currencies": currencies,
		"growth": growth,
		"training": training,
		"items": items,
		"equipped": equipped,
		"summons": summons,
		"stage": stage,
		"best_stage": best_stage,
		"kills": kills,
		"appearance": appearance,
		"settings": settings,
		"last_seen": last_seen,
	}


static func from_dict(d: Dictionary) -> PlayerState:
	var s := PlayerState.new()
	s.gold = float(d.get("gold", 0.0))
	_merge_ints(s.currencies, d.get("currencies", {}))
	_merge_ints(s.growth, d.get("growth", {}))
	_merge_ints(s.training, d.get("training", {}))
	_merge_ints(s.equipped, d.get("equipped", {}))
	for id in d.get("items", {}):
		var it: Dictionary = d["items"][id]
		s.items[id] = {"count": int(it.get("count", 0)), "level": int(it.get("level", 0))}
	for banner in s.summons:
		var saved: Dictionary = d.get("summons", {}).get(banner, {})
		s.summons[banner] = {"pulls": int(saved.get("pulls", 0)), "pity": int(saved.get("pity", 0))}
	s.stage = int(d.get("stage", 0))
	s.best_stage = int(d.get("best_stage", 0))
	s.kills = int(d.get("kills", 0))
	for key in s.appearance:
		if d.get("appearance", {}).has(key):
			s.appearance[key] = d["appearance"][key]
	for key in s.settings:
		if d.get("settings", {}).has(key):
			s.settings[key] = d["settings"][key]
	s.last_seen = int(d.get("last_seen", 0))
	return s


## Copies known keys from `src` into `dst` as ints (JSON turns ints into floats).
static func _merge_ints(dst: Dictionary, src: Dictionary) -> void:
	for key in dst:
		if src.has(key):
			dst[key] = int(src[key])
