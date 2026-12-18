class_name HeroLevel
extends RefCounted
## The hero level: EXP from kills and logged tasks, and a point per level to spend on
## three attributes. Points can be taken back for free at any time. Numbers live in Balance.

## Attribute id -> [name, icon, what one point adds, as text].
const ATTRIBUTES := {
	"might": ["Might", "might", "ATK"],
	"fortitude": ["Fortitude", "fortitude", "HP"],
	"fortune": ["Fortune", "fortune", "Gold & EXP"],
}
const ORDER := ["might", "fortitude", "fortune"]


## Adds EXP and levels up as many times as it pays for. Returns the levels gained.
static func add_exp(state: PlayerState, amount: float) -> int:
	if amount <= 0.0:
		return 0
	state.hero_exp += amount
	var gained := 0
	var need := Balance.exp_to_next(state.hero_level)
	while state.hero_exp >= need:
		state.hero_exp -= need
		state.hero_level += 1
		gained += 1
		need = Balance.exp_to_next(state.hero_level)
	return gained


## Share of the way to the next level, 0..1.
static func progress(state: PlayerState) -> float:
	return clampf(state.hero_exp / Balance.exp_to_next(state.hero_level), 0.0, 1.0)


static func points_total(state: PlayerState) -> int:
	return state.hero_level - 1


static func points_spent(state: PlayerState) -> int:
	var n := 0
	for id in state.attributes:
		n += state.attributes[id]
	return n


static func points_free(state: PlayerState) -> int:
	return maxi(points_total(state) - points_spent(state), 0)


## Puts up to `times` free points into an attribute. Returns the points spent.
static func spend(state: PlayerState, id: String, times := 1) -> int:
	var n := mini(times, points_free(state))
	if n <= 0 or not state.attributes.has(id):
		return 0
	state.attributes[id] += n
	return n


## Takes every point back. Free.
static func reset(state: PlayerState) -> void:
	for id in state.attributes:
		state.attributes[id] = 0


## % an attribute adds now (Might: ATK %, Fortitude: HP %, Fortune: Gold and EXP %).
static func pct(state: PlayerState, id: String) -> float:
	return Balance.ATTRIBUTE_PCT[id] * state.attributes.get(id, 0)


## "+2% ATK" per point.
static func per_point_text(id: String) -> String:
	var v: float = Balance.ATTRIBUTE_PCT[id]
	return "+%s%% %s" % ["%d" % v if v == floorf(v) else str(v), ATTRIBUTES[id][2]]


## EXP for a paid task of `tier` (0 Small, 1 Medium, 2 Big), before Fortune.
static func task_exp(state: PlayerState, tier: int) -> float:
	return Balance.TASK_EXP_KILLS[clampi(tier, 0, 2)] * Balance.kill_exp(state.best_stage)


## EXP from the daily goal chest, before Fortune.
static func chest_exp(state: PlayerState) -> float:
	return Balance.CHEST_EXP_KILLS * Balance.kill_exp(state.best_stage)
