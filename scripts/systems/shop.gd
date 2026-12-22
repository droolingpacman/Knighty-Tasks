class_name Shop
extends RefCounted
## The Shop's rules: which banners it sells, what a pull costs, and the free pull each day.
## The pulls themselves are Armory.summon (gear, for Stars) and SkillBook.summon (skills, for Scrolls).

const SKILL := "skill" ## The banner that sells skills; the others are GearDB.BANNERS.
const BANNERS := ["weapon", "armor", "accessory", SKILL]


## The currency a banner takes: a PlayerState.currencies key.
static func currency(banner: String) -> String:
	return "scrolls" if banner == SKILL else "stars"


static func cost(banner: String, count: int) -> int:
	return count * (SkillBook.SUMMON_COST if banner == SKILL else Balance.SUMMON_COST)


## How much more currency `count` pulls would take (0: enough).
static func missing(state: PlayerState, banner: String, count: int) -> int:
	return maxi(0, cost(banner, count) - state.currencies[currency(banner)])


## Whether today's free pull is still there. One a day, on any banner. Setting the clock back doesn't
## bring it back, but a day far ahead (used while the clock was wrong) doesn't lock it either.
static func free_ready(state: PlayerState, today: String) -> bool:
	return state.free_pull_day < today or state.free_pull_day > DayKey.shift(today, 1)


## Pulls `count` from a banner and pays for them. Returns the results (see Armory and SkillBook), or
## [] if there isn't enough.
static func pull(state: PlayerState, banner: String, count: int, rng: RandomNumberGenerator) -> Array:
	if missing(state, banner, count) > 0:
		return []
	state.currencies[currency(banner)] -= cost(banner, count)
	return _draw(state, banner, count, rng)


## Takes today's free pull from a banner: one pull, counted like any other. [] if it's used up.
static func pull_free(state: PlayerState, banner: String, today: String, rng: RandomNumberGenerator) -> Array:
	if not free_ready(state, today):
		return []
	state.free_pull_day = today
	return _draw(state, banner, 1, rng)


static func _draw(state: PlayerState, banner: String, count: int, rng: RandomNumberGenerator) -> Array:
	return SkillBook.draw(state, count, rng) if banner == SKILL else Armory.draw(state, banner, count, rng)


## Grade of one pull result, gear or skill.
static func result_grade(r: Dictionary) -> int:
	return SkillDB.info(r["id"])["grade"] if r.has("id") else Balance.grade_of(r["rank"])


## The grade a banner guarantees within PITY_PULLS pulls at a summon level (skills stop at Abyssal).
static func pity_grade(banner: String, level: int) -> int:
	var g := Balance.pity_grade(level)
	return mini(g, SkillDB.MAX_GRADE) if banner == SKILL else g


## Odds (%) of each grade at a summon level. For skills, the grades above Abyssal count as Abyssal.
static func odds(banner: String, level: int) -> Array:
	var all: Array = Balance.grade_odds(level).duplicate()
	if banner == SKILL:
		while all.size() > SkillDB.MAX_GRADE + 1:
			var top: float = all.pop_back()
			all[-1] += top
	var total: float = all.reduce(func(sum, v): return sum + v, 0.0)
	return all.map(func(v): return v * 100.0 / total) # the table holds weights that only nearly add up to 100
