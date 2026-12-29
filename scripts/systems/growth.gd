class_name Growth
extends RefCounted
## Growth stats: levels bought with Gold.

const NAMES := {
	"atk": "ATK", "hp": "HP", "regen": "HP Regen",
	"crit_rate": "Crit Rate", "crit_dmg": "Crit DMG", "atk_speed": "Attack Speed",
}


static func is_maxed(state: PlayerState, stat: String) -> bool:
	var cap := Balance.growth_max_level(stat)
	return cap > 0 and state.growth[stat] >= cap


static func cost(state: PlayerState, stat: String) -> float:
	return Balance.growth_cost(stat, state.growth[stat])


## Buys up to `times` levels (stops early when out of Gold or maxed). Returns levels bought.
static func buy(state: PlayerState, stat: String, times := 1) -> int:
	var bought := 0
	while bought < times and not is_maxed(state, stat):
		var c := cost(state, stat)
		if state.gold < c:
			break
		state.gold -= c
		state.growth[stat] += 1
		bought += 1
	return bought


## A stat's value now and after `levels` more levels of growth[key] or attributes[key] (field "growth" or "attributes"),
## as [before, after]. For upgrade previews.
static func preview(state: PlayerState, field: String, key: String, levels: int, stat: String) -> Array:
	var levels_dict: Dictionary = state.get(field)
	var before: float = Stats.compute(state)[stat]
	levels_dict[key] += levels
	var after: float = Stats.compute(state)[stat]
	levels_dict[key] -= levels
	return [before, after]
