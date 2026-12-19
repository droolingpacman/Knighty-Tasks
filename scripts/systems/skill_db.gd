class_name SkillDB
extends RefCounted
## Every skill: what it does, its grade and cooldown. Skills auto-cast in battle
## when they're equipped in a slot and off cooldown. Owning a skill also gives a
## small permanent ATK bonus ("owned effect"), like gear.
##
## Kinds, and when each casts (Combat._cast_skills). Skills reach any enemy on
## screen, not only one in sword reach:
##   strike  - `hits` hits of `power`% ATK (can crit) on the toughest enemy on
##             screen. Held until an enemy a plain blow won't kill, a boss or the
##             Trial rival comes, so it isn't spent on what the sword kills anyway.
##   aoe     - one hit of `power`% ATK on every enemy on screen. Casts when 2+
##             enemies are on screen, or a boss or the rival.
##   heal    - restores `power`% of max HP when HP is under Combat.HEAL_BELOW;
##             with HP above that and a tough enemy coming, it gives a shield
##             instead (`effect`).
##   buff    - +`power`% to `stat` for `duration` seconds. Held for a boss, the
##             rival or an enemy a plain blow won't kill.
##
## `effect` is the skill's second effect (Combat applies it):
##   bleed / burn  - each enemy hit takes `pct`% of that hit again over `time` s
##   knockback     - pushes the target back `dist` art px and resets its blow
##   lifesteal     - heals `pct`% of the damage the cast dealt
##   armor_break   - the target takes +`pct`% damage from everything for `time` s
##   chain         - each hit goes to the next enemy on screen in turn
##   execute       - hits on a target under `below`% HP deal ×`mult`
##   shield        - absorbs damage worth `pct`% of max HP for `time` s
##   stun          - every enemy on screen stops (no walking, no blows) for `time` s
##   cleave_through- while the buff lasts, swings also hit the next enemy for `pct`%
##   crit_heal     - while the buff lasts, each crit heals `pct`% of max HP
##   hp_cost       - casting costs `pct`% of current HP

const SKILLS := {
	# Rusted
	"cleave": {"name": "Cleave", "grade": 0, "kind": "aoe", "power": 220.0, "cooldown": 7.0, "fx": "slash",
		"effect": {"kind": "bleed", "pct": 50.0, "time": 3.0},
		"desc": "Sweeps every enemy for %s ATK. They bleed for half that again over 3s."},
	"lunge": {"name": "Lunge", "grade": 0, "kind": "strike", "power": 380.0, "hits": 1, "cooldown": 8.0, "fx": "slash",
		"effect": {"kind": "knockback", "dist": 24.0},
		"desc": "A driving thrust for %s ATK that knocks the enemy back."},
	# Iron
	"second_wind": {"name": "Second Wind", "grade": 1, "kind": "heal", "power": 25.0, "cooldown": 14.0, "fx": "aura",
		"effect": {"kind": "shield", "pct": 12.0, "time": 6.0},
		"desc": "Restores %s of max HP when hurt. Unhurt, a shield blocks 12%% of max HP for 6s."},
	"whirlwind": {"name": "Whirlwind", "grade": 1, "kind": "strike", "power": 160.0, "hits": 4, "cooldown": 10.0, "fx": "slash",
		"effect": {"kind": "lifesteal", "pct": 10.0},
		"desc": "Four spinning cuts, %s ATK each. Heals 10%% of the damage dealt."},
	# Steel
	"battle_cry": {"name": "Battle Cry", "grade": 2, "kind": "buff", "stat": "atk", "power": 40.0, "duration": 8.0,
		"cooldown": 20.0, "fx": "aura", "effect": {"kind": "stun", "time": 1.0},
		"desc": "+%s ATK for 8s. The roar stuns every enemy on screen for 1s."},
	"rend": {"name": "Rend", "grade": 2, "kind": "strike", "power": 900.0, "hits": 1, "cooldown": 12.0, "fx": "burst",
		"effect": {"kind": "armor_break", "pct": 25.0, "time": 5.0},
		"desc": "Tears through armor for %s ATK. The enemy takes +25%% damage for 5s."},
	# Moonsteel
	"moon_flurry": {"name": "Moonlit Flurry", "grade": 3, "kind": "strike", "power": 260.0, "hits": 7, "cooldown": 14.0, "fx": "slash",
		"effect": {"kind": "chain"},
		"desc": "Seven moonlit cuts, %s ATK each, leaping from enemy to enemy."},
	"frenzy": {"name": "Frenzy", "grade": 3, "kind": "buff", "stat": "atk_speed", "power": 50.0, "duration": 10.0,
		"cooldown": 24.0, "fx": "aura", "effect": {"kind": "cleave_through", "pct": 50.0},
		"desc": "+%s attack speed for 10s. Swings also hit the next enemy for 50%%."},
	# Ashen
	"ember_wave": {"name": "Ember Wave", "grade": 4, "kind": "aoe", "power": 1600.0, "cooldown": 15.0, "fx": "burst",
		"effect": {"kind": "burn", "pct": 30.0, "time": 4.0},
		"desc": "A wave of embers hits every enemy for %s ATK and burns them for 30%% more over 4s."},
	"bloodrite": {"name": "Bloodrite", "grade": 4, "kind": "buff", "stat": "crit_rate", "power": 30.0, "duration": 9.0,
		"cooldown": 26.0, "fx": "aura", "effect": {"kind": "crit_heal", "pct": 2.0},
		"desc": "+%s crit chance for 9s. Each crit heals 2%% of max HP."},
	# Abyssal
	"void_rend": {"name": "Void Rend", "grade": 5, "kind": "strike", "power": 3200.0, "hits": 2, "cooldown": 22.0, "fx": "burst",
		"effect": {"kind": "execute", "below": 30.0, "mult": 2.0},
		"desc": "Splits the void twice, %s ATK each. Double damage on enemies under 30%% HP."},
	"abyssal_pact": {"name": "Abyssal Pact", "grade": 5, "kind": "buff", "stat": "atk", "power": 150.0, "duration": 12.0,
		"cooldown": 34.0, "fx": "aura", "effect": {"kind": "hp_cost", "pct": 10.0},
		"desc": "+%s ATK for 12s, paid with 10%% of current HP."},
}

const MAX_LEVEL := 30
const MAX_GRADE := 5 ## Highest skill grade (Abyssal). Gear goes higher; skills don't (yet).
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
	var per := BUFF_PER_LEVEL if s["kind"] == "buff" else POWER_PER_LEVEL
	return s["power"] * (1.0 + per * maxi(level - 1, 0))


static func owned_atk_pct(id: String, level: int) -> float:
	return OWNED_ATK_PER_LEVEL[SKILLS[id]["grade"]] * level


## Copies needed to go from `level` to `level + 1`.
static func level_cost(level: int) -> int:
	return 1 + level / 2


static func description(id: String, level: int) -> String:
	return SKILLS[id]["desc"] % ("%d%%" % roundi(power(id, level)))


## When the skill casts, in a line for the details pop-up.
static func cast_rule(id: String) -> String:
	match SKILLS[id]["kind"]:
		"strike": return "Casts on a boss, the rival or an enemy one blow won't kill."
		"aoe": return "Casts when 2 or more enemies are on screen, or a boss."
		"heal": return "Heals when HP is under 60%; shields when a tough enemy comes."
		_: return "Casts on a boss, the rival or an enemy one blow won't kill."


static func effect(id: String) -> Dictionary:
	return SKILLS[id].get("effect", {})


static func grade_color(id: String) -> Color:
	return Color(Balance.GRADE_COLORS[SKILLS[id]["grade"]])
