extends TestCase
## The Forms (Forms): picking them, and what each does in a fight.


func _state(rank := 9) -> PlayerState:
	var s := PlayerState.new_game()
	s.rank = rank
	s.settings["auto_skills"] = false
	for path in ["sharpen", "focus", "iron_hide", "rhythm"]:
		s.techniques[path] = 20 # 80 levels: every row is open
	return s


## A combat with no crits, ATK 100 and 1M HP, fighting with `form` and with `id` equipped (ready now).
func _combat(form := "", id := "") -> Combat:
	var st := Stats.compute(PlayerState.new())
	st.merge({"atk": 100.0, "hp": 1e6, "crit_rate": 0.0, "skill_dmg": 1.0, "regen": 0.0, "skills": [], "forms": [form] if form else []}, true)
	var c := Combat.new(st)
	if id != "":
		c.skills = [{"id": id, "level": 1, "cd": 0.0}]
	return c


func _foe(c: Combat, x := Combat.ATTACK_RANGE, boss := false, hp := 1e7) -> Dictionary:
	var e := c._make_enemy("rot_stag", hp, 0.0, 0.0, boss)
	e.merge({"x": x, "attack_cd": 1e6}, true)
	c.enemies.append(e)
	if boss:
		c.boss_active = true
		c.boss_timer = 1e6
	return e


func _run(c: Combat, seconds: float, s := _state()) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in roundi(seconds * 60.0):
		out.append_array(c.step(1.0 / 60.0, s, rng))
	return out


func _hits(events: Array, form := "") -> Array:
	return events.filter(func(e): return e["type"] == "hit" and e.get("form", "") == form)


# --- Picking ---------------------------------------------------------------------

func test_one_of_each_row_for_each_set() -> void:
	var s := _state()
	assert_true(Forms.to_pick(s))
	assert_true(Forms.pick(s, "kindled"))
	assert_true(Forms.pick(s, "follow_through"), "changed for free")
	assert_true(Forms.pick(s, "echo", true))
	assert_eq(Forms.active(s), ["follow_through"])
	assert_eq(Forms.active(s, true), ["echo"], "the Bosses set has its own")
	for id in ["reaper", "breaker", "last_stand"]:
		Forms.pick(s, id)
	assert_false(Forms.to_pick(s))
	assert_true(Forms.to_pick(s, true))


func test_a_row_that_is_not_open_gives_none() -> void:
	var s := _state(3)
	assert_false(Forms.pick(s, "echo"))
	s.forms = {"echo": 1, "kindled": 1}
	assert_eq(Forms.active(s), ["kindled"])
	assert_eq(PlayerState.from_dict({"rank": 9}).forms, {}, "an older save has none yet")


func test_each_row_has_three_and_every_text_is_whole() -> void:
	for row in Techniques.ROWS.size():
		assert_eq(Forms.ids_in_row(row).map(func(id): return Forms.LIST[id]["path"]), Techniques.PATHS.keys())
	for id in Forms.LIST:
		assert_false(Forms.text(id).contains("%d") or Forms.text(id).contains("%s"), id)
	assert_eq(Forms.text("flowing_blade"), "Every swing that lands takes 0.04 seconds off all his cooldowns.")
	assert_true(Forms.text("breaker").contains("50% more"))


func test_the_fight_takes_the_set_it_needs() -> void:
	var s := _state()
	Forms.pick(s, "follow_through")
	Forms.pick(s, "kindled", true)
	var c := Combat.new(Stats.compute(s))
	assert_eq(c.forms, ["follow_through"])
	c._use_set(true)
	assert_eq(c.forms, ["kindled"])
	assert_eq(Stats.against_boss(Stats.compute(s))["forms"], ["kindled"])


# --- What each does --------------------------------------------------------------

func test_follow_through_carries_the_rest_of_a_blow() -> void:
	var c := _combat("follow_through")
	_foe(c, Combat.ATTACK_RANGE, false, 30.0)
	var next := _foe(c, Combat.ATTACK_RANGE + Combat.SPACING)
	var carried := _hits(_run(c, 1.2), "follow_through")
	assert_eq(carried.size(), 1)
	assert_eq(carried[0]["enemy"], next["id"])
	assert_near(carried[0]["dmg"], 70.0, 0.01, "100 less the 30 it had")


func test_kindled_while_he_is_healthy() -> void:
	var c := _combat("kindled")
	assert_near(c._skill_dmg("lunge"), 1.0 + Forms.pct("kindled"), 0.0001)
	c.hero_hp = c.stats["hp"] * (Forms.pct("kindled", 1) - 0.01)
	assert_near(c._skill_dmg("lunge"), 1.0, 0.0001)


func test_long_stride() -> void:
	assert_near(_combat("long_stride").run_speed(), Combat.RUN_SPEED * (1.0 + Forms.pct("long_stride")), 0.001)


func test_flowing_blade_takes_time_off_cooldowns() -> void:
	var left := []
	for form in ["", "flowing_blade"]:
		var c := _combat(form, "rend")
		c.skills[0]["cd"] = 100.0
		_foe(c)
		_run(c, 5.0)
		assert_true(c.swings_landed >= 3)
		left.append(c.skills[0]["cd"] + (Forms.n("flowing_blade") * c.swings_landed if form else 0.0))
	assert_near(left[0], left[1], 0.001)


func test_echo_strikes_a_second_time() -> void:
	var c := _combat("echo", "rend")
	_foe(c)
	var casts := int(Forms.n("echo"))
	for i in casts:
		assert_true(c.request_cast("rend"))
		var events := _run(c, 1.5)
		var echoes := _hits(events, "echo")
		if i < casts - 1:
			assert_eq(echoes.size(), 0, "cast %d" % (i + 1))
		else:
			var first: Array = _hits(events).filter(func(e): return e["skill"] and not e.has("dot"))
			assert_eq(echoes.size(), first.size())
			assert_near(echoes[0]["dmg"], first[0]["dmg"] * Forms.pct("echo", 1), 0.01)
		c.skills[0]["cd"] = 0.0


func test_reaper_heals_for_a_felled_enemy_and_a_broken_special() -> void:
	var c := _combat("reaper")
	c.hero_hp = 1000.0
	var events: Array[Dictionary] = []
	c._damage(_foe(c, Combat.ATTACK_RANGE, false, 5.0), 10.0, false, false, _state(), events)
	assert_near(c.hero_hp, 1000.0 + 1e6 * Forms.pct("reaper"), 0.1)
	c._break(_foe(c, Combat.ATTACK_RANGE, true), events)
	assert_near(c.hero_hp, 1000.0 + 2e6 * Forms.pct("reaper"), 0.1)


func test_open_wounds_add_up_to_the_most() -> void:
	var c := _combat("open_wounds")
	var e := _foe(c)
	var events: Array[Dictionary] = []
	for i in 9:
		c._damage(e, 1.0, true, false, _state(), events)
	assert_near(c._exposed(e), 1.0 + Forms.pct("open_wounds") * Forms.n("open_wounds", 1), 0.0001)


func test_slow_burn_and_chain_casting_go_by_big_hits() -> void:
	var big: String = SkillDB.SKILLS.keys().filter(func(id): return SkillDB.big_hit(id))[0]
	var slow := _combat("slow_burn")
	assert_near(slow._skill_dmg(big), 1.0 + Forms.pct("slow_burn"), 0.0001)
	assert_near(slow._skill_dmg("lunge"), 1.0, 0.0001)
	assert_near(slow._cooldown(big), SkillDB.info(big)["cooldown"] * (1.0 + Forms.pct("slow_burn", 1)), 0.001)
	var chain := _combat("chain_casting")
	var events: Array[Dictionary] = []
	var cds := []
	for id in [big, "lunge", "lunge"]:
		var sk := {"id": id, "level": 1, "cd": 0.0}
		chain._start_cooldown(sk, events)
		cds.append(sk["cd"] / SkillDB.info(id)["cooldown"])
	assert_near(cds[0], 1.0, 0.0001)
	assert_near(cds[1], 1.0 / (1.0 + Forms.pct("chain_casting")), 0.0001)
	assert_near(cds[2], 1.0, 0.0001, "only the next one")


func test_breaker_staggers_longer_and_finds_more_in_chests() -> void:
	var c := _combat("breaker")
	var e := _foe(c, Combat.ATTACK_RANGE, true)
	var events: Array[Dictionary] = []
	c._break(e, events)
	assert_near(e["stagger"], Combat.STAGGER_TIME * 2.0, 0.001)
	assert_near(Combat.chest_waves(c.stats), Balance.CHEST_WAVES * 1.5, 0.001)
	var s := _state()
	var before := s.gold
	c._open_chest(c._make_enemy("chest", 1.0, 0.0, 0.0, false), s, events)
	assert_near(s.gold - before, Balance.enemy_gold(s.stage) * Balance.wave_pay(s.stage) * Balance.CHEST_WAVES * 1.5 * c.stats["gold_find"], 0.01)


func test_killing_blow_fells_the_weak_and_hurts_a_low_boss() -> void:
	var c := _combat("killing_blow")
	var events: Array[Dictionary] = []
	var weak := _foe(c, Combat.ATTACK_RANGE, false, 100.0)
	c._damage(weak, 69.0, false, false, _state(), events)
	assert_true(c.enemies.has(weak))
	c._damage(weak, 2.0, false, false, _state(), events)
	assert_false(c.enemies.has(weak), "under 30% it falls")
	var boss := _foe(c, Combat.ATTACK_RANGE, true, 100.0)
	assert_near(c._exposed(boss), 1.0, 0.0001)
	boss["hp"] = 29.0
	assert_near(c._exposed(boss), 1.0 + Forms.pct("killing_blow"), 0.0001)
	c._damage(boss, 1.0, false, false, _state(), events)
	assert_true(c.enemies.has(boss), "a boss still has to be beaten")


func test_last_stand_once_a_fight() -> void:
	var c := _combat("last_stand")
	var e := _foe(c, Combat.ATTACK_RANGE, true)
	e.merge({"atk": 1e9, "attack_cd": 0.1}, true)
	var events := _run(c, 0.5)
	assert_true(events.any(func(ev): return ev["type"] == "form" and ev["id"] == "last_stand"))
	assert_near(c.hero_hp, c.stats["hp"] * Forms.pct("last_stand"), 1.0)
	assert_near(c._eff_atk(), 100.0 * (1.0 + Forms.pct("last_stand", 1)), 0.01)
	events = _run(c, 6.0)
	assert_true(events.any(func(ev): return ev["type"] == "hero_died"), "the next one fells him")


## Every Form is worth something to one of the two sets, as the page and the auto-pick see it.
func test_every_form_is_worth_something() -> void:
	var s := _state(15)
	s.stage = 260
	for id in SkillDB.SKILLS:
		SkillBook.add_skill(s, id)
	SkillBook.equip_best(s)
	SkillBook.equip_best(s, true)
	var st := Stats.compute(s)
	var boss := Stats.against_boss(st)
	var worth := func(forms: Array) -> Array:
		var a := st.merged({"forms": forms}, true)
		var b := boss.merged({"forms": forms}, true)
		return [Combat.farm_rate(a, 60), Stats.estimated_dps(b), Stats.lasts(b, st["hp"] / 20.0, 100.0)]
	var none: Array = worth.call([])
	for id in Forms.LIST:
		var with: Array = worth.call([id])
		assert_true(range(3).any(func(i): return with[i] > none[i] * 1.01), "%s: %s against %s" % [id, with, none])
