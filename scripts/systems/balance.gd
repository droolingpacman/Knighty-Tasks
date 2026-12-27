class_name Balance
extends RefCounted
## Every tunable number in the game lives here, so balancing means editing one file.

# --- Gear ------------------------------------------------------------------

## Gritty grade names (lowest to highest). Colors follow the usual grey/green/blue/purple/orange/red
## order so the ranking still reads at a glance. The four past Abyssal are the late game: they only
## start dropping at high summon levels, so they arrive over the course of the year, and Wyrmforged after it.
const GRADES := ["Rusted", "Iron", "Steel", "Moonsteel", "Ashen", "Abyssal", "Hallowed", "Eclipsed", "Primordial", "Wyrmforged"]
const GRADE_COLORS := ["9aa0a8", "5fbf5a", "4a8fe0", "a95fe0", "f0a040", "e03a3a", "f0dc8c", "2fd6b0", "ff5ad2", "b4ff28"]
const TIERS_PER_GRADE := 4
const RANKS := 40 ## GRADES.size() * TIERS_PER_GRADE

const MERGE_COST := 5 ## Spare copies consumed to make one of the next rank.
const OWNED_EFFECT_RATIO := 0.25 ## Owned effect = equipped effect x this.
const ENHANCE_BONUS_PER_LEVEL := 0.10 ## +10% of the base effect per enhance level.
## Awakening: spend spare copies of an item to push it further.
const AWAKEN_MAX := 5
const AWAKEN_EFFECT := 0.25 ## +25% of the item's effect per awakening.
const AWAKEN_LEVELS := 5 ## +5 max enhance levels per awakening.

const ITEM_GROWTH := 1.30 ## Effect growth per rank, Rusted to Abyssal.
const LATE_ITEM_GROWTH := 1.15 ## Gentler growth per rank past Abyssal, so the late grades stay a slow climb.
const LATE_FROM_RANK := 23 ## Last Abyssal rank; growth switches after it.

## Equipped effect (in %) of an item at `rank`, enhance level 0.
static func item_base_effect(rank: int) -> float:
	return 15.0 * pow(ITEM_GROWTH, mini(rank, LATE_FROM_RANK)) * pow(LATE_ITEM_GROWTH, maxi(rank - LATE_FROM_RANK, 0))


static func item_effect(rank: int, level: int, awaken := 0) -> float:
	return item_base_effect(rank) * (1.0 + ENHANCE_BONUS_PER_LEVEL * level) * (1.0 + AWAKEN_EFFECT * awaken)


static func item_max_level(rank: int, awaken := 0) -> int:
	return 10 + 10 * grade_of(rank) + AWAKEN_LEVELS * awaken


## Spare copies needed to awaken from `awaken` to `awaken + 1` (1, 2, 3, 4, 5).
static func awaken_cost(awaken: int) -> int:
	return awaken + 1


## Ingots needed to go from `level` to `level + 1`.
static func enhance_cost(rank: int, level: int) -> int:
	return int(ceil(3.0 * pow(1.12, level) * (1.0 + 0.5 * rank)))


static func grade_of(rank: int) -> int:
	return rank / TIERS_PER_GRADE


static func tier_of(rank: int) -> int:
	return rank % TIERS_PER_GRADE


# --- Summoning -------------------------------------------------------------

const SUMMON_COST := 1 ## Stars per pull.
const PITY_PULLS := 100 ## A banner guarantees its pity grade (or better) after this many pulls without one.
## Total pulls on a banner needed to reach summon level 1, 2, ... 11. At ~6-7 pulls a day
## (a typical task log) a banner gains a level every month or two through the first year.
const SUMMON_LEVEL_PULLS := [0, 50, 150, 300, 500, 760, 1060, 1420, 1820, 2250, 2490]
## Grade odds (%) per summon level: Rusted .. Wyrmforged. Late grades unlock level by level.
const GRADE_ODDS := [
	[80.0, 17.0, 2.7, 0.27, 0.03, 0.0, 0.0, 0.0, 0.0, 0.0],
	[72.0, 22.0, 5.0, 0.9, 0.1, 0.01, 0.0, 0.0, 0.0, 0.0],
	[64.0, 26.0, 8.0, 1.7, 0.25, 0.03, 0.0, 0.0, 0.0, 0.0],
	[58.0, 28.0, 11.0, 2.5, 0.45, 0.06, 0.005, 0.0, 0.0, 0.0],
	[53.0, 30.0, 13.0, 3.3, 0.65, 0.1, 0.012, 0.0, 0.0, 0.0],
	[49.0, 31.0, 15.0, 4.0, 0.85, 0.15, 0.025, 0.002, 0.0, 0.0],
	[46.0, 32.0, 16.0, 5.0, 1.1, 0.2, 0.04, 0.005, 0.0005, 0.0],
	[43.0, 32.0, 17.0, 6.0, 1.3, 0.25, 0.06, 0.01, 0.001, 0.0],
	[41.0, 33.0, 17.5, 6.5, 1.5, 0.28, 0.08, 0.015, 0.002, 0.0],
	[40.0, 33.0, 18.0, 7.0, 1.7, 0.3, 0.1, 0.02, 0.003, 0.0],
	[39.0, 33.0, 18.5, 7.4, 1.85, 0.33, 0.12, 0.025, 0.005, 0.001],
]
## Pity grade per summon level: Moonsteel at first, rising to Primordial at level 10 and Wyrmforged at 11.
## This is what makes each late grade arrive on a schedule instead of pure luck.
const PITY_GRADE := [3, 3, 4, 4, 5, 5, 6, 6, 7, 8, 9]
const TIER_ODDS := [50.0, 30.0, 15.0, 5.0]


static func summon_level(pulls: int) -> int:
	var level := 1
	for i in SUMMON_LEVEL_PULLS.size():
		if pulls >= SUMMON_LEVEL_PULLS[i]:
			level = i + 1
	return level


static func grade_odds(level: int) -> Array[float]:
	var odds: Array[float] = []
	odds.assign(GRADE_ODDS[clampi(level, 1, GRADE_ODDS.size()) - 1])
	return odds


static func pity_grade(level: int) -> int:
	return PITY_GRADE[clampi(level, 1, PITY_GRADE.size()) - 1]


## Rolls one pull's grade on a banner, applying and updating its pity counter.
## `info` is the banner's {"pulls", "pity"} record.
static func roll_with_pity(info: Dictionary, rng: RandomNumberGenerator) -> int:
	var level := summon_level(info["pulls"])
	var grade := Armory.roll_grade(level, rng)
	var floor_grade := pity_grade(level)
	if info["pity"] + 1 >= PITY_PULLS and grade < floor_grade:
		grade = floor_grade
	info["pulls"] += 1
	info["pity"] = 0 if grade >= floor_grade else info["pity"] + 1
	return grade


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

# --- Training (Training) -------------------------------------------------------

const TRAINING_PCT := 1.0 ## Each level of a drill multiplies its stat by this many % more...
const TRAINING_STEP := 10 ## ...and every so many levels...
const TRAINING_STEP_PCT := 2.0 ## ...by this many % on top.
## Price of a drill's first level, how much more each level costs, and the most one ever costs: what a Big task pays on a full
## streak, so that one is always worth a level. Care tasks pay half as many Hearts as Health tasks pay Crystals.
const TRAINING_COST := {"crystals": [8.0, 0.4, 24.0], "hearts": [4.0, 0.2, 12.0]}


## What `level` levels of a drill multiply its stat by.
static func training_mult(level: int) -> float:
	return pow(1.0 + TRAINING_PCT / 100.0, level) * pow(1.0 + TRAINING_STEP_PCT / 100.0, level / TRAINING_STEP)


## Cost of the next level after `level`, in `currency`.
static func training_cost(currency: String, level: int) -> int:
	var c: Array = TRAINING_COST[currency]
	return int(ceil(minf(c[0] + c[1] * level, c[2])))


# --- Hero level (EXP from kills and tasks) -----------------------------------

## EXP per normal kill at `stage` grows like enemy gold, so a level costs about the same
## farming time at any point of the year. Bosses pay BOSS_EXP_MULT kills' worth.
const EXP_BASE := 2.0
const EXP_GROWTH := 1.09
const BOSS_EXP_MULT := 4.7
## A level costs kill_exp(level) x (KILLS_PER_LEVEL_BASE + KILLS_PER_LEVEL_SQ x level^2) EXP:
## kills at the stage matching the level, more of them each level. Since EXP comes from the
## stage you're on, the level keeps pace with the stage on its own and lags it a little.
const KILLS_PER_LEVEL_BASE := 10.0
const KILLS_PER_LEVEL_SQ := 5.0
## EXP for a paid task (Small, Medium, Big), in kills' worth at the deepest stage reached.
## With the daily chest, tasks are meant to give about 60% of a typical day's EXP (checked with the year sim).
const TASK_EXP_KILLS := [6000.0, 18000.0, 48000.0]
const CHEST_EXP_KILLS := 12000.0 ## The daily goal chest's EXP, in the same units.
## What one level point adds, in % (Might: ATK, Fortitude: HP, Fortune: Gold and EXP).
const ATTRIBUTE_PCT := {"might": 1.0, "fortitude": 1.0, "fortune": 1.0}


static func kill_exp(stage: int) -> float:
	return EXP_BASE * pow(EXP_GROWTH, stage)


## EXP needed to go from `level` to `level + 1`.
static func exp_to_next(level: int) -> float:
	return kill_exp(level) * (KILLS_PER_LEVEL_BASE + KILLS_PER_LEVEL_SQ * level * level)


# --- Stages & enemies --------------------------------------------------------

const STAGES_PER_CHAPTER := 10
const WAVES := 10 ## Waves in a lap of a stage; with auto-boss on, the boss comes after a full lap.
const CHEST_WAVES := 2.0 ## The treasure chest ending each lap holds this many waves' worth of gold and EXP.
## Enemies in each wave of a stage: [first stage (counted from 0), size]. From WAVE_LATE on it goes round WAVE_ROUND,
## WAVE_HOLD stages on each, so that big crowds and small tough waves take turns.
const WAVE_SIZES := [[0, 1], [3, 2], [6, 3], [20, 4], [30, 5], [60, 6], [74, 7], [87, 8], [100, 10], [120, 12], [130, 14], [140, 16]]
const WAVE_LATE := 150
const WAVE_HOLD := 4
const WAVE_ROUND := [18, 9, 14, 6, 16, 11, 7, 17, 12, 8, 15, 10]
## What a whole wave adds up to, in the health, blows and pay of one "kill" (enemy_hp, enemy_atk, enemy_gold and
## kill_exp): shared among its enemies.
const WAVE_HP := [1.8, 2.8] ## Rising from the first of WAVE_HP_OVER's stages to the second, so small late waves don't all fall at a blow each.
const WAVE_HP_OVER := [140, 200]
const WAVE_ATK := [1.2, 8.0] ## A big wave falls before most of it can strike.
const WAVE_ATK_OVER := [0, 100]
const WAVE_PAY := [2.1, 3.2] ## Rising from the first of WAVE_PAY_OVER's stages to the second, as laps get shorter.
const WAVE_PAY_OVER := [50, 100]
const BOSS_TIME := 30.0 ## Seconds to beat a boss.
## A boss's health and blows against enemy_hp and enemy_atk, going over BOSS_OVER's stages: early bosses are over quickly,
## late ones are a long test of damage against the clock, with blows soft enough to last that long.
const BOSS_HP := [6.0, 100.0]
const BOSS_ATK := [1.8, 0.95]
const BOSS_OVER := [90, 240]
const BOSS_LAYERS := [2, 10] ## A boss's health bar is this many layers deep, rising over the first BOSS_LAYERS_OVER stages.
const BOSS_LAYERS_OVER := [0, 240]
const BOSS_THROW := [12.0, 64.0] ## How far a boss's special throws him back, in art px: a push at first, about two steps later.
const BOSS_THROW_OVER := [10, 110]
const BOSS_GOLD_MULT := 4.7 ## Keeps a boss worth what it was before enemy gold went up for the slower spawns.
const OFFLINE_CAP_HOURS := 8.0


## Enemy HP grows fast per stage early on and settles to a slower rate later, so
## early power spikes don't run away and late-game upgrades still move you forward.
## ln(growth per stage) = LATE + (EARLY - LATE) * e^(-stage / FALLOFF)
const ENEMY_HP_RATE_EARLY := 0.315
const ENEMY_HP_RATE_LATE := 0.107
const ENEMY_HP_RATE_FALLOFF := 42.0
const ENEMY_ATK_EXPONENT := 0.72 ## Enemy ATK grows like HP^this.
const ENEMY_GOLD_GROWTH := 1.09


## ln(HP / base HP) at `stage`: the integral of the per-stage growth rate.
static func enemy_hp_log(stage: int) -> float:
	var d := ENEMY_HP_RATE_EARLY - ENEMY_HP_RATE_LATE
	var falloff := float(ENEMY_HP_RATE_FALLOFF) # float math even if the constant is typed as an int
	return ENEMY_HP_RATE_LATE * stage + d * falloff * (1.0 - exp(-float(stage) / falloff))


static func enemy_hp(stage: int) -> float:
	return 20.0 * exp(enemy_hp_log(stage))


static func enemy_atk(stage: int) -> float:
	return 3.4 * exp(enemy_hp_log(stage) * ENEMY_ATK_EXPONENT)


static func enemy_gold(stage: int) -> float:
	return 3.4 * pow(ENEMY_GOLD_GROWTH, stage)


static func wave_size(stage: int) -> int:
	if stage >= WAVE_LATE:
		return WAVE_ROUND[(stage - WAVE_LATE) / WAVE_HOLD % WAVE_ROUND.size()]
	var size := 1
	for step in WAVE_SIZES:
		if stage >= step[0]:
			size = step[1]
	return size


static func wave_hp(stage: int) -> float:
	return enemy_hp(stage) * _rising(WAVE_HP, WAVE_HP_OVER, stage)


static func wave_atk(stage: int) -> float:
	return enemy_atk(stage) * _rising(WAVE_ATK, WAVE_ATK_OVER, stage)


static func boss_hp(stage: int) -> float:
	return enemy_hp(stage) * _rising(BOSS_HP, BOSS_OVER, stage)


static func boss_atk(stage: int) -> float:
	return enemy_atk(stage) * _rising(BOSS_ATK, BOSS_OVER, stage)


static func boss_layers(stage: int) -> int:
	return roundi(_rising(BOSS_LAYERS, BOSS_LAYERS_OVER, stage))


static func boss_throw(stage: int) -> float:
	return roundf(_rising(BOSS_THROW, BOSS_THROW_OVER, stage))


static func wave_pay(stage: int) -> float:
	return _rising(WAVE_PAY, WAVE_PAY_OVER, stage)


## From the first of `values` to the second between the two `stages`.
static func _rising(values: Array, stages: Array, stage: int) -> float:
	return lerpf(values[0], values[1], clampf(inverse_lerp(stages[0], stages[1], stage), 0.0, 1.0))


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
