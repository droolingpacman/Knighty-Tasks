class_name Advice
extends RefCounted
## What's holding him back from the next rank. No menu shows it: it's kept for the second guide (docs/ROADMAP.md). The first of these that's true: a Trial he can win is
## waiting, a set of skills isn't his best or has no Form in an open row, an upgrade is behind what knights usually have at this rank, or he only needs to farm on.

const BETTER_SET := 1.1 ## A set is worth changing for one worth this many times as much.
const SETS := {true: "Bosses", false: "Farming"} ## The Bosses set first: it's the one that wins Trials.
## What the year sim's knights usually have as they win each rank, from Recruit on (its "typical" line, the middle one of its seeds): the
## ranks of the weapon, armor and ring, levels of training paid with Crystals (body) and with Hearts (heart), and of Techniques.
const TYPICAL := {
	"weapon": [0, 5, 5, 7, 9, 13, 14, 17, 18, 21, 21, 24, 26, 27, 30, 34, 37, 39],
	"armor": [0, 6, 8, 8, 9, 13, 16, 17, 18, 21, 22, 24, 26, 27, 29, 33, 37, 39],
	"ring": [0, 4, 5, 6, 8, 12, 13, 16, 17, 21, 21, 22, 25, 26, 29, 33, 36, 39],
	"body": [0, 1, 1, 2, 6, 14, 27, 41, 60, 79, 98, 121, 135, 165, 197, 223, 239, 260],
	"heart": [0, 1, 1, 2, 6, 14, 28, 42, 62, 82, 101, 126, 141, 173, 207, 236, 253, 275],
	"techniques": [0, 0, 0, 7, 13, 23, 36, 48, 62, 77, 89, 104, 112, 126, 140, 149, 155, 163],
}
const WAYS := {
	"weapon": "Your weapon is behind. Summon more at the Shop, then merge and enhance.",
	"armor": "Your armor is behind. Summon more at the Shop, then merge and enhance.",
	"ring": "Your ring is behind. Summon Accessories at the Shop, then merge and enhance.",
	"body": "Your training of the body is behind. Health tasks earn the Crystals for it.",
	"heart": "Your training of the heart is behind. Care tasks earn the Hearts for it.",
	"techniques": "Your Techniques are behind. Work tasks earn the Scrolls for them.",
}


## {"kind": "trial", "set", an upgrade's name or "farm", "text": what to tell the player}.
static func next(state: PlayerState) -> Dictionary:
	if Promotion.can_attempt(state) and Promotion.forecast(state, state.rank + 1)["verdict"] == Promotion.YES:
		return {"kind": "trial", "text": "You're ready for the Trial."}
	var stats := Stats.compute(state)
	for boss in SETS:
		var set_now := SkillBook.active(state, boss)
		var best := SkillBook.best_set(state, boss)
		if set_now.size() < best.size():
			return {"kind": "set", "text": "Your %s skills have an empty slot." % SETS[boss]}
		if SkillBook.set_worth(state, stats, best, boss) > SkillBook.set_worth(state, stats, set_now, boss) * BETTER_SET:
			return {"kind": "set", "text": "Your %s skills could be stronger. Try Equip best on the Skills page." % SETS[boss]}
		if Forms.to_pick(state, boss):
			return {"kind": "set", "text": "A Form is waiting for your %s set. Pick it on the Techniques page." % SETS[boss]}
	var worst := ""
	var least := state.rank # an upgrade is behind when knights of his own rank usually had more as they won it
	for what in TYPICAL:
		var at := standing(what, amount(state, what))
		if at < least:
			worst = what
			least = at
	if worst != "":
		return {"kind": worst, "text": WAYS[worst]}
	return {"kind": "farm", "text": "Nothing is behind. Keep fighting and logging tasks to get stronger."}


## How far he is with an upgrade, in the units of TYPICAL.
static func amount(state: PlayerState, what: String) -> int:
	match what:
		"weapon", "armor", "ring": return state.equipped[what]
		"techniques": return Techniques.total_levels(state)
	return Training.paid_with({"body": "crystals", "heart": "hearts"}[what]).reduce(func(sum, key): return sum + state.training[key], 0)


## The highest rank whose knights usually have no more of an upgrade than this.
static func standing(what: String, has: int) -> int:
	var at := 0
	for rank in TYPICAL[what].size():
		if has >= TYPICAL[what][rank]:
			at = rank
	return at
