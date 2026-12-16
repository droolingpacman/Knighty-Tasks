class_name Promotion
extends RefCounted
## The promotion ladder. Reach a rank's stage, then win a Trial duel against a
## rival knight to be promoted. Every rank multiplies ATK and HP for good and
## most unlock something new.

## [name, best stage needed (index, 0 = 1-1), ATK/HP multiplier gained, unlock text]
const RANKS := [
	["Recruit", 0, 1.0, ""],
	["Squire", 10, 1.5, "2nd skill slot"],
	["Man-at-Arms", 22, 1.5, "Techniques (row 1)"],
	["Sergeant", 36, 1.6, "3rd skill slot"],
	["Knight", 52, 1.6, "Techniques row 2"],
	["Knight-Errant", 70, 1.7, "4th skill slot"],
	["Banneret", 90, 1.7, "Techniques row 3"],
	["Templar", 112, 1.8, "5th skill slot"],
	["Warden", 136, 1.8, "Offline time +2h"],
	["Paladin", 162, 1.9, "Techniques row 4"],
	["Champion", 190, 1.9, "Offline time +2h"],
	["Warlord", 220, 2.0, "6th skill slot"],
	["Lord Commander", 252, 2.0, ""],
	["Ashen Knight", 286, 2.1, ""],
	["Grave Knight", 322, 2.1, ""],
	["Abyssal Knight", 360, 2.2, ""],
	["Voidbound", 400, 2.3, ""],
	["Legend", 450, 2.5, ""],
]
## Rank that unlocks each skill slot (slot 1 is free).
const SLOT_RANKS := [0, 1, 3, 5, 7, 11]
const OFFLINE_RANKS := [8, 10] ## Each adds 2 hours of offline earnings.

const TRIAL_TIME := 45.0
const TRIAL_HP_MULT := 12.0 ## Trial champion HP vs. a normal enemy of the required stage.
const TRIAL_ATK_MULT := 2.5


static func name_of(rank: int) -> String:
	return RANKS[rank][0]


static func is_max(rank: int) -> bool:
	return rank >= RANKS.size() - 1


## Total ATK/HP multiplier from all ranks up to `rank`.
static func multiplier(rank: int) -> float:
	var m := 1.0
	for i in range(1, rank + 1):
		m *= RANKS[i][2]
	return m


static func required_stage(rank: int) -> int:
	return RANKS[rank][1]


## True when the next rank's stage requirement is met.
static func can_attempt(state: PlayerState) -> bool:
	return not is_max(state.rank) and state.best_stage >= required_stage(state.rank + 1)


static func skill_slots(rank: int) -> int:
	return SLOT_RANKS.filter(func(r): return rank >= r).size()


static func offline_hours(rank: int) -> float:
	return Balance.OFFLINE_CAP_HOURS + 2.0 * OFFLINE_RANKS.filter(func(r): return rank >= r).size()


## Stats of the Trial champion for promoting into `next_rank`.
static func trial_enemy(next_rank: int) -> Dictionary:
	var st := required_stage(next_rank)
	return {"hp": Balance.enemy_hp(st) * TRIAL_HP_MULT, "atk": Balance.enemy_atk(st) * TRIAL_ATK_MULT}
