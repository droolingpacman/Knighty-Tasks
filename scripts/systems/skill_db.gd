class_name SkillDB
extends RefCounted
## Every skill: what it does, its grade and cooldown. Skills auto-cast in battle
## when they're equipped in a slot and off cooldown. Owning a skill also gives a
## small permanent ATK bonus ("owned effect"), like gear.
##
## Kinds:
##   strike  - `hits` hits on the nearest enemy, each `power`% of ATK (can crit)
##   aoe     - one hit of `power`% ATK on every enemy on screen
##   heal    - restores `power`% of max HP
##   buff    - +`power`% to `stat` for `duration` seconds

const SKILLS := {
	# Rusted
	"cleave": {"name": "Cleave", "grade": 0, "kind": "aoe", "power": 220.0, "cooldown": 7.0, "fx": "slash",
		"desc": "Sweeps every enemy for %s ATK."},
	"lunge": {"name": "Lunge", "grade": 0, "kind": "strike", "power": 380.0, "hits": 1, "cooldown": 8.0, "fx": "slash",
		"desc": "A driving thrust for %s ATK."},
	# Iron
	"second_wind": {"name": "Second Wind", "grade": 1, "kind": "heal", "power": 25.0, "cooldown": 14.0, "fx": "aura",
		"desc": "Restores %s of max HP."},
	"whirlwind": {"name": "Whirlwind", "grade": 1, "kind": "strike", "power": 160.0, "hits": 4, "cooldown": 10.0, "fx": "slash",
		"desc": "Four spinning cuts, %s ATK each."},
	# Steel
	"battle_cry": {"name": "Battle Cry", "grade": 2, "kind": "buff", "stat": "atk", "power": 40.0, "duration": 8.0,
		"cooldown": 20.0, "fx": "aura", "desc": "+%s ATK for 8s."},
	"rend": {"name": "Rend", "grade": 2, "kind": "strike", "power": 900.0, "hits": 1, "cooldown": 12.0, "fx": "burst",
		"desc": "Tears through armor for %s ATK."},
	# Moonsteel
	"moon_flurry": {"name": "Moonlit Flurry", "grade": 3, "kind": "strike", "power": 260.0, "hits": 7, "cooldown": 14.0, "fx": "slash",
		"desc": "Seven moonlit cuts, %s ATK each."},
	"frenzy": {"name": "Frenzy", "grade": 3, "kind": "buff", "stat": "atk_speed", "power": 50.0, "duration": 10.0,
		"cooldown": 24.0, "fx": "aura", "desc": "+%s attack speed for 10s."},
	# Ashen
	"ember_wave": {"name": "Ember Wave", "grade": 4, "kind": "aoe", "power": 1600.0, "cooldown": 15.0, "fx": "burst",
		"desc": "A wave of embers hits every enemy for %s ATK."},
	"bloodrite": {"name": "Bloodrite", "grade": 4, "kind": "buff", "stat": "crit_rate", "power": 30.0, "duration": 9.0,
		"cooldown": 26.0, "fx": "aura", "desc": "+%s crit chance for 9s."},
	# Abyssal
	"void_rend": {"name": "Void Rend", "grade": 5, "kind": "strike", "power": 3200.0, "hits": 2, "cooldown": 22.0, "fx": "burst",
		"desc": "Splits the void twice, %s ATK each."},
	"abyssal_pact": {"name": "Abyssal Pact", "grade": 5, "kind": "buff", "stat": "atk", "power": 120.0, "duration": 12.0,
		"cooldown": 34.0, "fx": "aura", "desc": "+%s ATK for 12s."},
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


static func grade_color(id: String) -> Color:
	return Color(Balance.GRADE_COLORS[SKILLS[id]["grade"]])
