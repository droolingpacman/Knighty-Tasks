class_name Training
extends RefCounted
## Training: six drills paid with what real tasks earn, Crystals (Health tasks) for his body and Hearts (Care tasks) for his
## heart. Each drill is a multiplier of its own on top of everything else he has, so a level is worth as much late in the
## year as on the first day. The numbers are in Balance.

const GROUPS := {"crystals": ["Body", "from Health tasks"], "hearts": ["Heart", "from Care tasks"]}
## Drill -> its name, the currency it costs and what it raises. Icons: assets/sprites/icons/training/<drill>.png.
const DRILLS := {
	"power": {"name": "Power", "currency": "crystals", "raises": "ATK"},
	"precision": {"name": "Precision", "currency": "crystals", "raises": "crit damage"},
	"endurance": {"name": "Endurance", "currency": "crystals", "raises": "Gold and EXP"},
	"vitality": {"name": "Vitality", "currency": "hearts", "raises": "HP"},
	"recovery": {"name": "Recovery", "currency": "hearts", "raises": "healing"},
	"courage": {"name": "Courage", "currency": "hearts", "raises": "boss damage"},
}


## The drills one currency pays for, in order.
static func paid_with(currency: String) -> Array:
	return DRILLS.keys().filter(func(key): return DRILLS[key]["currency"] == currency)


static func icon(key: String) -> Texture2D:
	return load("res://assets/sprites/icons/training/%s.png" % key)


## What a drill multiplies its stat by.
static func multiplier(state: PlayerState, key: String) -> float:
	return Balance.training_mult(state.training[key])


static func cost(state: PlayerState, key: String) -> int:
	return Balance.training_cost(DRILLS[key]["currency"], state.training[key])


static func can_train(state: PlayerState, key: String) -> bool:
	return state.currencies[DRILLS[key]["currency"]] >= cost(state, key)


static func train(state: PlayerState, key: String) -> bool:
	if not can_train(state, key):
		return false
	state.currencies[DRILLS[key]["currency"]] -= cost(state, key)
	state.training[key] += 1
	return true


## The level that pays the next milestone.
static func next_milestone(state: PlayerState, key: String) -> int:
	return (state.training[key] / Balance.TRAINING_STEP + 1) * Balance.TRAINING_STEP


## What a drill gives now and at its next level: "+80 → 82% ATK".
static func text(state: PlayerState, key: String) -> String:
	var level: int = state.training[key]
	var gives := func(at: int) -> String: return Stats.percent((Balance.training_mult(at) - 1.0) * 100.0)
	return "+%s → %s %s" % [gives.call(level).trim_suffix("%"), gives.call(level + 1), DRILLS[key]["raises"]]
