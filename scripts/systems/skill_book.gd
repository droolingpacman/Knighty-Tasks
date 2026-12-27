class_name SkillBook
extends RefCounted
## Skill rules: summon with Scrolls, level up with duplicate copies, equip into slots.
##
## There are two sets of slots, Farming and Bosses, and the fight picks its own (Combat). Functions that take `boss`
## mean the Bosses set when it's true.

const SUMMON_COST := 2 ## Scrolls per skill pull.


## How many skill slots are open: by rank, or all of them with the cheat on (settings "dev_slots").
static func open_slots(state: PlayerState) -> int:
	if state.settings.get("dev_slots", false):
		return state.skill_slots.size()
	return Promotion.skill_slots(state.rank)


## The slots of a set, in order ("" for an empty one).
static func slots(state: PlayerState, boss := false) -> Array:
	return state.boss_slots if boss else state.skill_slots


## Pulls `count` skills. Uses the same grade odds, summon levels and pity as gear.
## Returns [{"id", "new"}], or [] if there aren't enough Scrolls.
static func summon(state: PlayerState, count: int, rng: RandomNumberGenerator) -> Array:
	if state.currencies["scrolls"] < SUMMON_COST * count:
		return []
	state.currencies["scrolls"] -= SUMMON_COST * count
	return draw(state, count, rng)


## The pulls of summon() without paying (the Shop takes the price, or none for the free pull).
static func draw(state: PlayerState, count: int, rng: RandomNumberGenerator) -> Array:
	var info: Dictionary = state.summons["skill"]
	var results := []
	for i in count:
		var grade := Balance.roll_with_pity(info, rng)
		# Skills stop at Abyssal: a late-game grade roll gives an Abyssal skill.
		var pool := SkillDB.ids_of_grade(mini(grade, SkillDB.MAX_GRADE))
		var id: String = pool[rng.randi() % pool.size()]
		results.append({"id": id, "new": add_skill(state, id)})
	return results


## Adds one copy. The first copy unlocks the skill at level 1 (and fills an empty slot of each set).
static func add_skill(state: PlayerState, id: String) -> bool:
	if state.skills.has(id):
		state.skills[id]["count"] += 1
		return false
	state.skills[id] = {"count": 0, "level": 1}
	for boss in [false, true]:
		var free := slots(state, boss).find("") if SkillDB.slotted(id) else -1
		if free >= 0 and free < SkillBook.open_slots(state):
			slots(state, boss)[free] = id
	return true


static func can_level(state: PlayerState, id: String) -> bool:
	var sk = state.skills.get(id)
	return sk != null and sk["level"] < SkillDB.MAX_LEVEL and sk["count"] >= SkillDB.level_cost(sk["level"])


static func level_up(state: PlayerState, id: String) -> bool:
	if not can_level(state, id):
		return false
	var sk: Dictionary = state.skills[id]
	sk["count"] -= SkillDB.level_cost(sk["level"])
	sk["level"] += 1
	return true


## Levels every skill as far as its copies allow. Returns levels gained.
static func level_all(state: PlayerState) -> int:
	var n := 0
	for id in state.skills:
		while level_up(state, id):
			n += 1
	return n


## Puts `id` in slot `slot` of a set (moving it if it's already in another slot of it).
static func equip(state: PlayerState, slot: int, id: String, boss := false) -> bool:
	if not state.skills.has(id) or not SkillDB.slotted(id) or slot >= SkillBook.open_slots(state):
		return false
	var at := slots(state, boss)
	var old := at.find(id)
	if old >= 0:
		at[old] = at[slot]
	at[slot] = id
	return true


static func unequip(state: PlayerState, slot: int, boss := false) -> void:
	slots(state, boss)[slot] = ""


## The skills of a set that actually fire: equipped in an unlocked slot.
static func active(state: PlayerState, boss := false) -> Array:
	var out := []
	for i in SkillBook.open_slots(state):
		if slots(state, boss)[i] != "":
			out.append(slots(state, boss)[i])
	return out


## Fills the unlocked slots of a set with what suits it best (see best_set).
static func equip_best(state: PlayerState, boss := false) -> void:
	var best := best_set(state, boss)
	for i in state.skill_slots.size():
		slots(state, boss)[i] = best[i] if i < best.size() else ""


const WORTH_A_SWAP := 1.001 ## A skill takes another's place only for more than this, so equals stay where they are.


## The owned skills that suit a set best, as many as there are open slots. It starts from the highest grades (then
## levels), and swaps one skill at a time while that makes the set worth more (set_worth).
static func best_set(state: PlayerState, boss := false) -> Array:
	var owned := state.skills.keys().filter(func(id): return SkillDB.slotted(id))
	owned.sort_custom(func(a, b):
		var ga: int = SkillDB.SKILLS[a]["grade"]
		var gb: int = SkillDB.SKILLS[b]["grade"]
		return ga > gb or (ga == gb and state.skills[a]["level"] > state.skills[b]["level"]))
	var best := owned.slice(0, SkillBook.open_slots(state))
	if best.size() == owned.size():
		return best # room for all of them
	var stats := Stats.compute(state)
	var worth := set_worth(state, stats, best, boss)
	var better := true
	while better:
		better = false
		for i in best.size():
			for id in owned:
				if best.has(id):
					continue
				var other := best.duplicate()
				other[i] = id
				var w := set_worth(state, stats, other, boss)
				if w > worth * WORTH_A_SWAP:
					best = other
					worth = w
					better = true
	return best


## What the skills `ids` are worth to a set, on the stage he's on: for Farming the Gold and EXP a second, for Bosses the damage he'd
## deal before the stage's boss fells him or its time is up. `stats` are his stats (Stats.compute), whatever he has equipped.
static func set_worth(state: PlayerState, stats: Dictionary, ids: Array, boss := false) -> float:
	var with := stats.merged({"skills": Stats.with_levels(state, ids), "forms": stats["boss_forms" if boss else "forms"]}, true)
	if not boss:
		return Combat.farm_rate(with, state.stage)
	return Stats.estimated_dps(with) * Stats.lasts(with, Balance.boss_atk(state.stage), Balance.BOSS_TIME)


## --- Fusion -----------------------------------------------------------------
## Copies of a maxed skill can't level it any more. Fuse them: FUSE_COST spare
## copies become 1 copy of a random skill one grade up (up to Abyssal).

const FUSE_COST := 5


## Copies of `id` that are no use for levelling (the skill is at max level).
static func spare(state: PlayerState, id: String) -> int:
	var sk = state.skills.get(id)
	if sk == null or sk["level"] < SkillDB.MAX_LEVEL:
		return 0
	return sk["count"]


static func can_fuse(state: PlayerState, id: String) -> bool:
	return SkillDB.SKILLS[id]["grade"] < SkillDB.MAX_GRADE and spare(state, id) >= FUSE_COST


## Fuses FUSE_COST spare copies of `id`. Returns {"id", "new"}, or {} if it can't.
static func fuse(state: PlayerState, id: String, rng: RandomNumberGenerator) -> Dictionary:
	if not can_fuse(state, id):
		return {}
	state.skills[id]["count"] -= FUSE_COST
	var pool := SkillDB.ids_of_grade(SkillDB.SKILLS[id]["grade"] + 1)
	var got: String = pool[rng.randi() % pool.size()]
	return {"id": got, "new": add_skill(state, got)}


## Fuses every spare copy, lowest grade first, levelling as it goes so fused
## copies of a maxed skill can fuse again. Returns the fusion results.
static func fuse_all(state: PlayerState, rng: RandomNumberGenerator) -> Array:
	var results := []
	for grade in SkillDB.MAX_GRADE:
		for id in SkillDB.ids_of_grade(grade):
			while can_fuse(state, id):
				results.append(fuse(state, id, rng))
		level_all(state)
	return results


static func can_fuse_any(state: PlayerState) -> bool:
	for id in state.skills:
		if can_fuse(state, id):
			return true
	return false
