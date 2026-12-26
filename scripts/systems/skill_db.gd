class_name SkillDB
extends RefCounted
## Every skill: what it does, its grade and cooldown. Skills auto-cast in battle
## when they're equipped in a slot and off cooldown. Owning a skill also gives a
## small permanent ATK bonus ("owned effect"), like gear.
##
## `reach` is how far a skill hits, in steps: 1 is sword reach and each step more
## is one enemy's space further (Combat.reach_px), up to SCREEN_REACH, the whole
## screen (the default). A skill only sees the enemies within its reach.
##
## Kinds, and when each casts (Combat._cast_skills):
##   strike  - `hits` hits of `power`% ATK (can crit) on the toughest enemy on
##             screen. Held until an enemy a plain blow won't kill, a boss or the
##             Trial monster comes, so it isn't spent on what the sword kills anyway.
##             With `aim` "nearest" it goes for the nearest enemy in reach instead,
##             and also casts on a weak one still out of sword reach.
##             With `dash` the knight covers the ground to his target and stays there.
##             With `timing` "blow" it waits for a tough enemy about to strike (a boss's or Trial
##             monster's special), but no longer than Combat.BLOW_WAIT. With "buff" it waits
##             for a buff that raises it and is nearly ready, no longer than Combat.BUFF_WAIT.
##             With `windup` he raises his weapon first, and the blow lands that many seconds later.
##             With `beat` too he stands still meanwhile, makes one draw, and that many seconds after it
##             the hits open one by one, going round the enemies in reach.
##             With "lead" it goes in just before another big hit or beside a buff, no later than Combat.LEAD_WAIT.
##   aoe     - `hits` hits (1 by default) of `power`% ATK on every enemy in reach. Casts
##             when 2+ enemies are in reach, or a boss or Trial monster.
##             With `rolls` it's a wave that runs along the road (Combat.WAVE_SPEED) and hits each enemy as it
##             gets there. With `timing` "buff" it waits as a strike does, but only for a boss or Trial monster.
##             With `pulls` it's a sun that hangs over the road that many seconds: it drags every ordinary enemy in reach
##             together in front of him and holds them there, then falls on them all. A boss or Trial monster only takes the hit.
##   heal    - restores `power`% of max HP when HP is under Combat.HEAL_BELOW.
##   buff    - +`power`% to `stat` for `duration` seconds. Held for a boss, the
##             Trial monster or an enemy a plain blow won't kill, then cast before anything else.
##             The stat "swing" makes only plain swings harder; `speed` adds that much % attack speed.
##             With `wounded` it grows from `power` at full HP to that much at none, by his HP at the cast,
##             and with `timing` "wound" it waits for him to be hurt, no longer than Combat.WOUND_WAIT.
##             With "price" it goes first, holds up to Combat.PRICE_WAIT for a big hit, and never casts under
##             Combat.PRICE_ABOVE of his HP.
##   support - charges every other equipped skill: takes `power`% of its full
##             cooldown off what's left. Held for a fight, until most of that would be used
##             (Combat.CHARGE_USED), but no longer than Combat.CHARGE_WAIT.
##   passive - no cast: works by its `trigger`:
##               swing_n - every `every`th swing adds a hit of `power`% ATK on
##                         its target, or a stack
##                         of its "tempo" effect and no hit
##               parry   - turns `blocks`% of an enemy's blow aside and strikes it back for
##                         `power`% ATK, at most once per `cooldown` s. Saved for the special
##                         attack of a boss or Trial monster
##               guard   - each blow he takes makes him take `power`% less damage, up
##                         to `max` times; fades like `stacks` below
##               heat    - every `every` seconds of fighting add +`power`% ATK, up to `max` times;
##                         fades like `stacks` below
##               moon    - each skill he casts fills a moon, full after `every`. The next big hit
##                         (big_hit) deals +`power`% and empties it. It doesn't fade
##   innate  - takes no slot: owning it gives +`power`% skill damage (Stats).
##
## `effect` is the skill's second effect (Combat applies it):
##   bleed / burn  - each enemy hit takes `pct`% of that hit again over `time` s
##   knockback     - pushes the target back `dist` art px and resets its blow
##   ramp          - each hit of the cast is `pct`% harder than the one before
##   recover       - heals the cast's amount again over `time` s
##   armor_break   - the target takes +`pct`% damage from everything for `time` s
##   finisher      - the cast's last hit deals ×`mult`, on the toughest it can reach
##   collapse      - the hit leaves a tear in the target that closes `time` s later for ×`mult` the hit, and ×`low` that
##                   on a target under `below`% HP. If the enemy falls first, it closes on the nearest within a step
##   hunger        - each enemy caught beyond the first adds +`pct`% to the hit; a boss or Trial monster counts as `boss`
##   stun          - its target stops for `time` s, no walking and no blows, and loses the blow it
##                   was about to land
##   flinch        - every enemy in reach loses the blow it was about to land and starts it over
##   follow_up     - (parry passives) his next swing hits +`pct`% harder
##   tempo         - (swing_n passives) each one adds +`pct`% attack speed, up to `max` times;
##                   with all of them, swings hit +`power`% harder. Fades like `stacks`
##   cleave_through- while the buff lasts, swings also hit the next enemy for `pct`%
##   crit_heal     - while the buff lasts, each crit heals `pct`% of max HP
##   hp_cost       - casting costs `pct`% of current HP
##   white_hot     - (heat passives) with all their heat, his swings burn for `pct`% of the hit over `time` s
##   ember         - leaves an ember in the target that takes in `pct`% of the damage it takes for `time` s,
##                   then bursts for as much; if the enemy falls first, on those within a step of it
##   opener        - hits +`pct`% harder on an enemy still out of sword reach
##   stacks        - (swing_n passives) each time it lands adds +`pct`% ATK, up to
##                   `max` times; they fade once he stops fighting (Combat.STACK_HOLD)
## Other passives, support and innate skills have no second effect.

const SKILLS := {
	# Rusted
	"cleave": {"name": "Cleave", "grade": 0, "kind": "aoe", "reach": 2, "power": 150.0, "cooldown": 7.0,
		"effect": {"kind": "bleed", "pct": 50.0, "time": 3.0}},
	"lunge": {"name": "Lunge", "grade": 0, "kind": "strike", "reach": 5, "aim": "nearest", "dash": true,
		"power": 240.0, "hits": 1, "cooldown": 5.0, "effect": {"kind": "knockback", "dist": 24.0}},
	"heavy_blow": {"name": "Heavy Blow", "grade": 0, "kind": "passive", "trigger": "swing_n", "every": 5, "reach": 1,
		"power": 160.0, "cooldown": 0.0, "effect": {"kind": "stacks", "pct": 4.0, "max": 8}},
	"thrown_dagger": {"name": "Thrown Dagger", "grade": 0, "kind": "strike", "reach": 5, "aim": "nearest",
		"power": 125.0, "hits": 1, "cooldown": 3.0, "effect": {"kind": "opener", "pct": 50.0}},
	# Iron
	"second_wind": {"name": "Second Wind", "grade": 1, "kind": "heal", "power": 15.0, "cooldown": 14.0,
		"effect": {"kind": "recover", "time": 5.0}},
	"whirlwind": {"name": "Whirlwind", "grade": 1, "kind": "aoe", "reach": 2, "power": 90.0, "hits": 4, "cooldown": 10.0,
		"effect": {"kind": "ramp", "pct": 15.0}},
	"vigil": {"name": "Vigil", "grade": 1, "kind": "passive", "trigger": "guard", "power": 2.0, "max": 10,
		"cooldown": 0.0},
	"shoulder_bash": {"name": "Shoulder Bash", "grade": 1, "kind": "strike", "reach": 1, "aim": "nearest", "timing": "blow",
		"power": 600.0, "hits": 1, "cooldown": 9.0, "effect": {"kind": "stun", "time": 1.5}},
	# Steel
	"battle_cry": {"name": "Battle Cry", "grade": 2, "kind": "buff", "reach": 3, "stat": "atk", "power": 60.0,
		"duration": 10.0, "cooldown": 20.0, "effect": {"kind": "flinch"}},
	"rend": {"name": "Rend", "grade": 2, "kind": "strike", "reach": 2, "timing": "buff", "windup": 0.4,
		"power": 800.0, "hits": 1, "cooldown": 12.0, "effect": {"kind": "armor_break", "pct": 40.0, "time": 4.0}},
	"riposte": {"name": "Riposte", "grade": 2, "kind": "passive", "trigger": "parry", "reach": 1, "blocks": 50.0,
		"power": 280.0, "cooldown": 3.0, "effect": {"kind": "follow_up", "pct": 50.0}},
	"battle_tempo": {"name": "Battle Tempo", "grade": 2, "kind": "passive", "trigger": "swing_n", "every": 5, "reach": 1,
		"power": 60.0, "cooldown": 0.0, "effect": {"kind": "tempo", "pct": 5.0, "max": 6}},
	"breakthrough": {"name": "Breakthrough", "grade": 2, "kind": "aoe", "reach": 3, "rush": 420.0,
		"power": 260.0, "cooldown": 5.0, "effect": {"kind": "breach", "cut": 0.5, "most": 2.5}},
	# Moonsteel
	"moon_flurry": {"name": "Moonlit Flurry", "grade": 3, "kind": "strike", "reach": 3, "timing": "buff", "windup": 0.5,
		"beat": 0.3, "power": 250.0, "hits": 7, "cooldown": 14.0, "effect": {"kind": "finisher", "mult": 3.0}},
	"frenzy": {"name": "Frenzy", "grade": 3, "kind": "buff", "reach": 2, "stat": "swing", "power": 160.0, "speed": 30.0, "run": 50.0,
		"duration": 8.0, "cooldown": 20.0, "effect": {"kind": "cleave_through", "pct": 50.0}},
	"moonwell": {"name": "Moonwell", "grade": 3, "kind": "support", "timing": "charge", "power": 30.0, "cooldown": 20.0},
	"full_moon": {"name": "Full Moon", "grade": 3, "kind": "passive", "trigger": "moon", "every": 4, "power": 100.0,
		"cooldown": 0.0},
	# Ashen
	"ember_wave": {"name": "Ember Wave", "grade": 4, "kind": "aoe", "reach": 4, "rolls": true, "timing": "buff",
		"power": 1600.0, "cooldown": 15.0,
		"effect": {"kind": "burn", "pct": 30.0, "time": 4.0}},
	"bloodrite": {"name": "Bloodrite", "grade": 4, "kind": "buff", "reach": 3, "stat": "crit_rate", "timing": "wound",
		"power": 45.0, "wounded": 80.0, "duration": 12.0, "cooldown": 24.0, "effect": {"kind": "crit_heal", "pct": 2.0}},
	"cinderbrand": {"name": "Cinderbrand", "grade": 4, "kind": "passive", "trigger": "heat", "every": 5.0, "max": 6,
		"power": 8.0, "cooldown": 0.0, "effect": {"kind": "white_hot", "pct": 40.0, "time": 2.0}},
	"heartfire": {"name": "Heartfire", "grade": 4, "kind": "strike", "reach": 1, "timing": "lead", "windup": 0.4,
		"power": 2600.0, "hits": 1, "cooldown": 16.0, "effect": {"kind": "ember", "pct": 25.0, "time": 5.0}},
	"cinder_step": {"name": "Cinder Step", "grade": 4, "kind": "aoe", "reach": LINE_REACH, "rush": 600.0,
		"power": 1500.0, "cooldown": 14.0, "effect": {"kind": "cinders", "pct": 40.0, "each": 10.0}},
	# Abyssal
	"void_rend": {"name": "Void Rend", "grade": 5, "kind": "strike", "reach": 3, "timing": "buff", "windup": 0.6,
		"power": 2200.0, "hits": 1, "cooldown": 22.0,
		"effect": {"kind": "collapse", "time": 1.0, "mult": 2.0, "below": 30.0, "low": 2.0}},
	"abyssal_pact": {"name": "Abyssal Pact", "grade": 5, "kind": "buff", "reach": 3, "stat": "atk", "timing": "price",
		"power": 150.0, "duration": 12.0, "cooldown": 34.0, "effect": {"kind": "hp_cost", "pct": 35.0}},
	"black_sun": {"name": "Black Sun", "grade": 5, "kind": "aoe", "reach": 5, "timing": "buff", "pulls": 2.0,
		"power": 4000.0, "cooldown": 24.0, "effect": {"kind": "hunger", "pct": 25.0, "boss": 5}},
	"void_heart": {"name": "Void Heart", "grade": 5, "kind": "innate", "power": 30.0, "cooldown": 0.0},
}

const SCREEN_REACH := 5 ## The reach, in steps, that covers the screen.
const LINE_REACH := 18 ## The reach that covers the longest wave (Balance.WAVE_ROUND), on screen or not.
const MAX_LEVEL := 30
const MAX_GRADE := 5 ## Highest skill grade (Abyssal). Gear goes higher; skills don't (yet).
const BIG_COOLDOWN := 10.0 ## A damage skill with a cooldown this long is a big hit.
const POWER_PER_LEVEL := 0.10 ## Damage/heal +10% of base per level above 1.
const BUFF_PER_LEVEL := 0.04 ## Buffs +4% of base per level above 1.
const OWNED_ATK_PER_LEVEL := [0.5, 1.0, 2.0, 4.0, 8.0, 16.0] ## Owned effect: ATK % per skill level, by grade.


static func ids_by_grade() -> Array:
	var ids := SKILLS.keys()
	ids.sort_custom(func(a, b): return SKILLS[a]["grade"] < SKILLS[b]["grade"] \
		or (SKILLS[a]["grade"] == SKILLS[b]["grade"] and a < b))
	return ids


static func ids_of_grade(grade: int) -> Array:
	return SKILLS.keys().filter(func(id): return SKILLS[id]["grade"] == grade)


static func info(id: String) -> Dictionary:
	return SKILLS[id]


## The skill's main number at `level`: % ATK per hit, % HP healed, or % buff.
static func power(id: String, level: int) -> float:
	var s: Dictionary = SKILLS[id]
	var per := BUFF_PER_LEVEL if grows_slowly(id) else POWER_PER_LEVEL
	return s["power"] * (1.0 + per * maxi(level - 1, 0))


## A buff's strength when he casts it with `hp` (0 to 1) of his HP left: Bloodrite's grows as he's hurt.
static func buff_power(id: String, level: int, hp: float) -> float:
	var s: Dictionary = SKILLS[id]
	var p := power(id, level)
	return lerpf(p * s["wounded"] / s["power"], p, clampf(hp, 0.0, 1.0)) if s.has("wounded") else p


## Buffs, support, innate skills, Vigil, Cinderbrand and Full Moon grow +4% a level, not +10%: they multiply
## everything else.
static func grows_slowly(id: String) -> bool:
	var s: Dictionary = SKILLS[id]
	return s["kind"] in ["buff", "support", "innate"] or s.get("trigger", "") in ["guard", "heat", "moon"]


## How far the skill hits, in steps.
static func reach(id: String) -> int:
	return SKILLS[id].get("reach", SCREEN_REACH)


## True for skills that hit enemies or shout at them, so that their reach matters.
static func hits(id: String) -> bool:
	return SKILLS[id]["kind"] in ["strike", "aoe"] or SKILLS[id].get("trigger", "") in ["swing_n", "parry"] \
		or effect(id).get("kind", "") == "flinch"


## Its reach as the player reads it.
static func reach_text(id: String) -> String:
	var steps := reach(id)
	return "sword" if steps == 1 else "whole line" if steps >= LINE_REACH else "whole screen" if steps >= SCREEN_REACH else "%d steps" % steps


## True for a damage skill he casts, slow enough to be worth saving something for.
static func big_hit(id: String) -> bool:
	return deals(id) and SKILLS[id]["cooldown"] >= BIG_COOLDOWN and not charges(id)


## True for a skill that breaks the special attack a boss or Trial monster is winding up: the big hits, a stun and a parry.
static func breaks(id: String) -> bool:
	return big_hit(id) or effect(id).get("kind", "") == "stun" or SKILLS[id].get("trigger", "") == "parry"


## True for the skills that carry him forward (Lunge, Breakthrough, Cinder Step). They see the whole screen, and go off
## the moment they're ready, on whatever is ahead.
static func charges(id: String) -> bool:
	return SKILLS[id].has("rush") or SKILLS[id].get("dash", false)


## How far away, in steps, the skill sees an enemy to cast at: its reach, but for a charge the whole screen.
static func sees(id: String) -> int:
	return SCREEN_REACH if charges(id) else reach(id)


## True for the skills he casts to deal damage.
static func deals(id: String) -> bool:
	return SKILLS[id]["kind"] in ["strike", "aoe"]


## True for skills that fight from a slot (everything but innate skills).
static func slotted(id: String) -> bool:
	return SKILLS[id]["kind"] != "innate"


## --- Balance ------------------------------------------------------------------
## Each grade's damage budget: % ATK a second (at Lv 1) that a single-target
## strike should deal, growing GRADE_STEP a grade. value() rates every damage
## skill on the same scale; test_skill_casting.gd keeps each within BUDGET_RANGE
## of its budget and each grade a clear step above the last. /skill-table prints it.

const BUDGET_BASE := 48.0
const GRADE_STEP := 1.5
const BUDGET_RANGE := [0.8, 1.25]
const AOE_SHARE := 0.6 ## An area hit is worth this much of a strike per enemy: it wins from 2 enemies up.
const KIT_SKILLS := 2.0 ## A typical kit: swings (100% ATK a second) plus this many skills on the grade's budget.
const BUFF_REACH := {"atk": 1.0, "crit_rate": 1.5, "atk_speed": 0.4} ## Share of the kit +100% of the stat adds (crits ~2.5x; speed only speeds swings and procs).
const STRUCK_RATE := 1.0 / 1.3 ## Blows a second a fighting knight takes (ENEMY_ATTACK_INTERVAL).
const SWINGS_PER_SECOND := 1.0 ## The swing rate value() assumes.
const TEMPO_SHARE := 0.9 ## Share of the time a "tempo" passive is full, measured on roads whose enemies take 3+ blows (it lasts between packs and runs).
const HEAT_SHARE := 0.8 ## Average share of its heat a "heat" passive has, on the same roads.
const WOUND_SHARE := 0.7 ## The HP he usually has left when a buff that grows with his wounds is cast.
const EMBER_FOCUS := 1.5 ## An ember goes in just before the big hits, so it takes in this many times the average damage.
const STACK_FIGHT := 30.0 ## Seconds of fighting a stacking passive's worth is averaged over.


## Average ATK (as a fraction) a stacking passive adds over a fight, at `rate` swings a second.
static func stack_bonus(id: String, rate: float) -> float:
	var eff := effect(id)
	if eff.get("kind", "") != "stacks":
		return 0.0
	var gap: float = SKILLS[id]["every"] / maxf(rate, 0.01)
	var total := 0.0
	for i in int(eff["max"]):
		total += maxf(STACK_FIGHT - gap * (i + 1), 0.0) # how long the i-th stack is up
	return total / STACK_FIGHT * eff["pct"] / 100.0


## Average ATK (as a fraction) a "heat" passive adds at `level`, 0 for other skills.
static func heat_bonus(id: String, level: int) -> float:
	return power(id, level) * SKILLS[id]["max"] / 100.0 * HEAT_SHARE if SKILLS[id].get("trigger", "") == "heat" else 0.0


## Average burn (% of a swing's damage a second) of a "white_hot" passive. Swings keep it going without adding up.
static func heat_burn(id: String) -> float:
	var eff := effect(id)
	return eff["pct"] / eff["time"] * HEAT_SHARE if eff.get("kind", "") == "white_hot" else 0.0


## Average share an ember adds to the damage its enemy takes, cast every `cd` seconds.
static func ember_share(id: String, cd: float) -> float:
	var eff := effect(id)
	return eff["pct"] / 100.0 * minf(eff["time"] / cd, 1.0) * EMBER_FOCUS if eff.get("kind", "") == "ember" else 0.0


## Average attack speed (as a fraction) a "tempo" passive adds, 0 for other skills.
static func tempo_speed(id: String) -> float:
	var eff := effect(id)
	return eff["pct"] * eff["max"] / 100.0 * TEMPO_SHARE if eff.get("kind", "") == "tempo" else 0.0


## What a cast's hits on one enemy add up to, in hits of its `power`.
static func hit_total(id: String) -> float:
	var total := 0.0
	var eff := effect(id)
	if eff.get("kind", "") == "collapse":
		total += eff["mult"] * (1.0 + (eff["low"] - 1.0) * Stats.EXECUTE_SHARE)
	for i in int(SKILLS[id].get("hits", 1)):
		total += ramp(id, i)
	return total


## How much harder than the first the cast's `i`-th hit is (from 0).
static func ramp(id: String, i: int) -> float:
	var eff := effect(id)
	if eff.get("kind", "") == "finisher":
		return eff["mult"] if i == int(SKILLS[id]["hits"]) - 1 else 1.0
	return pow(1.0 + eff["pct"] / 100.0, i) if eff.get("kind", "") == "ramp" else 1.0


static func budget(grade: int) -> float:
	return BUDGET_BASE * pow(GRADE_STEP, grade)


## % ATK a second a typical kit of `grade` deals: what buffs and armor break multiply.
static func kit(grade: int) -> float:
	return 100.0 + KIT_SKILLS * budget(grade)


## A damage skill's worth in single-target % ATK a second at `level`, area skills
## and buffs scaled to match (AOE_SHARE, kit, BUFF_REACH). 0 for skills that don't deal
## damage (heals, support, Vigil, innate).
static func value(id: String, level := 1) -> float:
	var s: Dictionary = SKILLS[id]
	var p := power(id, level)
	var eff := effect(id)
	var extra := 1.0
	match eff.get("kind", ""):
		"bleed", "burn": extra += eff["pct"] / 100.0
		"hunger": extra += eff["pct"] / 100.0 # two enemies caught
		"opener": extra += eff["pct"] / 100.0 * Stats.OPENER_SHARE
		"cinders": extra += eff["pct"] / 100.0 * (1.0 + eff["each"] / 100.0 * 2.0) # two enemies hit
	match s["kind"]:
		"strike":
			var v: float = p * hit_total(id) * extra / s["cooldown"]
			if eff.get("kind") == "armor_break":
				v += eff["pct"] / 100.0 * minf(eff["time"] / s["cooldown"], 1.0) * kit(s["grade"])
			return v + ember_share(id, s["cooldown"]) * kit(s["grade"])
		"aoe":
			return p * hit_total(id) * extra / (s["cooldown"] - eff.get("cut", 0.0)) / AOE_SHARE # Breakthrough fells one enemy a cast
		"buff":
			if s["stat"] == "swing": # harder, faster swings, and half of each on a second enemy
				var swings: float = (100.0 + p) * (1.0 + s["speed"] / 100.0) * SWINGS_PER_SECOND
				return s["duration"] / s["cooldown"] * (swings * (1.0 + eff["pct"] / 100.0 * AOE_SHARE) - 100.0 * SWINGS_PER_SECOND)
			var v: float = buff_power(id, level, WOUND_SHARE) / 100.0 * s["duration"] / s["cooldown"] * kit(s["grade"]) * BUFF_REACH[s["stat"]]
			return v
		"passive":
			match s["trigger"]:
				"swing_n" when eff.get("kind", "") == "tempo":
					return p * TEMPO_SHARE * SWINGS_PER_SECOND + tempo_speed(id) * BUFF_REACH["atk_speed"] * kit(s["grade"])
				"swing_n":
					var v: float = p * SWINGS_PER_SECOND / s["every"]
					v += stack_bonus(id, SWINGS_PER_SECOND) * kit(s["grade"])
					return v
				"heat":
					return heat_bonus(id, level) * kit(s["grade"]) + heat_burn(id) * SWINGS_PER_SECOND
				"moon": # a kit casts every 3s or so: a full moon every 12s, for a strike with a cooldown as long
					return p / 100.0 * budget(s["grade"])
				"parry":
					return (p + eff["pct"]) * minf(STRUCK_RATE, 1.0 / s["cooldown"])
	return 0.0


static func owned_atk_pct(id: String, level: int) -> float:
	return OWNED_ATK_PER_LEVEL[SKILLS[id]["grade"]] * level


## Copies needed to go from `level` to `level + 1`.
static func level_cost(level: int) -> int:
	return 1 + level / 2


## When the skill casts, in a line for the details pop-up.
static func cast_rule(id: String) -> String:
	if charges(id):
		return "Casts as soon as it's ready, at the next enemy ahead, and carries him across the empty road to it."
	if SKILLS[id].get("timing", "") == "blow":
		return "Casts on a tough enemy just before it strikes, saved for a boss's special attack."
	if SKILLS[id].get("timing", "") == "price":
		return "Casts on a boss, a Trial monster or an enemy one blow won't kill, never under %d%% HP. Waits up to %ds for a big hit that's almost ready, and goes before other buffs." % [Combat.PRICE_ABOVE * 100.0, Combat.PRICE_WAIT]
	if effect(id).get("kind", "") == "collapse":
		return "Casts on a boss, a Trial monster or an enemy one blow won't kill. Waits up to %ds for a buff to ATK or crit chance, a full moon or an armor break that's almost ready." % Combat.BUFF_WAIT
	if SKILLS[id].get("timing", "") == "buff" and SKILLS[id]["kind"] == "aoe":
		return "Casts when 2 or more enemies are in its reach. On a boss or Trial monster it waits up to %ds for a buff to ATK or crit chance, or a full moon, that's almost ready." % Combat.BUFF_WAIT
	if SKILLS[id].get("timing", "") == "lead":
		return "Casts on a boss, a Trial monster or an enemy one blow won't kill. Waits up to %ds for a buff or another big hit that's almost ready, and goes in just before it." % Combat.LEAD_WAIT
	if SKILLS[id].get("timing", "") == "wound":
		return "Casts on a boss, a Trial monster or an enemy one blow won't kill. Waits until he's under %d%% HP, but no longer than %ds." % [Combat.WOUND_BELOW * 100.0, Combat.WOUND_WAIT]
	if SKILLS[id].get("timing", "") == "buff":
		return "Casts on a boss, a Trial monster or an enemy one blow won't kill. Waits up to %ds for a buff to ATK or crit chance, or a full moon, that's almost ready." % Combat.BUFF_WAIT
	if SKILLS[id].get("timing", "") == "charge":
		return "Casts in a fight when little of it would be wasted, such as after big hits. Waits no longer than %ds." % Combat.CHARGE_WAIT
	if SKILLS[id].get("trigger", "") == "moon":
		return "Passive: always active while equipped. A big hit is a damage skill with a cooldown of %ds or more, except charges. With none equipped, any damage skill counts." % BIG_COOLDOWN
	if SKILLS[id].get("trigger", "") == "parry":
		return "Passive: always active while equipped. Against a boss or Trial monster it's saved for the special attack."
	if SKILLS[id].get("aim", "") == "nearest":
		return "Casts on an enemy still out of sword reach, or one that a single blow won't kill."
	match SKILLS[id]["kind"]:
		"passive": return "Passive: always active while equipped."
		"innate": return "Always active once you own it. It doesn't need a slot."
		"strike": return "Casts on a boss, a Trial monster or an enemy one blow won't kill."
		"aoe": return "Casts when 2 or more enemies are in its reach, or a boss."
		"heal": return "Casts when HP is under 60%."
		_: return "Casts on a boss, a Trial monster or an enemy one blow won't kill."


## What it does to a boss's special attack, for the details pop-up, or "".
static func break_text(id: String) -> String:
	return "Breaks a boss's special attack while it winds up, and leaves it staggering." if breaks(id) else ""


## The skill's numbers at `level`, in a line for the details pop-up.
static func numbers(id: String, level: int) -> String:
	var s: Dictionary = SKILLS[id]
	var p := _pct(power(id, level))
	match s["kind"]:
		"strike" when effect(id).get("kind", "") == "collapse":
			return "%s ATK on the toughest enemy, then %s after %ds" % [p, _pct(power(id, level) * effect(id)["mult"]), effect(id)["time"]]
		"strike" when s.has("beat"):
			return "%s ATK × %d hits, shared among the enemies in reach" % [p, s["hits"]]
		"strike":
			return "%s ATK × %d %s on the %s enemy" % [p, s["hits"], "hit" if s["hits"] == 1 else "hits",
				s.get("aim", "toughest")]
		"aoe" when s.has("pulls"):
			return "Pulls every enemy on screen together, holds them for %ds, then hits them all for %s ATK" % [s["pulls"], p]
		"aoe" when s.get("rolls", false):
			return "A wave down the road: %s ATK on every enemy it reaches" % p
		"aoe" when s.has("rush"):
			return "Charges %s: %s ATK on each enemy. He stops at the first one that survives, but the hit still reaches the rest" % [
				"through the whole line" if reach(id) >= LINE_REACH else "into the next %d enemies" % reach(id), p]
		"aoe": return "%s ATK%s on every enemy %s" % [p, " × %d hits" % s["hits"] if s.get("hits", 1) > 1 else "", "on screen" if reach(id) >= SCREEN_REACH else "in reach"]
		"heal": return "Heals %s of max HP" % p
		"buff" when s["stat"] == "swing":
			return "Swings hit %s harder and %s faster, and he runs %s faster, for %ds" % [p, _pct(s["speed"]), _pct(s["run"]), s["duration"]]
		"buff" when s.has("wounded"):
			return "+%s %s for %ds, up to +%s the lower his HP" % [p, STAT_NAMES[s["stat"]], s["duration"], _pct(buff_power(id, level, 0.0))]
		"buff": return "+%s %s for %ds" % [p, STAT_NAMES[s["stat"]], s["duration"]]
		"support": return "Takes %s of the full cooldown off every other skill" % p
		"innate": return "+%s skill damage" % p
		"passive":
			match s["trigger"]:
				"swing_n" when effect(id).get("kind", "") == "tempo":
					return "At full tempo, swings hit %s harder" % p
				"swing_n":
					return "%s ATK every %s swing" % [p, _ordinal(s["every"])]
				"parry": return "Parries a blow: takes %s less damage and strikes back for %s ATK" % [_pct(s["blocks"]), p]
				"heat": return "Every %ds of fighting: +%s ATK, up to %d times" % [s["every"], p, s["max"]]
				"moon": return "After every %d skills cast, his next big hit deals +%s damage" % [s["every"], p]
				"guard": return "Takes %s less damage for each blow taken, up to %d times" % [p, s["max"]]
	return ""


## The second effect in a line ("" for skills without one).
static func effect_text(id: String) -> String:
	var e := effect(id)
	match e.get("kind", ""):
		"bleed": return "Bleed: %s of each hit again over %ds" % [_pct(e["pct"]), e["time"]]
		"burn": return "Burn: %s of each hit again over %ds" % [_pct(e["pct"]), e["time"]]
		"knockback": return "Knockback: pushes the enemy back and delays its next blow"
		"ramp": return "Gathering speed: each hit is %s harder than the last" % _pct(e["pct"])
		"recover": return "Recovery: heals the same amount again over %ds" % e["time"]
		"armor_break": return "Armor break: the enemy takes +%s damage for %ds" % [_pct(e["pct"]), e["time"]]
		"finisher": return "Finisher: the last hit is ×%s, on the toughest enemy" % _num(e["mult"])
		"collapse": return "Execute: the second hit does ×%s damage to an enemy under %s HP" % [_num(e["low"]), _pct(e["below"])]
		"hunger": return "Hunger: +%s damage for each enemy beyond the first. A boss counts as %d, and is hit but not held" % [_pct(e["pct"]), e["boss"]]
		"stun":
			return "Stun: interrupts the enemy's blow and stops it for %ss" % _num(e["time"])
		"flinch": return "Flinch: interrupts the blows of enemies in reach"
		"follow_up": return "Opening: his next swing hits %s harder" % _pct(e["pct"])
		"tempo": return "Tempo: every %s swing adds +%s attack speed, up to %d times, until the fighting stops" % [
			_ordinal(SKILLS[id]["every"]), _pct(e["pct"]), e["max"]]
		"cleave_through": return "Cleave: swings also hit the next enemy for %s" % _pct(e["pct"])
		"crit_heal": return "Crit heal: each crit heals %s of max HP" % _pct(e["pct"])
		"white_hot": return "White-hot: at full heat, his swings burn for %s of the hit over %ds" % [_pct(e["pct"]), e["time"]]
		"ember": return "Ember: takes in %s of all damage to the enemy for %ds, then bursts. If the enemy falls first, it burns those beside it" % [_pct(e["pct"]), e["time"]]
		"opener": return "First strike: +%s damage on an enemy still out of sword reach" % _pct(e["pct"])
		"stacks": return "Momentum: each of these hits adds +%s ATK, up to %d times, until the fighting stops" % [_pct(e["pct"]), e["max"]]
		"breach": return "Breach: each enemy it fells takes %ss off its cooldown, up to %ss" % [_num(e["cut"]), _num(e["most"])]
		"cinders": return "Cinders: a burst where he stops, for %s of the hit and %s more for each enemy hit" % [_pct(e["pct"]), _pct(e["each"])]
		"hp_cost": return "Price: costs %s of his current HP" % _pct(e["pct"])
	return ""


const STAT_NAMES := {"atk": "ATK", "atk_speed": "attack speed", "crit_rate": "crit chance"}


static func _pct(v: float) -> String:
	return ("%.1f%%" % v) if v < 10.0 and fmod(v, 1.0) != 0.0 else "%d%%" % roundi(v)


static func _num(v: float) -> String:
	return ("%.1f" % v) if fmod(v, 1.0) != 0.0 else "%d" % roundi(v)


static func _ordinal(n: int) -> String:
	return "%d%s" % [n, {1: "st", 2: "nd", 3: "rd"}.get(n, "th")]


## True for skills that cast (and can be tapped in battle): not passives or innate skills.
static func casts(id: String) -> bool:
	return not SKILLS[id]["kind"] in ["passive", "innate"]


static func effect(id: String) -> Dictionary:
	return SKILLS[id].get("effect", {})


static func grade_color(id: String) -> Color:
	return Color(Balance.GRADE_COLORS[SKILLS[id]["grade"]])
