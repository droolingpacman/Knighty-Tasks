extends TestCase
## A boss's or Trial monster's special: the wind-up, breaking it, being thrown by it, and the layers of its health.


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## A combat with no crits, ATK 100 and `hp`, with `id` equipped (ready now).
func _combat(id := "", hp := 1e6) -> Combat:
	var st := Stats.compute(PlayerState.new())
	st.merge({"atk": 100.0, "hp": hp, "crit_rate": 0.0, "skill_dmg": 1.0, "regen": 0.0, "skills": []}, true)
	var c := Combat.new(st)
	if id != "":
		c.skills = [{"id": id, "level": 1, "cd": 0.0}]
	return c


## A boss at sword reach whose special lands in `left` seconds.
func _boss(c: Combat, left: float, stage := 200) -> Dictionary:
	var e := c._make_enemy("rot_stag", 1e7, 10.0, 0.0, true)
	e.merge({"x": Combat.ATTACK_RANGE, "blows": Combat.SPECIAL_EVERY - 1, "attack_cd": left,
		"layers": Balance.boss_layers(stage), "throw": Balance.boss_throw(stage)}, true)
	c.enemies.assign([e])
	c.boss_active = true
	c.boss_timer = 1e6
	return e


func _tap() -> PlayerState:
	var s := PlayerState.new()
	s.settings["auto_skills"] = false
	return s


## Steps `seconds` at 60 a second: every event.
func _run(c: Combat, seconds: float, s := _tap()) -> Array:
	var out := []
	var rng := _rng()
	for i in roundi(seconds * 60.0):
		out.append_array(c.step(1.0 / 60.0, s, rng))
	return out


func _of(events: Array, type: String) -> Array:
	return events.filter(func(e): return e["type"] == type)


func test_a_special_winds_up_for_all_to_see_and_the_average_holds() -> void:
	var c := _combat()
	var boss := _boss(c, Combat.SPECIAL_WINDUP + 0.1)
	assert_false(c.winding(boss))
	boss["attack_cd"] = Combat.SPECIAL_WINDUP - 0.01
	assert_true(c.winding(boss))
	boss["x"] = Combat.ATTACK_RANGE + 5.0
	assert_false(c.winding(boss), "(he's out of its reach)")
	boss["blows"] = 0
	boss["x"] = Combat.ATTACK_RANGE
	assert_false(c.winding(boss), "(an ordinary blow)")
	var sum := 0.0
	for i in Combat.SPECIAL_EVERY:
		boss["blows"] = i
		sum += Combat._blow_interval(boss)
	assert_near(sum / Combat.SPECIAL_EVERY, Combat.BOSS_ATTACK_INTERVAL, 0.001)
	assert_true(Combat.SPECIAL_GAP >= Combat.SPECIAL_WINDUP, "(the whole wind-up fits before the blow)")


func test_a_big_hit_in_time_breaks_the_special() -> void:
	for id in ["whirlwind", "rend", "moon_flurry", "ember_wave", "heartfire", "void_rend"]:
		var c := _combat(id)
		var boss := _boss(c, 1.15)
		assert_true(c.request_cast(id), id)
		var events := _run(c, 1.1)
		assert_eq(_of(events, "break").size(), 1, id)
		assert_eq(_of(events, "hero_hit").size(), 0, id)
		assert_false(Combat.is_special(boss), id + " (the special is lost)")
		assert_true(boss["stun"] > 0.0 and boss["stagger"] > 0.0, id)


func test_other_hits_do_not_break_it() -> void:
	for id in ["cleave", "lunge", "thrown_dagger", "breakthrough", "cinder_step"]:
		var c := _combat(id)
		var boss := _boss(c, 1.0)
		c.request_cast(id)
		assert_eq(_of(_run(c, 0.8), "break").size(), 0, id)
		assert_true(Combat.is_special(boss), id)
	var early := _combat("whirlwind")
	_boss(early, Combat.SPECIAL_WINDUP + 0.15)
	early.request_cast("whirlwind")
	assert_eq(_of(_run(early, 0.1), "break").size(), 0, "(before the wind-up)")


func test_shoulder_bash_and_riposte_break_it() -> void:
	var c := _combat("shoulder_bash")
	_boss(c, 1.0)
	c.request_cast("shoulder_bash")
	assert_eq(_of(_run(c, 0.1), "break").size(), 1)
	c = _combat("riposte")
	var boss := _boss(c, 0.1)
	var events := _run(c, 0.2)
	assert_eq(_of(events, "break").size(), 1)
	assert_eq(_of(events, "thrown").size(), 0, "(a parry keeps him on his feet)")
	assert_eq(int(boss["blows"]), Combat.SPECIAL_EVERY, "(only that one blow is spent)")


func test_a_staggering_boss_takes_more_and_does_nothing() -> void:
	var c := _combat()
	var boss := _boss(c, 0.5)
	c._break(boss, [])
	var hp: float = boss["hp"]
	c._damage(boss, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - boss["hp"], 100.0 * (1.0 + Combat.STAGGER_VULN), 0.01)
	assert_eq(_of(_run(c, Combat.STAGGER_TIME + 0.05), "hero_hit").size(), 0)
	hp = boss["hp"]
	c._damage(boss, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - boss["hp"], 100.0, 0.01, "(worn off)")


func test_a_special_that_lands_throws_him_back_and_he_runs_in_again() -> void:
	var c := _combat()
	var boss := _boss(c, 0.05)
	c.distance = 500.0
	var events := _run(c, 0.06)
	assert_eq(_of(events, "thrown").size(), 1)
	assert_near(boss["x"], Combat.ATTACK_RANGE + Balance.boss_throw(200), 2.0)
	assert_near(c.distance, 500.0 - Balance.boss_throw(200), 0.1)
	assert_true(c.swing.is_empty(), "(his swing is lost)")
	var back := 0.0
	while boss["x"] > Combat.ATTACK_RANGE and back < 3.0:
		assert_eq(_of(_run(c, 1.0 / 60.0), "hero_hit").size(), 0)
		back += 1.0 / 60.0
	assert_true(back > 0.3 and back < 0.7, "about half a second, not %.2f" % back)


func test_only_specials_throw_and_early_bosses_only_push() -> void:
	var c := _combat()
	var boss := _boss(c, 0.05)
	boss["blows"] = 0
	assert_eq(_of(_run(c, 0.1), "thrown").size(), 0)
	assert_true(Balance.boss_throw(0) < Combat.SPACING / 2.0)
	assert_near(Balance.boss_throw(200), Combat.SPACING * 2.0, Combat.SPACING * 0.2)


func test_a_charge_closes_the_gap_at_once() -> void:
	var c := _combat("lunge")
	var boss := _boss(c, 0.01)
	_run(c, 0.03)
	assert_true(boss["x"] > 60.0)
	c.request_cast("lunge")
	assert_eq(_of(_run(c, 0.05), "dash").size(), 0, "(not in the air)")
	assert_eq(_of(_run(c, Combat.THROW_TIME), "dash").size(), 1, "(the tap waited)")


func test_layers_rise_through_the_year() -> void:
	assert_eq(Balance.boss_layers(0), 2)
	assert_eq(Balance.boss_layers(400), 10)
	var c := _combat()
	var boss := _boss(c, 1.0, 120)
	assert_eq(boss["layers"], 6)
	assert_near(BossBar.layers_left(boss), 6.0, 0.001)
	boss["hp"] = boss["max_hp"] * 0.4
	assert_near(BossBar.layers_left(boss), 2.4, 0.001)
	for layer in range(2, 11):
		assert_true(BossBar.color_of(layer) != BossBar.color_of(layer - 1), "(a layer stands out from the one under it)")


func test_a_trial_monster_has_them_too() -> void:
	var s := PlayerState.new()
	var c := _combat()
	c.request_sparring(9)
	for i in 300:
		c.step(1.0 / 60.0, s, _rng())
		if c.trial_active:
			break
	var monster := c.enemies[0]
	assert_true(monster["trial"])
	assert_eq(monster["layers"], Balance.boss_layers(Promotion.required_stage(9)))
	assert_true(monster["throw"] > 0.0)


func test_the_details_say_which_skills_break_specials() -> void:
	for id in SkillDB.SKILLS:
		assert_eq(SkillDB.break_text(id) != "", SkillDB.breaks(id), id)
	assert_true(SkillDB.breaks("riposte") and SkillDB.breaks("shoulder_bash") and SkillDB.breaks("rend"))
	assert_false(SkillDB.breaks("cinder_step") or SkillDB.breaks("lunge") or SkillDB.breaks("battle_cry"))


func test_boss_health_climbs_and_their_blows_soften() -> void:
	var health := func(stage: int) -> float: return Balance.boss_hp(stage) / Balance.enemy_hp(stage)
	var blows := func(stage: int) -> float: return Balance.boss_atk(stage) / Balance.enemy_atk(stage)
	assert_near(health.call(0), 6.0, 0.001)
	assert_near(health.call(80), 6.0, 0.001, "(calm at first)")
	assert_true(health.call(165) > 45.0 and health.call(165) < 60.0, "(midway up)")
	assert_near(health.call(240), 100.0, 0.001)
	assert_near(health.call(500), 100.0, 0.001, "(and no further)")
	for stage in range(1, 300):
		assert_true(health.call(stage) >= health.call(stage - 1) - 0.001)
		assert_true(blows.call(stage) <= blows.call(stage - 1) + 0.001)
		assert_true(Balance.boss_hp(stage) > Balance.boss_hp(stage - 1), "stage %d is tougher than the last" % stage)
		assert_true(Balance.boss_atk(stage) > Balance.boss_atk(stage - 1), "stage %d hits harder than the last" % stage)


func test_a_trial_is_more_than_its_stages_boss() -> void:
	for rank in range(1, Promotion.RANKS.size()):
		var monster := Promotion.trial_enemy(rank)
		var stage := Promotion.required_stage(rank)
		assert_near(monster["hp"] / Balance.boss_hp(stage), Promotion.TRIAL_HP_MULT, 0.001)
		assert_near(monster["atk"] / Balance.boss_atk(stage), Promotion.TRIAL_ATK_MULT, 0.001)
