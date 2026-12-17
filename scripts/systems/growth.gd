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


## Text for what one level gives, e.g. "+4 ATK".
static func per_level_text(stat: String) -> String:
	match stat:
		"atk": return "+%d ATK" % Balance.ATK_PER_LEVEL
		"hp": return "+%d HP" % Balance.HP_PER_LEVEL
		"regen": return "+%d HP/s" % Balance.REGEN_PER_LEVEL
		"crit_rate": return "+%.1f%% crit chance" % (Balance.CRIT_RATE_PER_LEVEL * 100)
		"crit_dmg": return "+%d%% crit damage" % (Balance.CRIT_DMG_PER_LEVEL * 100)
		"atk_speed": return "+%.1f%% attack speed" % (Balance.ATK_SPEED_PER_LEVEL * 100)
	return ""


## A stat's value now and after `levels` more levels of growth[key] or training[key]
## (field "growth" or "training"), as [before, after]. For upgrade previews.
static func preview(state: PlayerState, field: String, key: String, levels: int, stat: String) -> Array:
	var levels_dict: Dictionary = state.get(field)
	var before: float = Stats.compute(state)[stat]
	levels_dict[key] += levels
	var after: float = Stats.compute(state)[stat]
	levels_dict[key] -= levels
	return [before, after]


## Training: big % boosts bought with task currencies (Crystals -> Power, Hearts -> Vitality).
static func training_cost(state: PlayerState, key: String) -> int:
	return Balance.training_cost(state.training[key])


static func train(state: PlayerState, key: String) -> bool:
	var currency: String = Balance.TRAINING[key][0]
	var c := training_cost(state, key)
	if state.currencies[currency] < c:
		return false
	state.currencies[currency] -= c
	state.training[key] += 1
	return true
