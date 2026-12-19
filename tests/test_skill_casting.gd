extends TestCase
## When each kind of skill casts (Combat._cast_skills) and what each second effect does.


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## A combat with no crits, ATK 100 and HP 1000, casting only `id` (ready now).
func _combat(id: String) -> Combat:
	var st := Stats.compute(PlayerState.new())
	st["atk"] = 100.0
	st["hp"] = 1000.0
	st["crit_rate"] = 0.0
	st["skill_dmg"] = 1.0
	st["skills"] = []
	var c := Combat.new(st)
	c.skills = [{"id": id, "level": 1, "cd": 0.0}]
	return c


## Puts an enemy with `hp` at `x` (art px from the knight) on the road.
func _enemy(c: Combat, hp: float, x: float, boss := false) -> Dictionary:
	var e := c._make_enemy("ghoul", hp, 10.0, 1.0, boss)
	e["x"] = x
	c.enemies.append(e)
	c.enemies.sort_custom(func(a, b): return a["x"] < b["x"])
	return e


func _cast(c: Combat) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	c._cast_skills(PlayerState.new(), _rng(), events)
	return events


func _casts(events: Array) -> int:
	return events.filter(func(e): return e["type"] == "skill").size()


# --- When skills cast ------------------------------------------------------------

func test_strike_waits_for_an_enemy_the_sword_wont_kill() -> void:
	var c := _combat("lunge")
	_enemy(c, 50.0, 60.0) # one plain blow (100) kills it
	assert_eq(_casts(_cast(c)), 0, "(held for something tougher)")
	assert_eq(c.skills[0]["cd"], 0.0, "(still ready)")
	var tough := _enemy(c, 5000.0, 120.0)
	assert_eq(_casts(_cast(c)), 1)
	assert_true(tough["hp"] < 5000.0, "(the tough one was hit)")


func test_strike_reaches_an_enemy_out_of_sword_reach() -> void:
	var c := _combat("rend")
	var e := _enemy(c, 5000.0, 150.0)
	assert_eq(_casts(_cast(c)), 1)
	assert_true(e["hp"] < 5000.0)


func test_skills_ignore_enemies_off_screen() -> void:
	var c := _combat("rend")
	_enemy(c, 5000.0, Combat.SKILL_RANGE + 10.0)
	assert_eq(_casts(_cast(c)), 0)


func test_strike_picks_the_toughest() -> void:
	var c := _combat("rend")
	var weak := _enemy(c, 2000.0, 40.0)
	var strong := _enemy(c, 8000.0, 80.0)
	_cast(c)
	assert_eq(weak["hp"], 2000.0)
	assert_true(strong["hp"] < 8000.0)


func test_area_skill_waits_for_two_enemies() -> void:
	var c := _combat("cleave")
	_enemy(c, 5000.0, 60.0)
	assert_eq(_casts(_cast(c)), 0, "(one enemy)")
	_enemy(c, 50.0, 100.0)
	assert_eq(_casts(_cast(c)), 1, "(two enemies)")


func test_area_skill_casts_on_a_lone_boss() -> void:
	var c := _combat("cleave")
	_enemy(c, 50000.0, 60.0, true)
	assert_eq(_casts(_cast(c)), 1)


func test_buff_held_until_a_tough_enemy() -> void:
	var c := _combat("battle_cry")
	_enemy(c, 50.0, 60.0)
	_enemy(c, 50.0, 100.0)
	assert_eq(_casts(_cast(c)), 0)
	_enemy(c, 5000.0, 140.0)
	assert_eq(_casts(_cast(c)), 1)
	assert_eq(c.buffs.size(), 1)


func test_heal_heals_when_hurt() -> void:
	var c := _combat("second_wind")
	c.hero_hp = 300.0
	_enemy(c, 50.0, 60.0)
	var events := _cast(c)
	assert_eq(_casts(events), 1)
	assert_near(c.hero_hp, 550.0, 0.01, "(+25% of max HP)")
	assert_eq(c.shield, 0.0)


func test_heal_shields_when_unhurt_and_a_tough_enemy_comes() -> void:
	var c := _combat("second_wind")
	_enemy(c, 50.0, 60.0)
	assert_eq(_casts(_cast(c)), 0, "(nothing to guard against)")
	_enemy(c, 5000.0, 120.0)
	var events := _cast(c)
	assert_eq(_casts(events), 1)
	assert_near(c.shield, 120.0, 0.01, "(12% of max HP)")
	assert_true(events.any(func(e): return e["type"] == "shield"))


func test_shield_absorbs_blows_and_fades() -> void:
	var c := _combat("second_wind")
	c.shield = 15.0
	c.shield_time = 6.0
	var e := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	e["attack_cd"] = 0.0
	var events: Array[Dictionary] = []
	c._enemy_attacks(0.01, e, PlayerState.new(), events)
	assert_eq(c.hero_hp, 1000.0, "(10 absorbed)")
	assert_near(c.shield, 5.0, 0.001)
	c._tick_statuses(7.0, PlayerState.new(), events)
	assert_eq(c.shield, 0.0, "(gone after its time)")


# --- Second effects --------------------------------------------------------------

func test_bleed_deals_half_the_hit_again_over_time() -> void:
	var c := _combat("cleave")
	var a := _enemy(c, 100000.0, 60.0)
	_enemy(c, 100000.0, 100.0)
	_cast(c)
	var after_hit: float = a["hp"]
	var hit: float = 100000.0 - after_hit
	var events: Array[Dictionary] = []
	for i in 120:
		c._tick_statuses(1.0 / 30.0, PlayerState.new(), events)
	assert_near(after_hit - a["hp"], hit * 0.5, 0.5)
	assert_true(events.any(func(ev): return ev["type"] == "hit" and ev.get("dot") == "bleed"))


func test_armor_break_raises_damage_taken() -> void:
	var c := _combat("rend")
	var e := _enemy(c, 100000.0, 60.0)
	_cast(c)
	var hp: float = e["hp"]
	c._damage(e, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - e["hp"], 125.0, 0.001)
	c._tick_statuses(6.0, PlayerState.new(), [])
	hp = e["hp"]
	c._damage(e, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - e["hp"], 100.0, 0.001, "(worn off)")


func test_lunge_knocks_back() -> void:
	var c := _combat("lunge")
	var e := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	_cast(c)
	assert_near(e["x"], Combat.ATTACK_RANGE + 24.0, 0.001)


func test_flurry_leaps_between_enemies() -> void:
	var c := _combat("moon_flurry")
	var a := _enemy(c, 100000.0, 40.0)
	var b := _enemy(c, 90000.0, 80.0)
	_cast(c)
	assert_true(a["hp"] < 100000.0 and b["hp"] < 90000.0)


func test_void_rend_executes_low_enemies() -> void:
	var c := _combat("void_rend")
	var fresh := _enemy(c, 1000000.0, 60.0)
	_cast(c)
	var fresh_dmg: float = 1000000.0 - fresh["hp"]
	var d := _combat("void_rend")
	var low := _enemy(d, 1000000.0, 60.0)
	low["hp"] = 200000.0 # under 30%
	_cast(d)
	assert_near(200000.0 - low["hp"], fresh_dmg * 2.0, 1.0)


func test_battle_cry_stuns() -> void:
	var c := _combat("battle_cry")
	var e := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	e["attack_cd"] = 0.0
	_cast(c)
	assert_near(e["stun"], 1.0, 0.001)
	var events: Array[Dictionary] = []
	c._enemy_attacks(0.1, e, PlayerState.new(), events)
	assert_eq(c.hero_hp, 1000.0, "(no blow while stunned)")
	assert_eq(Combat._walk(e), 0.0, "(no walking either)")


func test_frenzy_swings_cleave_the_next_enemy() -> void:
	var c := _combat("frenzy")
	var front := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	var behind := _enemy(c, 5000.0, Combat.ATTACK_RANGE + Combat.SPACING)
	_cast(c)
	c.swing = {"enemy": front["id"], "time": 0.0}
	c._hero_attacks(0.01, PlayerState.new(), _rng(), [])
	assert_true(front["hp"] < 5000.0)
	assert_near(5000.0 - behind["hp"], (5000.0 - front["hp"]) * 0.5, 0.01)


func test_bloodrite_crits_heal() -> void:
	var c := _combat("bloodrite")
	c.hero_hp = 500.0
	_enemy(c, 5000.0, 60.0)
	_cast(c)
	c._damage(c.enemies[0], 10.0, true, false, PlayerState.new(), [])
	assert_near(c.hero_hp, 520.0, 0.001, "(2% of max HP)")


func test_abyssal_pact_costs_hp() -> void:
	var c := _combat("abyssal_pact")
	_enemy(c, 5000.0, 60.0)
	_cast(c)
	assert_near(c.hero_hp, 900.0, 0.001)


func test_whirlwind_lifesteals() -> void:
	var c := _combat("whirlwind")
	c.hero_hp = 500.0
	var e := _enemy(c, 100000.0, 60.0)
	_cast(c)
	assert_near(c.hero_hp, 500.0 + (100000.0 - e["hp"]) * 0.1, 0.01)


# --- The table ---------------------------------------------------------------------

func test_every_skill_has_a_second_effect_and_a_description() -> void:
	for id in SkillDB.SKILLS:
		assert_false(SkillDB.effect(id).is_empty(), "(%s)" % id)
		for lvl in [1, SkillDB.MAX_LEVEL]:
			assert_true(SkillDB.description(id, lvl).length() > 10, "(%s)" % id)
		assert_true(SkillDB.cast_rule(id) != "")


func test_skills_cast_in_normal_play() -> void:
	# A hero at a stage where enemies take a few blows: every kind gets its moment.
	var s := PlayerState.new()
	s.stage = 6
	s.rank = 3
	for id in ["cleave", "rend", "battle_cry"]:
		SkillBook.add_skill(s, id)
		SkillBook.equip(s, SkillBook.active(s).size(), id)
	var c := Combat.new(Stats.compute(s))
	var rng := _rng()
	var cast := {}
	for i in 60 * 30:
		for e in c.step(1.0 / 30.0, s, rng):
			if e["type"] == "skill":
				cast[e["id"]] = true
	for id in ["cleave", "rend", "battle_cry"]:
		assert_true(cast.has(id), "(%s cast)" % id)
