class_name SkillBook
extends RefCounted
## Skill rules: summon with Scrolls, level up with duplicate copies, equip into slots.

const SUMMON_COST := 2 ## Scrolls per skill pull.


## Pulls `count` skills. Uses the same grade odds, summon levels and pity as gear.
## Returns [{"id", "new"}], or [] if there aren't enough Scrolls.
static func summon(state: PlayerState, count: int, rng: RandomNumberGenerator) -> Array:
	if state.currencies["scrolls"] < SUMMON_COST * count:
		return []
	state.currencies["scrolls"] -= SUMMON_COST * count
	var info: Dictionary = state.summons["skill"]
	var results := []
	for i in count:
		var grade := Armory.roll_grade(Balance.summon_level(info["pulls"]), rng)
		if info["pity"] + 1 >= Balance.PITY_PULLS and grade < Balance.PITY_MIN_GRADE:
			grade = Balance.PITY_MIN_GRADE
		info["pulls"] += 1
		info["pity"] = 0 if grade >= Balance.PITY_MIN_GRADE else info["pity"] + 1
		var pool := SkillDB.ids_of_grade(grade)
		var id: String = pool[rng.randi() % pool.size()]
		results.append({"id": id, "new": add_skill(state, id)})
	return results


## Adds one copy. The first copy unlocks the skill at level 1 (and fills an empty slot).
static func add_skill(state: PlayerState, id: String) -> bool:
	if state.skills.has(id):
		state.skills[id]["count"] += 1
		return false
	state.skills[id] = {"count": 0, "level": 1}
	var free := state.skill_slots.find("")
	if free >= 0 and free < Promotion.skill_slots(state.rank):
		state.skill_slots[free] = id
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


## Puts `id` in slot `slot` (moving it if it's already in another slot).
static func equip(state: PlayerState, slot: int, id: String) -> bool:
	if not state.skills.has(id) or slot >= Promotion.skill_slots(state.rank):
		return false
	var old := state.skill_slots.find(id)
	if old >= 0:
		state.skill_slots[old] = state.skill_slots[slot]
	state.skill_slots[slot] = id
	return true


static func unequip(state: PlayerState, slot: int) -> void:
	state.skill_slots[slot] = ""


## The skills that actually fire: equipped in an unlocked slot.
static func active(state: PlayerState) -> Array:
	var out := []
	for i in Promotion.skill_slots(state.rank):
		if state.skill_slots[i] != "":
			out.append(state.skill_slots[i])
	return out


## Fills unlocked slots with the best owned skills (highest grade, then level).
static func equip_best(state: PlayerState) -> void:
	var owned := state.skills.keys()
	owned.sort_custom(func(a, b):
		var ga: int = SkillDB.SKILLS[a]["grade"]
		var gb: int = SkillDB.SKILLS[b]["grade"]
		return ga > gb or (ga == gb and state.skills[a]["level"] > state.skills[b]["level"]))
	for i in state.skill_slots.size():
		state.skill_slots[i] = owned[i] if i < owned.size() and i < Promotion.skill_slots(state.rank) else ""
