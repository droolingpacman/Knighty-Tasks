class_name VesperFavors
extends RefCounted
## Vesper's Favors, the tutorial: a one-time chain of small goals, asked by Vesper, that walks a new knight through each
## system as it opens, from the first ATK upgrade to becoming a Runeblade. Each step pays a
## Star and a Scroll (trials more) and a little EXP when claimed; then the next one shows.
## Kept small on purpose: bigger rewards made the first ranks come days early in the year sim.
##
## Every goal is read from the save and the journal rather than counted from events, so a
## step can't be missed and an older save finds the ones it has already done.

## [kind, key, target, stars, scrolls, what she says as she asks]. Never reorder, insert or remove steps: the
## save holds the index, so it would skip or pay some twice (add at the end, and to VesperTales). Her voice: docs/VESPER.md. Kinds: growth (growth[key] levels), stage (deepest
## stage index), rank, level (hero level), points (level points spent), gear_pulls,
## skill_pulls, skills (skills equipped), train (training[key] levels), enhance (the
## highest enhance level on any owned gear, so merging up doesn't undo it), techniques (points bought), tasks (paid task logs in
## the journal, all time: old days filled in later don't count), chests (daily chests opened).
const STEPS := [
	["growth", "atk", 5, 1, 1,
		"I'm Vesper. I keep a shop, and I pay for small favors. The first: buy some ATK."],
	["growth", "hp", 5, 1, 1,
		"Now some HP. I'd like you to come back. It's better for business."],
	["tasks", "", 1, 1, 1,
		"Write down something you do. When it's done, check it off. That pays you, too."],
	["stage", "", 4, 1, 1,
		"The road goes on. Challenge the boss when you feel ready. Or nearly ready."],
	["gear_pulls", "", 10, 1, 1,
		"Come and see my shop. Stars buy gear, and the day's first pull is free."],
	["level", "", 5, 1, 1,
		"Kills teach you something. Tasks teach you more. Come back at level 5."],
	["points", "", 1, 1, 1,
		"Every level leaves you a point to spend. You can always take them back."],
	["stage", "", 10, 1, 1,
		"Further down the road, please. There's a smell I'd like identified."],
	["rank", "", 1, 3, 2,
		"The Trial for Squire. It's one fight, with a badger. A large badger."],
	["skill_pulls", "", 5, 1, 1,
		"A Squire has room for a second skill. I sell those too, for Scrolls."],
	["skills", "", 2, 1, 1,
		"Now use two of them at once. A skill in a drawer helps nobody."],
	["tasks", "", 5, 1, 1,
		"Five tasks for the ledger. Small ones count. I've only the one size of line."],
	["chests", "", 1, 1, 1,
		"Five tasks in one day opens a chest. I've never learned who fills it."],
	["train", "power", 1, 1, 1,
		"Training next. Crystals drill the body, Hearts the heart. Start with Power."],
	["enhance", "", 3, 1, 1,
		"Enhance something you wear, with Ingots. Three times. It likes the attention."],
	["level", "", 15, 1, 1,
		"Level 15, when you get there. The road isn't going anywhere."],
	["rank", "", 2, 3, 2,
		"Another Trial. Sellsword, this time. It's a bear. She has cubs to feed."],
	["techniques", "", 1, 1, 1,
		"Techniques. Small lessons, paid in Scrolls. You never forget them. I've tried."],
	["growth", "crit_rate", 10, 1, 1,
		"Some Crit Rate. It's the art of hitting the part that matters."],
	["gear_pulls", "", 50, 1, 1,
		"Fifty pulls of gear, all told. The shelves need the exercise."],
	["train", "vitality", 3, 1, 1,
		"Three rounds of Vitality. Hearts pay for it. They usually do."],
	["stage", "", 29, 1, 1,
		"Go as far as 3-10. Tell me if the lamps there still burn."],
	["tasks", "", 20, 1, 1,
		"Twenty tasks in the ledger. I've sharpened a pencil for it."],
	["rank", "", 3, 3, 2,
		"The Trial for Vanguard. An ogre named Grubb. He'll want a toll. Don't pay it."],
	["skills", "", 3, 1, 1,
		"Room for a third skill now. Fill it. Empty slots look sad."],
	["level", "", 40, 1, 1,
		"Level 40. I'll have the kettle on. Take the long way, if you like."],
	["enhance", "", 5, 1, 1,
		"Enhance one piece as far as +5. Pick one you'd be sorry to lose."],
	["rank", "", 4, 3, 2,
		"The Trial for Knight. I've been calling you that for weeks."],
	["techniques", "", 10, 1, 1,
		"Ten Techniques, in all. That's about a shelf's worth."],
	["skill_pulls", "", 30, 1, 1,
		"Thirty skills off my bottom shelf. It's starting to lean."],
	["tasks", "", 50, 1, 1,
		"Fifty tasks. That's a whole chapter, in handwriting I can read."],
	["rank", "", 5, 3, 2,
		"Griffonheart is next. There's a griffon in the way. It'd like to keep its own."],
	["level", "", 70, 1, 1,
		"Level 70. You'll need the good mirror by then. I'll find it."],
	["rank", "", 6, 6, 4,
		"One last favor. Become a Runeblade. I'd like to see the runes lit."],
]

const EXP_KILLS := 500.0 ## Each claim's EXP, in kills' worth at the deepest stage reached.


static func count() -> int:
	return STEPS.size()


static func is_finished(state: PlayerState) -> bool:
	return state.errand >= STEPS.size()


## The current step's entry of STEPS, or [] once the chain is done.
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
		"level": return "Reach level %d" % n
		"points": return "Spend a level point" if n == 1 else "Spend %d level points" % n
		"gear_pulls": return "Summon gear %d times" % n
		"skill_pulls": return "Summon skills %d times" % n
		"skills": return "Equip %d skills" % n
		"train": return "Train %s %s" % [Training.DRILLS[step[1]]["name"], "once" if n == 1 else "%d times" % n]
		"enhance": return "Enhance a piece of gear to +%d" % n
		"techniques": return "Buy a Technique" if n == 1 else "Buy %d Technique levels" % n
		"tasks": return "Check off a task" if n == 1 else "Log %d tasks" % n
		"chests": return "Open the daily chest"
	return ""


## "+5 Stars, +2 Scrolls"
static func reward_text(step: Array) -> String:
	var parts := []
	if step[3] > 0:
		parts.append("+%d Stars" % step[3])
	if step[4] > 0:
		parts.append("+%d Scrolls" % step[4])
	return ", ".join(parts)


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


## Where the current step is done: {"page", "sub", "what", "hint"}. `page` is a tab ("Battle" for the
## stage bar), `sub` its sub-page (-1: none), `what` the thing to tap there (the page's guide_target(what)
## finds it) and `hint` the key of what Vesper says about it (HINTS).
static func way(step: Array, state: PlayerState, journal: Journal, today: String) -> Dictionary:
	match step[0]:
		"growth": return _way("Self", 0, step[1], "growth")
		"train": return _way("Self", 1, step[1], "train")
		"stage": return _way("Battle", -1, "challenge", "stage")
		"rank":
			if state.rank < step[2] and not Promotion.can_attempt(state):
				return _way("Battle", -1, "challenge", "rank_locked")
			return _way("Self", 3, "trial", "rank")
		"points": return _way("Self", 2, "points", "points")
		"gear_pulls": return _way("Shop", -1, "weapon", "gear_pulls")
		"skill_pulls": return _way("Shop", -1, "skill", "skill_pulls")
		"skills":
			var owned := state.skills.keys().filter(func(id): return SkillDB.slotted(id)).size()
			if owned <= SkillBook.active(state).size():
				return _way("Shop", -1, "skill", "skill_pulls")
			return _way("Skills", 0, "equip", "skills")
		"enhance": return _way("Gear", -1, "enhance", "enhance")
		"techniques": return _way("Skills", 1, "buy", "techniques")
		"chests":
			var open := journal.count_on(today) >= Journal.DAILY_GOAL and not journal.chests.has(today)
			return _way("Ledger", -1, "chest" if open else "task", "chest_ready" if open else "chests")
		"level": return _way("Ledger", -1, "task", "level")
	return _way("Ledger", -1, "task", "tasks" if not journal.active_ids().is_empty() else "no_tasks")


static func _way(page: String, sub: int, what: String, hint: String) -> Dictionary:
	return {"page": page, "sub": sub, "what": what, "hint": hint}


## Where to go for a favor that isn't done, under the goal in Vesper's menu.
const HINTS := {
	"growth": "Self, then Growth. The button at the end of the row. Kills bring the Gold.",
	"train": "Self, then Training. The button at the end of the row, as ever.",
	"stage": "Tap Challenge, up top. If the boss wins, buy upgrades and go again.",
	"rank": "Self, then Promotion, then Begin Trial. If it goes badly, it can wait.",
	"rank_locked": "That Trial opens further down the road. Tap Challenge, up top.",
	"points": "Self, then Stats. Tap +1 beside whichever you like.",
	"gear_pulls": "The Camp, then my shop. Any shelf but the last. Personal tasks earn Stars.",
	"skill_pulls": "The Camp, then my shop, last shelf. Work tasks earn Scrolls.",
	"skills": "The Skills page. Equip best picks for you. I won't tell anyone.",
	"enhance": "Gear. Tap what you're wearing, then Enhance. Chores earn Ingots.",
	"techniques": "Skills, then Techniques. Any row that's open will do.",
	"chest_ready": "The Ledger. The chest is ready. Go on, open it.",
	"chests": "The Ledger. Five done in one day, and the chest opens.",
	"level": "Fight on, or check something off in the Ledger. That's quicker.",
	"tasks": "The Ledger. Tap a task once it's done.",
	"no_tasks": "The Ledger. Tap New task and write down something you do. Dishes count.",
}
const LAST_WORDS := "That's every favor I had. You know where the shop is." ## After the last claim.
