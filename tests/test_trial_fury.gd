extends TestCase
## A Trial monster's entrance, its fury at half health and the twist each one has from Oathsworn on.

const RANK := {"regrow": 7, "heads": 8, "hide": 9, "triple": 10, "rise": 11, "storm": 12, "burn": 13, "tide": 14, "ward": 15,
	"drain": 16, "devour": 17}

var _state: PlayerState


## A Trial of `rank` at sword reach, its entrance over: he can't fall or kill, and casts nothing by himself.
func _duel(rank: int, furious := true) -> Combat:
	_state = PlayerState.new()
	_state.settings["auto_skills"] = false
	var st := Stats.compute(_state)
	st.merge({"atk": 1.0, "hp": 1e9, "crit_rate": 0.0, "regen": 0.0, "skills": []}, true)
	var c := Combat.new(st)
	c._spar_rank = rank
	c._spawn_trial(_state, [])
	c.skip_intro()
	var e := c.enemies[0]
	e.merge({"x": Combat.ATTACK_RANGE, "hp": 1e7, "max_hp": 1e7, "atk": 1000.0, "spar": false}, true)
	c.trial_timer = 1000.0
	if furious:
		c._damage(e, 6e6, false, false, _state, [])
		e.merge({"roar": 0.0, "x": Combat.ATTACK_RANGE}, true)
		c.thrown = 0.0
	return c


## Its special lands now: the events, those of the `after` seconds that follow included.
func _special(c: Combat, after := 0.0) -> Array:
	var e := c.enemies[0]
	e.merge({"blows": 1, "attack_cd": 0.001, "x": Combat.ATTACK_RANGE}, true)
	return _run(c, 0.02 + after)


func _run(c: Combat, seconds: float) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in ceili(seconds * 60.0):
		out.append_array(c.step(1.0 / 60.0, _state, rng))
	return out


func _of(events: Array, type: String) -> Array:
	return events.filter(func(e): return e["type"] == type)


func test_the_fight_waits_for_the_entrance() -> void:
	_state = PlayerState.new()
	var st := Stats.compute(_state)
	st["boss_skills"] = [{"id": "lunge", "level": 1}]
	var c := Combat.new(st)
	c._spar_rank = 5
	c._spawn_trial(_state, [])
	c.skills[0]["cd"] = 5.0
	var events := _run(c, Combat.INTRO_WALK + 0.1)
	assert_true(events.is_empty() and not c.running)
	assert_near(c.enemies[0]["x"], Combat.INTRO_X, 0.01, "(it has come in)")
	assert_true(c.roaring(c.enemies[0]))
	assert_near(c.trial_timer, Promotion.TRIAL_TIME, 0.001, "(the timer waits)")
	assert_near(c.skills[0]["cd"], 5.0, 0.001, "(and the cooldowns)")
	_run(c, Combat.INTRO_TIME - Combat.INTRO_WALK)
	assert_eq(c.intro, 0.0)
	assert_true(c.running or c.enemies[0]["x"] <= Combat.ATTACK_RANGE)


func test_a_tap_skips_the_entrance() -> void:
	_state = PlayerState.new()
	var c := Combat.new(Stats.compute(_state))
	c._spar_rank = 5
	c._spawn_trial(_state, [])
	_run(c, 0.3)
	c.skip_intro()
	assert_eq(c.intro, 0.0)
	assert_eq(c.enemies[0]["x"], Combat.INTRO_X)


func test_an_ordinary_boss_has_neither() -> void:
	_state = PlayerState.new()
	var c := Combat.new(Stats.compute(_state))
	c._spawn_boss(_state, [])
	assert_eq(c.intro, 0.0)
	var boss := c.enemies[0]
	c._damage(boss, boss["max_hp"] * 0.7, false, false, _state, [])
	assert_false(boss["fury"])


func test_at_half_health_it_roars_and_turns_furious() -> void:
	var c := _duel(1, false)
	var e := c.enemies[0]
	var events: Array[Dictionary] = []
	c._damage(e, 9e9, false, false, _state, events)
	assert_near(e["hp"], 5e6, 1.0, "(no blow takes it past half)")
	assert_eq(_of(events, "fury").size(), 1)
	assert_eq(_of(events, "thrown").size(), 1)
	assert_true(_of(events, "thrown")[0]["ground"] >= Combat.FURY_THROW)
	assert_true(c.roaring(e) and c.until_blow(e) == INF)
	assert_eq(_of(_run(c, Combat.ROAR_TIME - 0.05), "hero_hit").size(), 0, "(it only roars)")
	c._damage(e, 9e9, false, false, _state, events)
	assert_true(c.enemies.is_empty(), "(the second time it falls)")
	assert_eq(_of(events, "fury").size(), 1)


func test_fury_brings_specials_sooner_and_the_same_damage() -> void:
	var c := _duel(1)
	var e := c.enemies[0]
	var blows := 0.0
	var time := 0.0
	var specials := 0
	for i in 2:
		e["blows"] = i
		specials += int(Combat.is_special(e))
		blows += Combat._blow_mult(e)
		time += Combat._blow_interval(e)
	assert_eq(specials, 1)
	assert_near(blows / time, 1.0, 0.001)
	e["blows"] = 1
	assert_near(Combat._blow_interval(e), Combat.SPECIAL_GAP, 0.001, "(still time to see it coming)")


func test_twists_start_at_oathsworn_and_each_is_its_own() -> void:
	var seen := []
	for rank in range(1, Promotion.RANKS.size()):
		var has: bool = Promotion.TWISTS.has(Promotion.monster(rank))
		assert_eq(has, rank >= 7, Promotion.name_of(rank))
		if has:
			var info: Dictionary = Promotion.TWISTS[Promotion.monster(rank)]
			assert_false(info["kind"] in seen)
			seen.append(info["kind"])
			assert_eq(RANK[info["kind"]], rank)
			assert_eq(Combat.twist(_duel(rank).enemies[0]), info["kind"])
			assert_eq(Combat.twist(_duel(rank, false).enemies[0]), "", "(not before its fury)")


func test_a_broken_special_takes_the_twist_away_for_a_while() -> void:
	for kind in RANK:
		var c := _duel(RANK[kind])
		var e := c.enemies[0]
		c._break(e, [])
		assert_eq(Combat.twist(e), "", kind)
		_run(c, Combat.TWIST_LIFTED + 0.1)
		assert_eq(Combat.twist(e), kind, "(and it comes back)")


func test_regrow_heals_it_but_never_past_half() -> void:
	var c := _duel(RANK["regrow"])
	var e := c.enemies[0]
	e.merge({"hp": 3e6, "x": 500.0}, true)
	_run(c, 1.0)
	assert_near(e["hp"], 3.1e6, 3e3)
	e["hp"] = 4.99e6
	_run(c, 1.0)
	assert_true(e["hp"] <= 5e6)


func test_a_landed_special_regrows_a_head() -> void:
	var c := _duel(RANK["heads"])
	c.enemies[0]["hp"] = 3e6
	assert_eq(_of(_special(c), "twist").size(), 1)
	assert_near(c.enemies[0]["hp"], 3.5e6, 100.0)


func test_the_hide_softens_hits_until_a_special_is_broken() -> void:
	var c := _duel(RANK["hide"])
	var e := c.enemies[0]
	var hp: float = e["hp"]
	c._damage(e, 1000.0, false, false, _state, [])
	assert_near(hp - e["hp"], 700.0, 0.01)
	c._break(e, [])
	hp = e["hp"]
	c._damage(e, 1000.0, false, false, _state, [])
	assert_near(hp - e["hp"], 1000.0 * (1.0 + Combat.STAGGER_VULN), 0.01)


func test_the_chimeras_special_strikes_three_times() -> void:
	var c := _duel(RANK["triple"])
	var events := _special(c, Combat.ECHO_GAP * 2.0 + 0.05)
	var hits := _of(events, "hero_hit").filter(func(h): return h["special"])
	assert_eq(hits.size(), 3)
	assert_near(hits[2]["dmg"], hits[0]["dmg"] * 0.3, 0.01)
	assert_eq(_of(events, "thrown").size(), 1)
	assert_eq(events.find(_of(events, "thrown")[0]) > events.find(hits[2]), true, "(by the last)")


func test_the_bone_dragon_rises_once() -> void:
	var c := _duel(RANK["rise"])
	var e := c.enemies[0]
	c._damage(e, 9e9, false, false, _state, [])
	assert_eq(c.enemies.size(), 1)
	assert_near(e["hp"], 1.5e6, 1.0)
	assert_true(c.roaring(e))
	c._damage(e, 9e9, false, false, _state, [])
	assert_true(c.enemies.is_empty())
	c = _duel(RANK["rise"])
	c._break(c.enemies[0], [])
	c._damage(c.enemies[0], 9e9, false, false, _state, [])
	assert_true(c.enemies.is_empty(), "(not while a broken special has hold of it)")


func test_the_storm_grows_until_a_special_is_broken() -> void:
	var c := _duel(RANK["storm"])
	var e := c.enemies[0]
	e["blows"] = 1
	var before := Combat._blow_mult(e)
	_special(c)
	e["blows"] = 1
	assert_near(Combat._blow_mult(e), before * 1.12, 0.001)
	c._break(e, [])
	e["blows"] = 1
	assert_near(Combat._blow_mult(e), before, 0.001)


func test_fire_burns_him_for_a_while_and_can_fell_him() -> void:
	var c := _duel(RANK["burn"])
	_special(c)
	assert_false(c.hero_burn.is_empty())
	c.enemies[0]["x"] = 900.0
	var hp := c.hero_hp
	var whole: float = c.hero_burn["dps"] * c.hero_burn["left"]
	_run(c, 4.2)
	assert_near(hp - c.hero_hp, whole, 1.0)
	assert_true(c.hero_burn.is_empty())
	_special(c)
	c.enemies[0]["x"] = 900.0
	c.hero_hp = 1.0
	assert_eq(_of(_run(c, 1.0), "trial_failed").size(), 1)
	assert_true(c.hero_burn.is_empty(), "(it's out when he gets up)")


func test_the_tide_halves_his_healing() -> void:
	var c := _duel(RANK["tide"])
	c.hero_hp = 1000.0
	c._heal(100.0, [])
	assert_near(c.hero_hp, 1050.0, 0.01)
	c._break(c.enemies[0], [])
	c._heal(100.0, [])
	assert_near(c.hero_hp, 1150.0, 0.01)


func test_a_ward_takes_hits_before_its_health() -> void:
	var c := _duel(RANK["ward"])
	var e := c.enemies[0]
	_special(c)
	assert_near(e["ward"], 5e5, 1.0)
	var hp: float = e["hp"]
	c._damage(e, 4e5, false, false, _state, [])
	assert_eq(e["hp"], hp)
	c._damage(e, 4e5, false, false, _state, [])
	assert_near(hp - e["hp"], 3e5, 5.0)


func test_the_void_slows_his_skills_and_the_world_eater_eats_time() -> void:
	var c := _duel(RANK["drain"])
	c.skills = [{"id": "lunge", "level": 1, "cd": 5.0}, {"id": "rend", "level": 1, "cd": -1.0}]
	_special(c)
	assert_near(c.skills[0]["cd"], 6.5, 0.05)
	assert_true(c.skills[1]["cd"] <= 0.0, "(a ready one stays ready)")
	c = _duel(RANK["devour"])
	var time := c.trial_timer
	_special(c)
	assert_near(time - c.trial_timer, 3.0, 0.05)
