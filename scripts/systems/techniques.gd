class_name Techniques
extends RefCounted
## Techniques: three paths of four, bought with Scrolls. Each is a multiplier of its own, so its levels are worth as much late in
## the year as early. Row by row they open with promotions and with levels learned in the rows before; a row also opens its
## Forms (Forms), one of which he can fight with.

## Path -> [name, what it's about, its color]. An icon stands for each: the Technique in EMBLEMS.
const PATHS := {
	"steel": ["Steel", "his blade", Color("7fa8d8")],
	"ember": ["Ember", "his skills", Color("f0a040")],
	"oak": ["Oak", "what lasts", Color("6fcf6a")],
}
const EMBLEMS := {"steel": "sharpen", "ember": "focus", "oak": "tenacity"}

## id -> its name, path, row, % a level gives, highest level, and what it does. Icons: assets/sprites/icons/techniques/<id>.png.
const LIST := {
	"sharpen": {"name": "Sharpened Edge", "path": "steel", "row": 0, "pct": 1.0, "max": 25, "does": "+%s ATK"},
	"keen_eye": {"name": "Keen Eye", "path": "steel", "row": 1, "pct": 0.4, "max": 25, "does": "+%s crit chance"},
	"rhythm": {"name": "Battle Rhythm", "path": "steel", "row": 2, "pct": 1.0, "max": 20, "does": "+%s attack speed"},
	"butcher": {"name": "Butcher", "path": "steel", "row": 3, "pct": 2.0, "max": 25, "does": "+%s crit damage"},
	"focus": {"name": "Focus", "path": "ember", "row": 0, "pct": 2.0, "max": 25, "does": "+%s skill damage"},
	"quick_mind": {"name": "Quickened Mind", "path": "ember", "row": 1, "pct": 1.0, "max": 20, "does": "-%s cooldowns"},
	"long_breath": {"name": "Long Breath", "path": "ember", "row": 2, "pct": 1.0, "max": 25, "does": "+%s buff time"},
	"arcana": {"name": "Ashen Arcana", "path": "ember", "row": 3, "pct": 3.0, "max": 25, "does": "+%s big hits"},
	"iron_hide": {"name": "Iron Hide", "path": "oak", "row": 0, "pct": 1.0, "max": 25, "does": "+%s HP"},
	"plunder": {"name": "Plunder", "path": "oak", "row": 1, "pct": 2.0, "max": 25, "does": "+%s Gold"},
	"tenacity": {"name": "Tenacity", "path": "oak", "row": 2, "pct": 8.0, "max": 25, "does": "+%s HP regen"},
	"fortune": {"name": "Fortune", "path": "oak", "row": 3, "pct": 2.0, "max": 25, "does": "+%s EXP"},
}

## Per row: the rank it needs, the levels needed in the rows before, and the Scrolls its first levels cost.
const ROWS := [{"rank": 2, "levels": 0, "cost": 3.0}, {"rank": 4, "levels": 15, "cost": 8.0}, {"rank": 6, "levels": 40, "cost": 20.0},
	{"rank": 9, "levels": 80, "cost": 50.0}]
const COST_GROWTH := 1.12


static func icon(id: String) -> Texture2D:
	return load("res://assets/sprites/icons/techniques/%s.png" % id)


## Its path's color. Forms have one too.
static func color(id: String) -> Color:
	return PATHS[(Forms.LIST if Forms.LIST.has(id) else LIST)[id]["path"]][2]


## A path's Techniques, from its first row on.
static func ids_in_path(path: String) -> Array:
	return LIST.keys().filter(func(id): return LIST[id]["path"] == path)


static func level(state: PlayerState, id: String) -> int:
	return state.techniques.get(id, 0)


## Levels learned in one path.
static func path_levels(state: PlayerState, path: String) -> int:
	return ids_in_path(path).reduce(func(sum, id): return sum + level(state, id), 0)


static func total_levels(state: PlayerState) -> int:
	return state.techniques.values().reduce(func(a, b): return a + b, 0)


static func levels_before_row(state: PlayerState, row: int) -> int:
	var total := 0
	for id in state.techniques:
		if LIST[id]["row"] < row:
			total += state.techniques[id]
	return total


static func row_open(state: PlayerState, row: int) -> bool:
	return state.rank >= ROWS[row]["rank"] and levels_before_row(state, row) >= ROWS[row]["levels"]


## What a closed row waits for, the rank first: "Opens at Paladin", "Opens at 80 levels (62)".
static func row_needs(state: PlayerState, row: int) -> String:
	if state.rank < ROWS[row]["rank"]:
		return "Opens at %s" % Promotion.name_of(ROWS[row]["rank"])
	return "Opens at %d levels (%d)" % [ROWS[row]["levels"], levels_before_row(state, row)]


static func cost(state: PlayerState, id: String) -> int:
	return int(ceil(ROWS[LIST[id]["row"]]["cost"] * pow(COST_GROWTH, level(state, id))))


static func is_maxed(state: PlayerState, id: String) -> bool:
	return level(state, id) >= LIST[id]["max"]


static func can_buy(state: PlayerState, id: String) -> bool:
	return row_open(state, LIST[id]["row"]) and not is_maxed(state, id) \
		and state.currencies["scrolls"] >= cost(state, id)


static func buy(state: PlayerState, id: String) -> bool:
	if not can_buy(state, id):
		return false
	state.currencies["scrolls"] -= cost(state, id)
	state.techniques[id] = level(state, id) + 1
	return true


## What a Technique gives now, as a fraction: 0.2 for +20%.
static func bonus(state: PlayerState, id: String) -> float:
	return LIST[id]["pct"] * level(state, id) / 100.0


static func effect_text(id: String, lvl: int) -> String:
	return LIST[id]["does"] % amount_text(id, lvl)


## The number alone: "5.6%".
static func amount_text(id: String, lvl: int) -> String:
	var v: float = LIST[id]["pct"] * lvl
	return "%s%%" % String.num(v, 1).trim_suffix(".0")
