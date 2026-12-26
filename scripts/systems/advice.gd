class_name Advice
extends RefCounted
## What's holding him back from the next rank, for the Promotion page. The first of these that's true: a Trial he can win is
## waiting, a set of skills isn't his best, an upgrade is behind what knights usually have at this rank, or he only needs to farm on.

const BETTER_SET := 1.1 ## A set is worth changing for one worth this many times as much.
const SETS := {true: "Bosses", false: "Farming"} ## The Bosses set first: it's the one that wins Trials.
## What the year sim's knights usually have as they win each rank, from Recruit on (its "typical" line, the middle one of its seeds): the
## ranks of the weapon, armor and ring, levels of Power and Vitality training, and points in Techniques.
const TYPICAL := {
	"weapon": [0, 5, 6, 7, 9, 13, 14, 17, 18, 21, 22, 25, 25, 26, 29, 33, 37, 39],
	"armor": [0, 7, 8, 8, 10, 13, 16, 17, 18, 21, 22, 25, 26, 27, 30, 33, 37, 39],
	"ring": [0, 4, 5, 6, 9, 10, 12, 16, 18, 20, 21, 24, 25, 25, 29, 32, 37, 39],
	"power": [0, 1, 1, 3, 9, 16, 22, 28, 36, 40, 44, 48, 50, 53, 56, 58, 59, 61],
	"vitality": [0, 1, 1, 2, 5, 10, 16, 21, 28, 33, 36, 40, 42, 45, 48, 50, 51, 53],
	"techniques": [0, 0, 0, 7, 14, 23, 35, 46, 64, 78, 89, 106, 114, 126, 139, 148, 154, 163],
}
const WAYS := {
	"weapon": "Your weapon is behind. Summon more at the Shop, then merge and enhance.",
	"armor": "Your armor is behind. Summon more at the Shop, then merge and enhance.",
	"ring": "Your ring is behind. Summon Accessories at the Shop, then merge and enhance.",
	"power": "Power training is behind. Health tasks earn the Crystals for it.",
	"vitality": "Vitality training is behind. Care tasks earn the Hearts for it.",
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
		"techniques": return state.techniques.values().reduce(func(a, b): return a + b, 0)
	return state.training[what]


## The highest rank whose knights usually have no more of an upgrade than this.
static func standing(what: String, has: int) -> int:
	var at := 0
	for rank in TYPICAL[what].size():
		if has >= TYPICAL[what][rank]:
			at = rank
	return at
