class_name Forms
extends RefCounted
## Forms: ways to fight that come with the Techniques. A row of them opens with each row of Techniques, one from every path, and
## he fights with one of the row: free, and changed at any time. The Farming and the Bosses set have a pick of their own, and
## the fight takes the one it needs, as with skills. Combat does what they say; Stats estimates what they're worth.

## id -> its name, path, row and what it does, with the last of its numbers (`n`) in their order. Icons: assets/sprites/icons/techniques/<id>.png.
const LIST := {
	"follow_through": {"name": "Follow-Through", "path": "steel", "row": 0, "n": [],
		"text": "When a swing fells an enemy, what's left of the blow hits the next one."},
	"kindled": {"name": "Kindled", "path": "ember", "row": 0, "n": [15, 70],
		"text": "Skills deal %d%% more while he has over %d%% of his HP."},
	"long_stride": {"name": "Long Stride", "path": "oak", "row": 0, "n": [30],
		"text": "He runs %d%% faster from fight to fight."},
	"flowing_blade": {"name": "Flowing Blade", "path": "steel", "row": 1, "n": [0.04],
		"text": "Every swing that lands takes %s seconds off all his cooldowns."},
	"echo": {"name": "Echo", "path": "ember", "row": 1, "n": [3, 60],
		"text": "Every %drd damage skill strikes a second time, for %d%% of its damage."},
	"reaper": {"name": "Reaper", "path": "oak", "row": 1, "n": [5],
		"text": "Felling an enemy, or breaking a boss's special, heals %d%% of his HP."},
	"open_wounds": {"name": "Open Wounds", "path": "steel", "row": 2, "n": [3, 5],
		"text": "Each crit leaves a wound: the enemy takes %d%% more damage, up to %d times."},
	"slow_burn": {"name": "Slow Burn", "path": "ember", "row": 2, "n": [30, 10],
		"text": "Big hits deal %d%% more, but take %d%% longer to come back."},
	"breaker": {"name": "Breaker", "path": "oak", "row": 2, "n": [2, 50],
		"text": "A boss whose special he breaks staggers twice as long. Chests hold %d%% more."},
	"killing_blow": {"name": "Killing Blow", "path": "steel", "row": 3, "n": [50, 30],
		"text": "+%d%% damage to bosses with less than %d%% of their health left. Other enemies that low fall at once."},
	"chain_casting": {"name": "Chain Casting", "path": "ember", "row": 3, "n": [35],
		"text": "After a big hit, the next skill he uses comes back %d%% faster."},
	"last_stand": {"name": "Last Stand", "path": "oak", "row": 3, "n": [40, 40, 10],
		"text": "Once a fight, a blow that would fell him leaves him at %d%% HP, and he deals +%d%% damage for %d seconds."},
}


## A Form's numbers.
static func n(id: String, i := 0) -> float:
	return LIST[id]["n"][i]


## One as a fraction: 0.15 for 15%.
static func pct(id: String, i := 0) -> float:
	return n(id, i) / 100.0


static func text(id: String) -> String:
	var words: String = LIST[id]["text"]
	var numbers: Array = LIST[id]["n"]
	var holes := words.count("%d") + words.count("%s")
	return words % numbers.slice(numbers.size() - holes) if holes > 0 else words


## The Forms of a row, in the order of the paths.
static func ids_in_row(row: int) -> Array:
	return LIST.keys().filter(func(id): return LIST[id]["row"] == row)


## What a set has picked: Form id -> 1.
static func picks(state: PlayerState, boss := false) -> Dictionary:
	return state.boss_forms if boss else state.forms


## The Form a set has picked in a row, or "".
static func picked(state: PlayerState, row: int, boss := false) -> String:
	for id in ids_in_row(row):
		if picks(state, boss).has(id):
			return id
	return ""


## Picks a Form for a set, in place of the one of its row he had.
static func pick(state: PlayerState, id: String, boss := false) -> bool:
	var row: int = LIST[id]["row"]
	if not Techniques.row_open(state, row):
		return false
	for other in ids_in_row(row):
		picks(state, boss).erase(other)
	picks(state, boss)[id] = 1
	return true


## The Forms a set fights with: those picked in the rows that are open.
static func active(state: PlayerState, boss := false) -> Array:
	return range(Techniques.ROWS.size()).filter(func(row): return Techniques.row_open(state, row)) \
		.map(func(row): return picked(state, row, boss)).filter(func(id): return id != "")


## True when a row is open and a set has nothing picked in it.
static func to_pick(state: PlayerState, boss := false) -> bool:
	return range(Techniques.ROWS.size()).any(func(row): return Techniques.row_open(state, row) and picked(state, row, boss) == "")
