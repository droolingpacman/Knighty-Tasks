class_name Stats
extends RefCounted
## Turns a PlayerState into final combat stats.


## Total % bonus for one gear stat: the equipped item plus every owned item's owned effect.
static func gear_pct(state: PlayerState, slot: String) -> float:
	var total := 0.0
	for rank in Balance.RANKS:
		var it = state.items.get(GearDB.item_id(slot, rank))
		if it == null:
			continue
		var effect := Balance.item_effect(rank, it["level"])
		total += effect * Balance.OWNED_EFFECT_RATIO
		if state.equipped[slot] == rank:
			total += effect
	return total


static func compute(state: PlayerState) -> Dictionary:
	var g := state.growth
	var atk_pct: float = gear_pct(state, "weapon") + Balance.POWER_TRAINING_PCT * state.training["power"]
	var hp_pct: float = gear_pct(state, "armor") + Balance.VITALITY_TRAINING_PCT * state.training["vitality"]

	var s := {}
	s["atk"] = (Balance.BASE_ATK + Balance.ATK_PER_LEVEL * g["atk"]) * (1.0 + atk_pct / 100.0)
	s["hp"] = (Balance.BASE_HP + Balance.HP_PER_LEVEL * g["hp"]) * (1.0 + hp_pct / 100.0)
	s["regen"] = (Balance.BASE_REGEN + Balance.REGEN_PER_LEVEL * g["regen"]) * (1.0 + hp_pct / 100.0)
	s["crit_rate"] = Balance.BASE_CRIT_RATE + Balance.CRIT_RATE_PER_LEVEL * g["crit_rate"]
	s["crit_dmg"] = Balance.BASE_CRIT_DMG + Balance.CRIT_DMG_PER_LEVEL * g["crit_dmg"] \
		+ gear_pct(state, "ring") / 100.0
	s["atk_speed"] = Balance.BASE_ATK_SPEED * (1.0 + Balance.ATK_SPEED_PER_LEVEL * g["atk_speed"])
	s["gold_find"] = 1.0 + gear_pct(state, "amulet") / 100.0
	s["power"] = combat_power(s)
	return s


## One number summarizing strength: average damage per second plus a share of HP.
static func combat_power(s: Dictionary) -> float:
	var avg_hit: float = s["atk"] * (1.0 + s["crit_rate"] * (s["crit_dmg"] - 1.0))
	return floor(avg_hit * s["atk_speed"] * 10.0 + s["hp"])


## Short, readable big numbers: 1234 -> "1.23K", 5e9 -> "5.00B".
static func short(n: float) -> String:
	var units := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var i := 0
	var v := absf(n)
	while v >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	var sign := "-" if n < 0 else ""
	if i == 0:
		return sign + str(int(floor(v)))
	return sign + ("%.2f" % v if v < 10 else ("%.1f" % v if v < 100 else "%d" % int(v))) + units[i]
