class_name Balance
extends RefCounted
## Every tunable number in the game lives here, so balancing means editing one file.

# --- Gear ------------------------------------------------------------------

## Gritty grade names (lowest to highest). Colors follow the usual grey/green/blue/purple/orange/red
## order so the ranking still reads at a glance.
const GRADES := ["Rusted", "Iron", "Steel", "Moonsteel", "Ashen", "Abyssal"]
const GRADE_COLORS := ["9aa0a8", "5fbf5a", "4a8fe0", "a95fe0", "f0a040", "e03a3a"]
const TIERS_PER_GRADE := 4
const RANKS := 24 ## GRADES.size() * TIERS_PER_GRADE

const MERGE_COST := 5 ## Spare copies consumed to make one of the next rank.
const OWNED_EFFECT_RATIO := 0.25 ## Owned effect = equipped effect x this.
const ENHANCE_BONUS_PER_LEVEL := 0.10 ## +10% of the base effect per enhance level.

## Equipped effect (in %) of an item at `rank`, enhance level 0.
static func item_base_effect(rank: int) -> float:
	return 15.0 * pow(1.30, rank)


static func item_effect(rank: int, level: int) -> float:
	return item_base_effect(rank) * (1.0 + ENHANCE_BONUS_PER_LEVEL * level)


static func item_max_level(rank: int) -> int:
	return 10 + 10 * grade_of(rank)


## Ingots needed to go from `level` to `level + 1`.
static func enhance_cost(rank: int, level: int) -> int:
	return int(ceil(3.0 * pow(1.12, level) * (1.0 + 0.5 * rank)))


static func grade_of(rank: int) -> int:
	return rank / TIERS_PER_GRADE


static func tier_of(rank: int) -> int:
	return rank % TIERS_PER_GRADE


# --- Summoning -------------------------------------------------------------

const SUMMON_COST := 1 ## Stars per pull.
const PITY_PULLS := 100 ## Guaranteed Moonsteel+ after this many pulls without one.
const PITY_MIN_GRADE := 3 ## Moonsteel
## Total pulls on a banner needed to reach summon level 1, 2, ... 10.
const SUMMON_LEVEL_PULLS := [0, 50, 150, 400, 800, 1500, 3000, 5000, 8000, 12000]
## Grade odds (%) at summon level 1 and at level 10. Levels in between are interpolated.
const GRADE_ODDS_L1 := [80.0, 17.0, 2.7, 0.27, 0.027, 0.003]
const GRADE_ODDS_L10 := [40.0, 33.0, 18.0, 7.0, 1.7, 0.3]
const TIER_ODDS := [50.0, 30.0, 15.0, 5.0]


static func summon_level(pulls: int) -> int:
	var level := 1
	for i in SUMMON_LEVEL_PULLS.size():
		if pulls >= SUMMON_LEVEL_PULLS[i]:
			level = i + 1
	return level


static func grade_odds(level: int) -> Array[float]:
	var t := clampf((level - 1) / 9.0, 0.0, 1.0)
	var odds: Array[float] = []
	for g in GRADES.size():
		odds.append(lerpf(GRADE_ODDS_L1[g], GRADE_ODDS_L10[g], t))
	return odds


# --- Growth stats (bought with Gold) ---------------------------------------

## stat id -> [base cost, cost growth per level, max level (0 = none)]
const GROWTH := {
	"atk": [10.0, 1.06, 0],
	"hp": [10.0, 1.06, 0],
	"regen": [20.0, 1.07, 0],
	"crit_rate": [50.0, 1.08, 450],
	"crit_dmg": [40.0, 1.07, 0],
	"atk_speed": [60.0, 1.09, 300],
}
const GROWTH_ORDER := ["atk", "hp", "regen", "crit_rate", "crit_dmg", "atk_speed"]


static func growth_cost(stat: String, level: int) -> float:
	var g: Array = GROWTH[stat]
	return floor(g[0] * pow(g[1], level))


static func growth_max_level(stat: String) -> int:
	return GROWTH[stat][2]


# --- Hero base stats -------------------------------------------------------

const BASE_ATK := 10.0
const ATK_PER_LEVEL := 4.0
const BASE_HP := 100.0
const HP_PER_LEVEL := 20.0
const BASE_REGEN := 1.0
const REGEN_PER_LEVEL := 1.0
const BASE_CRIT_RATE := 0.05
const CRIT_RATE_PER_LEVEL := 0.001
const BASE_CRIT_DMG := 1.5
const CRIT_DMG_PER_LEVEL := 0.01
const BASE_ATK_SPEED := 1.0 ## Attacks per second.
const ATK_SPEED_PER_LEVEL := 0.005
const POWER_TRAINING_PCT := 5.0 ## ATK % per Power training level (paid with Crystals).
const VITALITY_TRAINING_PCT := 5.0 ## HP % per Vitality training level (paid with Hearts).
const TRAINING := {"power": ["crystals", "Power", "ATK"], "vitality": ["hearts", "Vitality", "HP"]}


## Cost of the next training level, in the training's currency.
static func training_cost(level: int) -> int:
	return int(ceil(4.0 * pow(1.08, level)))

# --- Stages & enemies --------------------------------------------------------

const STAGES_PER_CHAPTER := 10
const KILLS_PER_STAGE := 10
const BOSS_TIME := 30.0 ## Seconds to beat a boss.
const BOSS_HP_MULT := 6.0
const BOSS_ATK_MULT := 2.0
const BOSS_GOLD_MULT := 8.0
const OFFLINE_CAP_HOURS := 8.0


## Enemy HP grows fast per stage early on and settles to a slower rate later, so
## early power spikes don't run away and late-game upgrades still move you forward.
## ln(growth per stage) = LATE + (EARLY - LATE) * e^(-stage / FALLOFF)
const ENEMY_HP_RATE_EARLY := 0.30
const ENEMY_HP_RATE_LATE := 0.068
const ENEMY_HP_RATE_FALLOFF := 45.0
const ENEMY_ATK_EXPONENT := 0.78 ## Enemy ATK grows like HP^this.
const ENEMY_GOLD_GROWTH := 1.09


## ln(HP / base HP) at `stage`: the integral of the per-stage growth rate.
static func enemy_hp_log(stage: int) -> float:
	var d := ENEMY_HP_RATE_EARLY - ENEMY_HP_RATE_LATE
	return ENEMY_HP_RATE_LATE * stage + d * ENEMY_HP_RATE_FALLOFF * (1.0 - exp(-stage / ENEMY_HP_RATE_FALLOFF))


static func enemy_hp(stage: int) -> float:
	return 20.0 * exp(enemy_hp_log(stage))


static func enemy_atk(stage: int) -> float:
	return 3.0 * exp(enemy_hp_log(stage) * ENEMY_ATK_EXPONENT)


static func enemy_gold(stage: int) -> float:
	return 2.0 * pow(ENEMY_GOLD_GROWTH, stage)


## Rewards for beating a stage's boss for the first time. Kept small on purpose:
## real-life tasks are meant to be the main source of Stars and Ingots.
static func first_clear_reward(stage: int) -> Dictionary:
	var chapter_end := stage % STAGES_PER_CHAPTER == STAGES_PER_CHAPTER - 1
	var reward := {"ingots": 1 + stage / 20}
	if chapter_end:
		reward["stars"] = 5 # Stars mostly come from real-life tasks
		reward["scrolls"] = 3 # a taste of skills even without Work tasks
	return reward


static func stage_name(stage: int) -> String:
	return "%d-%d" % [stage / STAGES_PER_CHAPTER + 1, stage % STAGES_PER_CHAPTER + 1]
