class_name Armory
extends RefCounted
## Gear rules: summon, add, merge, enhance, equip. All functions change the
## given PlayerState directly. Random numbers come from the passed-in RNG so
## tests can be repeatable.


## Gives one copy of an item. The first copy unlocks it; later copies are spares for merging.
## Returns true if the item was new.
static func add_item(state: PlayerState, slot: String, rank: int, auto_equip := true) -> bool:
	var id := GearDB.item_id(slot, rank)
	var is_new := not state.items.has(id)
	if is_new:
		state.items[id] = {"count": 0, "level": 0, "awaken": 0}
		if auto_equip and state.settings.get("auto_equip", true) and rank > state.equipped[slot]:
			state.equipped[slot] = rank
	else:
		state.items[id]["count"] += 1
	return is_new


## Pulls `count` items from a banner, paying Stars. Returns the list of results:
## [{"slot", "rank", "new"}], or [] if there aren't enough Stars.
static func summon(state: PlayerState, banner: String, count: int, rng: RandomNumberGenerator) -> Array:
	var cost := Balance.SUMMON_COST * count
	if state.currencies["stars"] < cost:
		return []
	state.currencies["stars"] -= cost
	return draw(state, banner, count, rng)


## The pulls of summon() without paying (the Shop takes the price, or none for the free pull).
static func draw(state: PlayerState, banner: String, count: int, rng: RandomNumberGenerator) -> Array:
	var info: Dictionary = state.summons[banner]
	var results := []
	for i in count:
		var grade := Balance.roll_with_pity(info, rng)
		var tier := _roll_weighted(Balance.TIER_ODDS, rng)
		var slots: Array = GearDB.BANNERS[banner]
		var slot: String = slots[rng.randi() % slots.size()]
		var rank := grade * Balance.TIERS_PER_GRADE + tier
		results.append({"slot": slot, "rank": rank, "new": add_item(state, slot, rank)})
	return results


static func roll_grade(level: int, rng: RandomNumberGenerator) -> int:
	return _roll_weighted(Balance.grade_odds(level), rng)


static func _roll_weighted(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := rng.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r < 0.0:
			return i
	return weights.size() - 1


static func can_merge(state: PlayerState, slot: String, rank: int) -> bool:
	var it = state.items.get(GearDB.item_id(slot, rank))
	return it != null and rank < Balance.RANKS - 1 and it["count"] >= Balance.MERGE_COST


## Turns MERGE_COST spares into one copy of the next rank. Returns true on success.
static func merge(state: PlayerState, slot: String, rank: int) -> bool:
	if not can_merge(state, slot, rank):
		return false
	state.items[GearDB.item_id(slot, rank)]["count"] -= Balance.MERGE_COST
	add_item(state, slot, rank + 1)
	return true


## Merges everything possible in a slot, lowest rank first (so results can cascade upward).
## Returns how many merges happened.
static func merge_all(state: PlayerState, slot: String) -> int:
	var merges := 0
	for rank in Balance.RANKS - 1:
		while merge(state, slot, rank):
			merges += 1
	return merges


static func can_enhance(state: PlayerState, slot: String, rank: int) -> bool:
	var it = state.items.get(GearDB.item_id(slot, rank))
	if it == null or it["level"] >= Balance.item_max_level(rank, it.get("awaken", 0)):
		return false
	return state.currencies["ingots"] >= Balance.enhance_cost(rank, it["level"])


static func enhance(state: PlayerState, slot: String, rank: int) -> bool:
	if not can_enhance(state, slot, rank):
		return false
	var it: Dictionary = state.items[GearDB.item_id(slot, rank)]
	state.currencies["ingots"] -= Balance.enhance_cost(rank, it["level"])
	it["level"] += 1
	return true


static func can_awaken(state: PlayerState, slot: String, rank: int) -> bool:
	var it = state.items.get(GearDB.item_id(slot, rank))
	if it == null:
		return false
	var a: int = it.get("awaken", 0)
	return a < Balance.AWAKEN_MAX and it["count"] >= Balance.awaken_cost(a)


## Spends spare copies to awaken an item: stronger, and it can be enhanced further.
static func awaken(state: PlayerState, slot: String, rank: int) -> bool:
	if not can_awaken(state, slot, rank):
		return false
	var it: Dictionary = state.items[GearDB.item_id(slot, rank)]
	var a: int = it.get("awaken", 0)
	it["count"] -= Balance.awaken_cost(a)
	it["awaken"] = a + 1
	return true


## Effect of an owned item, counting its enhance level and awakenings.
static func effect_of(state: PlayerState, slot: String, rank: int) -> float:
	var it: Dictionary = state.items[GearDB.item_id(slot, rank)]
	return Balance.item_effect(rank, it["level"], it.get("awaken", 0))


static func equip(state: PlayerState, slot: String, rank: int) -> bool:
	if not state.items.has(GearDB.item_id(slot, rank)):
		return false
	state.equipped[slot] = rank
	return true


## The highest-ranked item ever unlocked from a banner, as [slot, rank]; its plainest item if there's none.
static func best_unlocked(state: PlayerState, banner: String) -> Array:
	var slots: Array = GearDB.BANNERS[banner]
	for rank in range(Balance.RANKS - 1, -1, -1):
		for slot in slots:
			if state.items.has(GearDB.item_id(slot, rank)):
				return [slot, rank]
	return [slots[0], 0]


## Equips the item with the highest equipped effect in each slot.
static func equip_best(state: PlayerState) -> void:
	state.equipped = best_set(state)


## Slot -> the rank of its strongest item, -1 with none.
static func best_set(state: PlayerState) -> Dictionary:
	var out := {}
	for slot in GearDB.SLOTS:
		var best := -1
		var best_value := -1.0
		for rank in Balance.RANKS:
			if state.items.has(GearDB.item_id(slot, rank)) and effect_of(state, slot, rank) > best_value:
				best = rank
				best_value = effect_of(state, slot, rank)
		out[slot] = best
	return out
