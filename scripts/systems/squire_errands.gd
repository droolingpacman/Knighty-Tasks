class_name SquireErrands
extends RefCounted
## Squire's Errands: a one-time chain of small goals that walks a new knight through each
## system as it opens, from the first ATK upgrade to becoming a Banneret. Each step pays
## Stars and Scrolls (and a little EXP) when claimed; then the next one shows.
##
## Every goal is read from the save and the journal rather than counted from events, so a
## step can't be missed and an older save finds the ones it has already done.

## [kind, key, target, stars, scrolls]. Kinds: growth (growth[key] levels), stage (deepest
## stage index), rank, level (hero level), points (level points spent), gear_pulls,
## skill_pulls, skills (skills equipped), train (training[key] levels), enhance (the
## highest enhance level on any owned gear, so merging up doesn't undo it), techniques (points bought), tasks (paid task logs in
## the journal, all time: old days filled in later don't count), chests (daily chests opened).
const STEPS := [
	["growth", "atk", 5, 3, 0],
	["growth", "hp", 5, 3, 0],
	["tasks", "", 1, 3, 2],
	["stage", "", 4, 5, 0],
	["gear_pulls", "", 10, 3, 0],
	["level", "", 5, 0, 2],
	["points", "", 1, 3, 0],
	["stage", "", 10, 3, 3],
	["rank", "", 1, 5, 5],
	["skill_pulls", "", 5, 0, 3],
	["skills", "", 2, 3, 0],
	["tasks", "", 5, 3, 0],
	["chests", "", 1, 3, 0],
	["train", "power", 1, 3, 0],
	["enhance", "", 3, 3, 0],
	["level", "", 15, 3, 0],
	["rank", "", 2, 5, 5],
	["techniques", "", 1, 0, 3],
	["growth", "crit_rate", 10, 3, 0],
	["gear_pulls", "", 50, 3, 0],
	["train", "vitality", 3, 3, 0],
	["stage", "", 29, 3, 3],
	["tasks", "", 20, 5, 0],
	["rank", "", 3, 5, 5],
	["skills", "", 3, 0, 5],
	["level", "", 40, 3, 0],
	["enhance", "", 5, 5, 0],
	["rank", "", 4, 8, 5],
	["techniques", "", 10, 0, 5],
	["skill_pulls", "", 30, 0, 5],
	["tasks", "", 50, 5, 0],
	["rank", "", 5, 8, 5],
	["level", "", 70, 5, 0],
	["rank", "", 6, 12, 10],
]
const EXP_KILLS := 500.0 ## Each claim's EXP, in kills' worth at the deepest stage reached.


static func count() -> int:
	return STEPS.size()


static func is_finished(state: PlayerState) -> bool:
	return state.errand >= STEPS.size()


## The current step's [kind, key, target, stars, scrolls], or [] once the chain is done.
static func current(state: PlayerState) -> Array:
	return [] if is_finished(state) else STEPS[state.errand]


## How far along a step is: the amount now, capped at its target.
static func progress(step: Array, state: PlayerState, journal: Journal) -> int:
	return mini(_amount(step, state, journal), step[2])


static func is_done(step: Array, state: PlayerState, journal: Journal) -> bool:
	return _amount(step, state, journal) >= step[2]


static func can_claim(state: PlayerState, journal: Journal) -> bool:
	return not is_finished(state) and is_done(current(state), state, journal)


## Pays the current step and moves on. Returns the reward ({"stars", "scrolls", "exp"}), or {}
## when the step isn't done yet. EXP is before Fortune; the caller adds it to the hero.
static func claim(state: PlayerState, journal: Journal) -> Dictionary:
	if not can_claim(state, journal):
		return {}
	var step := current(state)
	state.errand += 1
	var reward := {}
	if step[3] > 0:
		reward["stars"] = step[3]
		state.currencies["stars"] += step[3]
	if step[4] > 0:
		reward["scrolls"] = step[4]
		state.currencies["scrolls"] += step[4]
	reward["exp"] = EXP_KILLS * Balance.kill_exp(state.best_stage)
	return reward


## What the step asks, e.g. "Buy ATK 5 times", "Reach stage 1-5", "Win the Squire trial".
static func text(step: Array) -> String:
	var n: int = step[2]
	match step[0]:
		"growth": return "Buy %s %d times" % [Growth.NAMES[step[1]], n]
		"stage": return "Reach stage %s" % Balance.stage_name(n)
		"rank": return "Become a %s" % Promotion.name_of(n) if n == 6 else "Win the %s trial" % Promotion.name_of(n)
		"level": return "Reach hero level %d" % n
		"points": return "Spend a level point (Hero › Level)" if n == 1 else "Spend %d level points" % n
		"gear_pulls": return "Summon gear %d times" % n
		"skill_pulls": return "Summon skills %d times" % n
		"skills": return "Equip %d skills" % n
		"train": return "Train %s %s" % [Balance.TRAINING[step[1]][1], "once" if n == 1 else "%d times" % n]
		"enhance": return "Enhance a piece of gear to +%d" % n
		"techniques": return "Buy a Technique" if n == 1 else "Buy %d Technique points" % n
		"tasks": return "Log your first task" if n == 1 else "Log %d tasks" % n
		"chests": return "Open the daily chest"
	return ""


## "+5 Stars  +2 Scrolls"
static func reward_text(step: Array) -> String:
	var parts := []
	if step[3] > 0:
		parts.append("+%d Stars" % step[3])
	if step[4] > 0:
		parts.append("+%d Scrolls" % step[4])
	return "  ".join(parts)


static func _amount(step: Array, state: PlayerState, journal: Journal) -> int:
	match step[0]:
		"growth": return state.growth[step[1]]
		"stage": return state.best_stage
		"rank": return state.rank
		"level": return state.hero_level
		"points": return HeroLevel.points_spent(state)
		"gear_pulls":
			return state.summons["weapon"]["pulls"] + state.summons["armor"]["pulls"] + state.summons["accessory"]["pulls"]
		"skill_pulls": return state.summons["skill"]["pulls"]
		"skills": return SkillBook.active(state).size()
		"train": return state.training[step[1]]
		"enhance":
			var best := 0
			for id in state.items:
				best = maxi(best, state.items[id]["level"])
			return best
		"techniques":
			var t := 0
			for id in state.techniques:
				t += state.techniques[id]
			return t
		"tasks": return journal.total_paid() if journal else 0
		"chests": return journal.chests.size() if journal else 0
	return 0
