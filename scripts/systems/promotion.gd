class_name Promotion
extends RefCounted
## The promotion ladder. Reach a rank's stage, then win its Trial, a duel
## against a monster, to be promoted. Every rank multiplies ATK and HP for good and
## most unlock something new.

## [name, best stage needed (index, 0 = 1-1), unlock text]. The ATK/HP multiplier
## each rank grants is derived from enemy growth (see rank_multiplier()).
const RANKS := [
	["Recruit", 0, ""],
	["Squire", 10, "2nd skill slot"],
	["Man-at-Arms", 20, "Techniques (row 1)"],
	["Sergeant", 32, "3rd skill slot"],
	["Knight", 46, "Techniques row 2"],
	["Knight-Errant", 62, "4th skill slot"],
	["Banneret", 80, "Techniques row 3"],
	["Templar", 98, "5th skill slot"],
	["Warden", 116, "Offline time +2h"],
	["Paladin", 134, "Techniques row 4"],
	["Champion", 152, "Offline time +2h"],
	["Warlord", 170, "6th skill slot"],
	["Lord Commander", 188, ""],
	["Ashen Knight", 206, ""],
	["Grave Knight", 224, ""],
	["Abyssal Knight", 242, ""],
	["Voidbound", 260, ""],
	["Legend", 280, ""],
]
## Hero level a typical player has when winning each rank (from the year sim, rounded down;
## the last three are extrapolated). Shown on the Promotion page as a hint, never a gate.
const RECOMMENDED_LEVEL := [1, 20, 21, 30, 50, 70, 90, 100, 120, 140, 150, 175, 190, 210, 235, 245, 260, 275]
## Rank that unlocks each skill slot (slot 1 is free).
const SLOT_RANKS := [0, 1, 3, 5, 7, 11]
const OFFLINE_RANKS := [8, 10] ## Each adds 2 hours of offline earnings.

## The monster of each rank's Trial: [kind (EnemySprite), name, how it comes in (BattleView.ENTRANCES)]. They grow up the
## ranks, from a little bigger than an enemy to four times the knight's height.
const MONSTERS := [
	[],
	["dire_badger", "Dire Badger", "walk"],
	["dire_bear", "Dire Bear", "stomp"],
	["ogre", "Ogre", "stomp"],
	["burrow_wyrm", "Burrow Wyrm", "rise"],
	["griffon", "Griffon", "swoop"],
	["basilisk", "Basilisk", "walk"],
	["elder_treant", "Elder Treant", "stomp"],
	["hydra", "Hydra", "stomp"],
	["frozen_mammoth", "Frozen Mammoth", "stomp"],
	["chimera", "Chimera", "stomp"],
	["bone_dragon", "Bone Dragon", "rise"],
	["storm_cyclops", "Storm Cyclops", "stomp"],
	["ash_dragon", "Ash Dragon", "swoop"],
	["leviathan", "Leviathan", "rise"],
	["fallen_seraph", "Fallen Seraph", "swoop"],
	["void_titan", "Void Titan", "loom"],
	["world_eater", "World-Eater", "loom"],
]

const TRIAL_TIME := 45.0
const TRIAL_HP_MULT := 2.0 ## Trial monster HP vs. the boss of the required stage...
const TRIAL_ATK_MULT := 1.25 ## ...and its blows.


static func name_of(rank: int) -> String:
	return RANKS[rank][0]


## The rank's crest (32x32, tools/art/crests.py), its file named after the rank: "man_at_arms".
static func crest(rank: int) -> Texture2D:
	return load("res://assets/sprites/icons/crests/%s.png" % name_of(rank).to_lower().replace(" ", "_").replace("-", "_"))


## The kind of monster in the Trial for `rank`, and its name.
static func monster(rank: int) -> String:
	return MONSTERS[rank][0]


static func monster_name(rank: int) -> String:
	return MONSTERS[rank][1]


static func is_max(rank: int) -> bool:
	return rank >= RANKS.size() - 1


## Share of the enemy toughness gained since the previous rank that a promotion
## cancels out. The rest has to come from gear, skills, training and techniques:
## that remainder is the grind between trials. Early upgrades are cheap, so
## early ranks cover less; late ones a little more.
const COVER_EARLY := 0.30
const COVER_LATE := 0.38
const COVER_CURVE := 2.0 ## >1 keeps cover low through mid-game and rises late.


static func cover(rank: int) -> float:
	return lerpf(COVER_EARLY, COVER_LATE, pow(float(rank - 1) / (RANKS.size() - 2), COVER_CURVE))


## ATK/HP multiplier granted by reaching `rank` on its own.
static func rank_multiplier(rank: int) -> float:
	if rank <= 0:
		return 1.0
	var grown := Balance.enemy_hp_log(required_stage(rank)) - Balance.enemy_hp_log(required_stage(rank - 1))
	return exp(cover(rank) * grown)


## Total ATK/HP multiplier from all ranks up to `rank`.
static func multiplier(rank: int) -> float:
	var m := 1.0
	for i in range(1, rank + 1):
		m *= rank_multiplier(i)
	return m


static func recommended_level(rank: int) -> int:
	return RECOMMENDED_LEVEL[clampi(rank, 0, RECOMMENDED_LEVEL.size() - 1)]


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
	return {"hp": Balance.boss_hp(st) * TRIAL_HP_MULT, "atk": Balance.boss_atk(st) * TRIAL_ATK_MULT}
