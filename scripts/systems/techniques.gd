class_name Techniques
extends RefCounted
## Techniques: a small passive tree bought with Scrolls. Rows open with
## promotions and with points spent in the rows above.

## id -> [name, row, stat, value per level, max level, description]
const LIST := {
	"sharpen": ["Sharpened Edge", 0, "atk_pct", 4.0, 25, "+%s ATK"],
	"iron_hide": ["Iron Hide", 0, "hp_pct", 4.0, 25, "+%s HP"],
	"plunder": ["Plunder", 0, "gold_pct", 4.0, 25, "+%s Gold found"],
	"keen_eye": ["Keen Eye", 1, "crit_rate", 0.4, 25, "+%s crit chance"],
	"focus": ["Focus", 1, "skill_pct", 5.0, 25, "+%s skill damage"],
	"butcher": ["Butcher", 1, "crit_dmg_pct", 6.0, 25, "+%s crit damage"],
	"quick_mind": ["Quickened Mind", 2, "cdr", 1.0, 20, "-%s skill cooldowns"],
	"rhythm": ["Battle Rhythm", 2, "atk_speed_pct", 1.0, 20, "+%s attack speed"],
	"tenacity": ["Tenacity", 2, "regen_pct", 8.0, 25, "+%s HP regen"],
	"mastery": ["Weapon Mastery", 3, "atk_pct", 15.0, 15, "+%s ATK"],
	"arcana": ["Ashen Arcana", 3, "skill_pct", 15.0, 15, "+%s skill damage"],
	"fortune": ["Fortune", 3, "gold_pct", 15.0, 15, "+%s Gold found"],
}

## Per row: [promotion rank needed, points spent in earlier rows needed, Scroll cost base].
const ROWS := [[2, 0, 3.0], [4, 15, 8.0], [6, 40, 20.0], [9, 80, 50.0]]
const COST_GROWTH := 1.12


static func ids_in_row(row: int) -> Array:
	return LIST.keys().filter(func(id): return LIST[id][1] == row)


static func level(state: PlayerState, id: String) -> int:
	return state.techniques.get(id, 0)


static func points_before_row(state: PlayerState, row: int) -> int:
	var total := 0
	for id in state.techniques:
		if LIST[id][1] < row:
			total += state.techniques[id]
	return total


static func row_open(state: PlayerState, row: int) -> bool:
	return state.rank >= ROWS[row][0] and points_before_row(state, row) >= ROWS[row][1]


static func cost(state: PlayerState, id: String) -> int:
	return int(ceil(ROWS[LIST[id][1]][2] * pow(COST_GROWTH, level(state, id))))


static func is_maxed(state: PlayerState, id: String) -> bool:
	return level(state, id) >= LIST[id][4]


static func can_buy(state: PlayerState, id: String) -> bool:
	return row_open(state, LIST[id][1]) and not is_maxed(state, id) \
		and state.currencies["scrolls"] >= cost(state, id)


static func buy(state: PlayerState, id: String) -> bool:
	if not can_buy(state, id):
		return false
	state.currencies["scrolls"] -= cost(state, id)
	state.techniques[id] = level(state, id) + 1
	return true


## Sum of every technique's bonus to `stat`.
static func total(state: PlayerState, stat: String) -> float:
	var t := 0.0
	for id in state.techniques:
		if LIST[id][2] == stat:
			t += LIST[id][3] * state.techniques[id]
	return t


static func effect_text(id: String, lvl: int) -> String:
	var v: float = LIST[id][3] * lvl
	var s := ("%.1f%%" % v) if v < 10.0 and fmod(v, 1.0) != 0.0 else ("%d%%" % roundi(v))
	return LIST[id][5] % s
