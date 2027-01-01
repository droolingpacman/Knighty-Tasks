class_name Promotion
extends RefCounted
## The promotion ladder. Reach a rank's stage, then win its Trial, a duel
## against a monster, to be promoted. Every rank multiplies ATK and HP for good and
## most unlock something new.

## [name, best stage needed (index, 0 = 1-1), unlock text]. The ATK/HP multiplier
## each rank grants is derived from enemy growth (see rank_multiplier()).
const RANKS := [
	["Nameless", 0, ""],
	["Squire", 10, "2nd skill slot"],
	["Sellsword", 28, "Techniques row 1"],
	["Vanguard", 39, "3rd skill slot"],
	["Knight", 48, "Techniques row 2"],
	["Griffonheart", 62, "4th skill slot"],
	["Runeblade", 80, "Techniques row 3"],
	["Oathsworn", 98, "5th skill slot"],
	["Nightwarden", 116, "Offline time +2h"],
	["Dawnbringer", 134, "Techniques row 4"],
	["Champion", 152, "Offline time +2h"],
	["Dragonsbane", 170, "6th skill slot"],
	["Stormcrown", 188, ""],
	["Cinderborn", 206, ""],
	["Deathless", 224, ""],
	["Doomseer", 242, ""],
	["Voidbreaker", 260, ""],
	["Legend", 280, ""],
]
## Hero level a typical player has when winning each rank (from the year sim, rounded down;
## the last is extrapolated). Shown on the Promotion page as a hint, never a gate.
const RECOMMENDED_LEVEL := [1, 25, 40, 50, 60, 75, 95, 115, 135, 150, 170, 190, 205, 230, 245, 265, 280, 300]
## Rank that unlocks each skill slot (slot 1 is free).
const SLOT_RANKS := [0, 1, 3, 5, 7, 11]
const OFFLINE_RANKS := [8, 10] ## Each adds 2 hours of offline earnings.

## The monster of each rank's Trial: [kind (EnemySprite), name, how it comes in (BattleView.ENTRANCES)]. They grow up the
## ranks, from a little bigger than an enemy to four times the knight's height.
const MONSTERS := [
	[],
	["dire_badger", "Old Gnasher, the Dire Badger", "walk"],
	["dire_bear", "Mother Thornhide, the Dire Bear", "stomp"],
	["ogre", "Grubb the Toll-Keeper", "stomp"],
	["burrow_wyrm", "Undermaw, the Burrow Wyrm", "rise"],
	["griffon", "Skarnwing, the Griffon", "swoop"],
	["basilisk", "Stonegaze, the Basilisk", "walk"],
	["elder_treant", "Grandfather Rot", "stomp"],
	["hydra", "The Quarrel", "stomp"],
	["frozen_mammoth", "Winterback, the Frozen Mammoth", "stomp"],
	["chimera", "Threefold, the Chimera", "stomp"],
	["bone_dragon", "Cairnwing, the Bone Dragon", "rise"],
	["storm_cyclops", "Thunderlid, the Storm Cyclops", "stomp"],
	["ash_dragon", "Cindermaw, the Ash Dragon", "swoop"],
	["leviathan", "The Drowned King", "rise"],
	["fallen_seraph", "Ashen Grace, the Fallen Seraph", "swoop"],
	["void_titan", "Hollowheart, the Void Titan", "loom"],
	["world_eater", "The End of Roads", "loom"],
]

## What a furious Trial monster adds to the fight, by kind: from Oathsworn on, each something of its own. Combat.twist says
## when it's on; `text` stands under its bar. A broken special takes it away for a while (Combat.TWIST_LIFTED).
const TWISTS := {
	"elder_treant": {"kind": "regrow", "pct": 1.0, "text": "The rot heals it: break its special to stop it"}, # of its health, a second
	"hydra": {"kind": "heads", "pct": 5.0, "text": "If its special lands, a head grows back"}, # of its health
	"frozen_mammoth": {"kind": "hide", "pct": 30.0, "text": "Ice protects it: break its special to crack it"}, # less damage taken
	"chimera": {"kind": "triple", "pct": 30.0, "text": "Its special strikes three times"}, # of the first strike, for the other two
	"bone_dragon": {"kind": "rise", "pct": 15.0, "text": "Its bones may rise again"}, # of its health
	"storm_cyclops": {"kind": "storm", "pct": 12.0, "text": "Each special that lands makes it hit harder"}, # harder blows
	"ash_dragon": {"kind": "burn", "pct": 50.0, "secs": 4.0, "text": "If its special lands, it sets you on fire"}, # of the special's damage
	"leviathan": {"kind": "tide", "pct": 50.0, "text": "The tide halves your healing: break its special"},
	"fallen_seraph": {"kind": "ward", "pct": 5.0, "text": "If its special lands, it gains a shield"}, # of its health
	"void_titan": {"kind": "drain", "secs": 1.5, "text": "If its special lands, your skills slow down"},
	"world_eater": {"kind": "devour", "secs": 3.0, "text": "If its special lands, you lose time"},
}

const TRIAL_TIME := 45.0
const TRIAL_HP_MULT := 2.0 ## Trial monster HP vs. the boss of the required stage...
const TRIAL_ATK_MULT := 1.25 ## ...and its blows.


static func name_of(rank: int) -> String:
	return RANKS[rank][0]


## The rank's crest (56x56 with its halo, tools/art/crests.py), its file named after the rank.
static func crest(rank: int) -> Texture2D:
	return load("res://assets/sprites/icons/crests/%s.png" % name_of(rank).to_lower())


## The kind of monster in the Trial for `rank`, and its name.
static func monster(rank: int) -> String:
	return MONSTERS[rank][0]


static func monster_name(rank: int) -> String:
	return MONSTERS[rank][1]


## Its name in two lines, for its entrance: what it's called, and what it is ("" when the name says it all).
static func monster_card(rank: int) -> Array:
	var parts := monster_name(rank).split(", ")
	return [parts[0], parts[1] if parts.size() > 1 else ""]


static func is_max(rank: int) -> bool:
	return rank >= RANKS.size() - 1


## Share of the enemy toughness gained since the previous rank that a promotion
## cancels out. The rest has to come from gear, skills, training and techniques:
## that remainder is the grind between trials. Early upgrades are cheap, so
## early ranks cover less; late ones a little more.
const COVER_EARLY := 0.30
const COVER_LATE := 0.38
const LEAST_JUMP := 2.0 ## Every promotion at least doubles his ATK and HP.
const MOST_JUMP := 2.95 ## Holds Sellsword back: the many stages before it would give more, and he'd be stronger for good.
const COVER_CURVE := 2.0 ## >1 keeps cover low through mid-game and rises late.


static func cover(rank: int) -> float:
	return lerpf(COVER_EARLY, COVER_LATE, pow(float(rank - 1) / (RANKS.size() - 2), COVER_CURVE))


## ATK/HP multiplier granted by reaching `rank` on its own.
static func rank_multiplier(rank: int) -> float:
	if rank <= 0:
		return 1.0
	var grown := Balance.enemy_hp_log(required_stage(rank)) - Balance.enemy_hp_log(required_stage(rank - 1))
	return clampf(exp(cover(rank) * grown), LEAST_JUMP, MOST_JUMP)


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


## How the Trial for `rank` would go with the Bosses set: {"win": seconds to beat the monster, "slow": the same with few crits,
## "last": seconds he'd stand (INF: for good), "verdict": YES, MAYBE or NO}. Crits are worth hundreds of blows late in the year, so a win that needs
## a lucky one is only a MAYBE.
static func forecast(state: PlayerState, rank: int) -> Dictionary:
	var st := Stats.against_boss(Stats.compute(state))
	var monster := trial_enemy(rank)
	var hits: float = st["atk_speed"] * TRIAL_TIME
	var unlucky := st.merged({"crit_rate": maxf(st["crit_rate"] - UNLUCKY * sqrt(st["crit_rate"] * (1.0 - st["crit_rate"]) / hits), 0.0)}, true)
	var win: float = monster["hp"] / maxf(st["dps"], 0.001)
	var slow: float = monster["hp"] / maxf(Stats.estimated_dps(unlucky), 0.001)
	var last := Stats.lasts(st, monster["atk"], 1000.0)
	var limit := minf(TRIAL_TIME, last)
	var verdict := YES if slow < limit * 0.85 else (MAYBE if win < limit * 1.2 else NO)
	return {"win": win, "slow": slow, "last": last if last < 1000.0 else INF, "verdict": verdict}


enum {NO, MAYBE, YES}
const UNLUCKY := 1.3 ## How far below the average a run of few crits is, in standard deviations: about one fight in ten.


static func skill_slots(rank: int) -> int:
	return SLOT_RANKS.filter(func(r): return rank >= r).size()


static func offline_hours(rank: int) -> float:
	return Balance.OFFLINE_CAP_HOURS + 2.0 * OFFLINE_RANKS.filter(func(r): return rank >= r).size()


## Stats of the Trial champion for promoting into `next_rank`.
static func trial_enemy(next_rank: int) -> Dictionary:
	var st := required_stage(next_rank)
	return {"hp": Balance.boss_hp(st) * TRIAL_HP_MULT, "atk": Balance.boss_atk(st) * TRIAL_ATK_MULT}
