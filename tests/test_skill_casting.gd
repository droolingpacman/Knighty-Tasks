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


## Lets a raised blow come down.
func _land(c: Combat) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	c._land_raised(1.0, PlayerState.new(), _rng(), events)
	return events


## Lands `n` plain swings on `e`.
func _swings(c: Combat, e: Dictionary, n: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in n:
		c.swing = {"enemy": e["id"], "time": 0.0}
		c._attack_cd = 1.0
		c._hero_attacks(0.01, PlayerState.new(), _rng(), events)
	return events


func _casts(events: Array) -> int:
	return events.filter(func(e): return e["type"] == "skill").size()


# --- When skills cast ------------------------------------------------------------

func test_strike_waits_for_an_enemy_the_sword_wont_kill() -> void:
	var c := _combat("void_rend")
	_enemy(c, 50.0, 60.0) # one plain blow (100) kills it
	assert_eq(_casts(_cast(c)), 0, "(held for something tougher)")
	assert_eq(c.skills[0]["cd"], 0.0, "(still ready)")
	var tough := _enemy(c, 5000.0, 100.0)
	assert_eq(_cast(c).size(), 1)
	_land(c)
	assert_true(tough["hp"] < 5000.0, "(the tough one was hit)")


func test_strike_reaches_an_enemy_out_of_sword_reach() -> void:
	var c := _combat("void_rend")
	var e := _enemy(c, 5000.0, Combat.reach_px(3))
	assert_eq(_cast(c).size(), 1)
	_land(c)
	assert_true(e["hp"] < 5000.0)


func test_skills_ignore_enemies_off_screen() -> void:
	var c := _combat("void_rend")
	_enemy(c, 5000.0, Combat.SKILL_RANGE + 10.0)
	assert_eq(_cast(c).size(), 0)


func test_strike_picks_the_toughest() -> void:
	var c := _combat("void_rend")
	var weak := _enemy(c, 2000.0, 40.0)
	var strong := _enemy(c, 8000.0, 80.0)
	_cast(c)
	_land(c)
	assert_eq(weak["hp"], 2000.0)
	assert_true(strong["hp"] < 8000.0)


func test_area_skill_waits_for_two_enemies() -> void:
	var c := _combat("cleave")
	_enemy(c, 5000.0, 40.0)
	assert_eq(_casts(_cast(c)), 0, "(one enemy)")
	var far := _enemy(c, 50.0, Combat.reach_px(2) + 1.0)
	assert_eq(_casts(_cast(c)), 0, "(the second is beyond its two steps)")
	far["x"] = Combat.reach_px(2)
	assert_eq(_casts(_cast(c)), 1, "(two enemies)")


func test_cleave_leaves_the_third_in_line_alone() -> void:
	var c := _combat("cleave")
	var line := [32.0, 66.0, 100.0].map(func(x): return _enemy(c, 5000.0, x))
	_cast(c)
	assert_true(line[0]["hp"] < 5000.0 and line[1]["hp"] < 5000.0)
	assert_eq(line[2]["hp"], 5000.0)


func test_reach_steps_cover_an_enemy_each() -> void:
	for steps in range(1, SkillDB.SCREEN_REACH):
		var last := Combat.ATTACK_RANGE + (steps - 1) * Combat.SPACING
		assert_true(Combat.reach_px(steps) >= last, "(the enemy %d in line)" % steps)
		assert_true(Combat.reach_px(steps) < last + Combat.SPACING * 0.85, "(and not the one behind)")
	assert_eq(Combat.reach_px(SkillDB.SCREEN_REACH), Combat.SKILL_RANGE)
	for id in SkillDB.SKILLS:
		assert_true(SkillDB.reach_text(id) != "", id)
		assert_true(SkillDB.reach(id) >= 1 and (SkillDB.reach(id) <= SkillDB.SCREEN_REACH or SkillDB.info(id).has("rush")), id)
	assert_eq(SkillDB.LINE_REACH, Balance.WAVE_ROUND.max(), "(a charge through the whole line gets to the end of the longest)")


func test_area_skill_casts_on_a_lone_boss() -> void:
	var c := _combat("cleave")
	var boss := _enemy(c, 50000.0, 100.0, true)
	assert_eq(_casts(_cast(c)), 0, "(still out of its reach)")
	boss["x"] = 60.0
	assert_eq(_casts(_cast(c)), 1)


func test_buff_held_until_a_tough_enemy() -> void:
	var c := _combat("battle_cry")
	_enemy(c, 50.0, 60.0)
	_enemy(c, 50.0, 100.0)
	assert_eq(_casts(_cast(c)), 0)
	_enemy(c, 5000.0, 140.0)
	assert_eq(_casts(_cast(c)), 0, "(too far to hear him)")
	c.enemies[-1]["x"] = Combat.reach_px(3)
	assert_eq(_casts(_cast(c)), 1)
	assert_eq(c.buffs.size(), 1)


func test_heal_heals_when_hurt() -> void:
	var c := _combat("second_wind")
	c.hero_hp = 300.0
	_enemy(c, 50.0, 60.0)
	var events := _cast(c)
	assert_eq(_casts(events), 1)
	assert_near(c.hero_hp, 450.0, 0.01, "(+15% of max HP at once)")
	var rest: Array[Dictionary] = []
	for i in 60:
		c._tick_statuses(0.1, PlayerState.new(), rest)
	assert_near(c.hero_hp, 600.0, 0.01, "(and the same again over 5 seconds)")
	assert_eq(rest.size(), 5, "one number a second")


func test_heal_waits_while_he_is_well() -> void:
	var c := _combat("second_wind")
	c.hero_hp = 700.0
	_enemy(c, 5000.0, 60.0)
	assert_eq(_casts(_cast(c)), 0)


# --- Second effects --------------------------------------------------------------

func test_bleed_deals_half_the_hit_again_over_time() -> void:
	var c := _combat("cleave")
	var a := _enemy(c, 100000.0, 60.0)
	_enemy(c, 100000.0, 70.0)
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
	_land(c)
	var hp: float = e["hp"]
	c._damage(e, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - e["hp"], 140.0, 0.001)
	c._tick_statuses(6.0, PlayerState.new(), [])
	hp = e["hp"]
	c._damage(e, 100.0, false, false, PlayerState.new(), [])
	assert_near(hp - e["hp"], 100.0, 0.001, "(worn off)")


func test_lunge_knocks_back() -> void:
	var c := _combat("lunge")
	var e := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	_cast(c)
	assert_near(e["x"], Combat.ATTACK_RANGE + 24.0, 0.001)


func test_lunge_covers_the_ground_to_the_nearest() -> void:
	var c := _combat("lunge")
	var near := _enemy(c, 5000.0, 100.0)
	var far := _enemy(c, 90000.0, 134.0)
	c.swing = {"enemy": near["id"], "time": 0.05}
	var events := _cast(c)
	assert_near(c.distance, 68.0, 0.001, "(he really moved)")
	assert_near(near["x"], Combat.ATTACK_RANGE + 24.0, 0.001, "(knocked back from sword reach)")
	assert_near(far["x"], 66.0, 0.001, "(the rest of the road came along)")
	assert_eq(far["hp"], 90000.0, "(the nearest is hit, not the toughest)")
	assert_true(c.swing.is_empty(), "(the swing under way is let go)")
	assert_true(events.any(func(e): return e["type"] == "dash" and is_equal_approx(e["ground"], 68.0)))


func test_charges_go_off_the_moment_they_are_ready() -> void:
	for id in ["lunge", "breakthrough", "cinder_step"]:
		var c := _combat(id)
		var e := _enemy(c, 50.0, Combat.SKILL_RANGE + 1.0)
		assert_eq(_casts(_cast(c)), 0, id + " (no one in sight yet)")
		e["x"] = Combat.SKILL_RANGE
		assert_eq(_casts(_cast(c)), 1, id + " (across the empty road)")
		c = _combat(id)
		_enemy(c, 50.0, Combat.ATTACK_RANGE)
		assert_eq(_casts(_cast(c)), 1, id + " (one weak enemy is enough)")
		c = _combat(id)
		_enemy(c, 0.0, Combat.ATTACK_RANGE)["chest"] = true
		assert_eq(_casts(_cast(c)), 0, id + " (never at the chest)")


## Casts a charge and lets it run its course at 60 steps a second: [its events, seconds it took].
func _charge(c: Combat) -> Array:
	var events := _cast(c)
	var rng := _rng()
	var ticks := 0
	while not c.rush.is_empty() and ticks < 600:
		c._tick_rush(1.0 / 60.0, PlayerState.new(), rng, events)
		ticks += 1
	return [events, ticks / 60.0]


## A line of enemies from `x` on, with `hps` each.
func _line(c: Combat, x: float, hps: Array) -> Array:
	var out := []
	for i in hps.size():
		out.append(_enemy(c, hps[i], x + i * Combat.SPACING))
	return out


func test_breakthrough_runs_over_the_weak_and_comes_back_sooner() -> void:
	var c := _combat("breakthrough")
	var line := _line(c, 100.0, [200.0, 200.0, 200.0, 200.0, 200.0])
	var done := _charge(c)
	assert_eq(c.enemies, [line[3], line[4]], "(three steps: three enemies)")
	assert_near(c.distance, 68.0 + 2 * Combat.SPACING + Combat.REACH_SLACK, 0.01, "(he ran all the way)")
	assert_near(done[1], c.distance / 420.0, 0.03)
	assert_near(c.skills[0]["cd"], 5.0 - 3 * 0.5, 0.001, "(half a second for each he felled)")
	assert_near(line[3]["x"], Combat.ATTACK_RANGE + Combat.SPACING - Combat.REACH_SLACK, 0.01, "(the rest wait ahead of him)")


func test_breakthrough_gets_back_no_more_than_its_most() -> void:
	var c := _combat("breakthrough")
	for i in 9: # as the black sun bunches them
		_enemy(c, 10.0, 40.0 + i * 5.0)
	_charge(c)
	assert_true(c.enemies.is_empty())
	assert_near(c.skills[0]["cd"], 5.0 - 2.5, 0.001)


func test_a_charge_stops_at_the_first_one_standing_and_its_blow_carries_on() -> void:
	var c := _combat("breakthrough")
	var line := _line(c, 100.0, [200.0, 1000.0, 1000.0, 1000.0])
	_charge(c)
	assert_eq(c.enemies, [line[1], line[2], line[3]])
	assert_near(line[1]["x"], Combat.ATTACK_RANGE, 0.01, "(he stands in front of it)")
	assert_near(line[2]["x"], Combat.ATTACK_RANGE + Combat.SPACING, 0.01)
	assert_eq([line[1]["hp"], line[2]["hp"], line[3]["hp"]], [740.0, 740.0, 1000.0], "(everyone in its reach is hit once)")
	assert_near(c.skills[0]["cd"], 4.5, 0.001)


func test_cinder_step_goes_through_the_longest_line() -> void:
	var c := _combat("cinder_step")
	var hps := []
	hps.resize(18)
	hps.fill(1000.0)
	_line(c, 100.0, hps)
	var done := _charge(c)
	assert_true(c.enemies.is_empty(), "(on screen or not)")
	assert_near(c.distance, 68.0 + 17 * Combat.SPACING, 0.01)
	assert_near(done[1], c.distance / 600.0, 0.03)
	var bursts: Array = done[0].filter(func(e): return e["type"] == "cinders")
	assert_eq(bursts.map(func(e): return e["count"]), [18])
	assert_near(c.skills[0]["cd"], 14.0, 0.001)


func test_cinder_step_bursts_where_he_stops() -> void:
	var c := _combat("cinder_step")
	var line := _line(c, 100.0, [1000.0, 9000.0, 9000.0, 9000.0, 9000.0])
	_charge(c)
	assert_near(line[1]["x"], Combat.ATTACK_RANGE, 0.01)
	var burst := 1500.0 * 0.4 * 1.5 # five hit: half as hard again
	assert_near(9000.0 - line[1]["hp"], 1500.0 + burst, 0.01)
	assert_near(9000.0 - line[2]["hp"], 1500.0 + burst, 0.01, "(and the one within a step)")
	assert_near(9000.0 - line[3]["hp"], 1500.0, 0.01, "(the rest only by the fire going by)")
	assert_near(9000.0 - line[4]["hp"], 1500.0, 0.01)


func test_a_charge_meets_a_boss_and_hits_it_once() -> void:
	var c := _combat("cinder_step")
	var boss := _enemy(c, 90000.0, 140.0, true)
	_charge(c)
	assert_near(boss["x"], Combat.ATTACK_RANGE, 0.01)
	assert_near(90000.0 - boss["hp"], 1500.0 * (1.0 + 0.4 * 1.1), 0.01)


func test_nothing_else_goes_on_while_a_charge_carries_him() -> void:
	var c := _combat("cinder_step")
	c.skills.append({"id": "battle_cry", "level": 1, "cd": 0.0})
	c.skills.append({"id": "ember_wave", "level": 1, "cd": 0.0})
	var s := PlayerState.new()
	s.settings["auto_skills"] = false
	_line(c, 60.0, [1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0])
	assert_true(c.request_cast("cinder_step"))
	c.step(1.0 / 60.0, s, _rng())
	assert_true(c.rushing())
	c.request_cast("ember_wave")
	for i in 5:
		var events := c.step(1.0 / 60.0, s, _rng())
		assert_true(c.rushing() and c.running)
		assert_false(events.any(func(e): return e["type"] in ["swing", "skill", "hero_hit"]))
	var after: Array[Dictionary] = []
	while c.rushing():
		after.append_array(c.step(1.0 / 60.0, s, _rng()))
	assert_eq(c.enemies.size(), 0)
	assert_true(c.wave.is_empty(), "(the tap waits for someone to hit)")


## The year sim and a slow phone take long steps.
func test_long_steps_do_not_change_a_charge() -> void:
	var c := _combat("cinder_step")
	var line := _line(c, 100.0, [1000.0, 1000.0, 9000.0, 9000.0])
	_cast(c)
	c._tick_rush(2.0, PlayerState.new(), _rng(), [])
	assert_true(c.rush.is_empty())
	assert_eq(c.enemies, [line[2], line[3]])
	assert_near(line[2]["x"], Combat.ATTACK_RANGE, 0.01)
	assert_near(9000.0 - line[3]["hp"], 1500.0 + 600.0 * 1.4, 0.01)


func test_a_charge_is_no_big_hit() -> void:
	for id in ["lunge", "breakthrough", "cinder_step"]:
		assert_false(SkillDB.big_hit(id), id + " (AUTO spends it at once, so nothing should be saved for it)")


func test_frenzy_makes_him_run_faster() -> void:
	var c := _combat("frenzy")
	assert_near(c.run_speed(), Combat.RUN_SPEED, 0.001)
	_enemy(c, 5000.0, 60.0)
	_cast(c)
	assert_near(c.run_speed(), Combat.RUN_SPEED * 1.5, 0.001)
	c.enemies[0]["x"] = 150.0
	c._move(0.1)
	assert_near(c.enemies[0]["x"], 150.0 - Combat.RUN_SPEED * 0.15, 0.001)
	c._tick_buffs(100.0, [])
	assert_near(c.run_speed(), Combat.RUN_SPEED, 0.001)


func test_dagger_hits_harder_before_they_arrive() -> void:
	var c := _combat("thrown_dagger")
	var e := _enemy(c, 5000.0, 140.0)
	_cast(c)
	assert_near(5000.0 - e["hp"], 187.5, 0.01, "(+50%)")
	e["x"] = Combat.ATTACK_RANGE
	e["hp"] = 5000.0
	c.skills[0]["cd"] = 0.0
	_cast(c)
	assert_near(5000.0 - e["hp"], 125.0, 0.01, "(plain in sword reach)")


## Lets the cuts of a draw open, all of them.
func _open_cuts(c: Combat) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	c._tick_cuts(5.0, PlayerState.new(), _rng(), events)
	return events.filter(func(e): return e["type"] == "hit")


func test_flurry_stands_draws_then_opens_its_cuts() -> void:
	var c := _combat("moon_flurry")
	var boss := _enemy(c, 100000.0, Combat.reach_px(3) + 1.0, true)
	assert_eq(_cast(c).size(), 0, "(beyond its three steps)")
	boss["x"] = 80.0
	assert_eq(_cast(c)[0]["type"], "raise")
	c._move(0.1)
	assert_false(c.running, "(he stands still for the draw)")
	assert_near(c.distance, 0.0, 0.001)
	assert_eq(_casts(_land(c)), 1)
	assert_eq(boss["hp"], 100000.0, "(drawn, nothing yet)")
	var events: Array[Dictionary] = []
	c._tick_cuts(0.31, PlayerState.new(), _rng(), events)
	assert_near(boss["hp"], 99750.0, 0.01, "(the first cut, a beat later)")
	c._tick_cuts(Combat.CUT_GAP, PlayerState.new(), _rng(), events)
	assert_near(boss["hp"], 99500.0, 0.01, "(one at a time)")
	var rest := _open_cuts(c)
	assert_near(boss["hp"], 100000.0 - 250.0 * 9.0, 0.01, "(a lone boss takes all seven, the last tripled)")
	assert_near(rest[-1]["dmg"], 750.0, 0.01)
	assert_true(rest[-1]["last"] and c.cuts.is_empty())


func test_flurry_goes_round_the_enemies_it_reached() -> void:
	var c := _combat("moon_flurry")
	var a := _enemy(c, 100000.0, 40.0)
	var b := _enemy(c, 90000.0, 80.0)
	var far := _enemy(c, 95000.0, Combat.reach_px(3) + 5.0)
	_cast(c)
	_land(c)
	_open_cuts(c)
	assert_near(100000.0 - a["hp"], 250.0 * (3.0 + 3.0), 0.01, "(three of the six, and the last: it's the toughest)")
	assert_near(90000.0 - b["hp"], 250.0 * 3.0, 0.01)
	assert_eq(far["hp"], 95000.0, "(out of reach)")


func test_flurry_goes_on_when_they_fall() -> void:
	var c := _combat("moon_flurry")
	_enemy(c, 200.0, 40.0)
	var second := _enemy(c, 100000.0, 70.0)
	_cast(c)
	_land(c)
	assert_eq(_open_cuts(c).size(), 7)
	assert_near(100000.0 - second["hp"], 250.0 * (5.0 + 3.0), 0.01, "(the rest take the fallen one's cuts)")
	c.skills[0]["cd"] = 0.0
	_cast(c)
	_land(c)
	c.enemies.clear()
	assert_eq(_open_cuts(c).size(), 0)
	assert_true(c.cuts.is_empty(), "(no one left)")


## Lets Void Rend's tear close.
func _shut(c: Combat, dt := 1.0) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	c._tick_tear(dt, PlayerState.new(), _rng(), events)
	return events


func test_void_rend_cuts_then_closes() -> void:
	var c := _combat("void_rend")
	var e := _enemy(c, 1e6, 60.0)
	assert_eq(_cast(c)[0]["type"], "raise")
	_land(c)
	assert_near(1e6 - e["hp"], 2200.0, 0.01)
	assert_eq(_shut(c, 0.9).size(), 0, "(it hangs open)")
	c.buffs = [{"id": "battle_cry", "stat": "atk", "value": 0.5, "time": 5.0}]
	var events := _shut(c, 0.2)
	assert_near(1e6 - e["hp"], 2200.0 + 6600.0, 0.01, "(twice the cut, with the buffs of its own moment)")
	assert_eq(events[0]["type"], "collapse")
	assert_true(c.tear.is_empty())


func test_void_rend_closes_twice_as_hard_on_low_enemies() -> void:
	var c := _combat("void_rend")
	var e := _enemy(c, 10000.0, 60.0)
	e["hp"] = 50000.0
	e["max_hp"] = 150000.0
	_cast(c)
	_land(c)
	assert_near(e["hp"], 47800.0, 0.01, "(the cut is the same on anyone)")
	e["hp"] = 44000.0 # under 30% now
	var events := _shut(c)
	assert_near(44000.0 - e["hp"], 8800.0, 0.01)
	assert_true(events[1]["low"])


func test_a_tear_closes_on_a_neighbour_when_its_enemy_falls() -> void:
	var c := _combat("void_rend")
	_enemy(c, 2000.0, 60.0)
	var beside := _enemy(c, 1500.0, 60.0 + Combat.SPACING)
	var far := _enemy(c, 1500.0, 60.0 + Combat.SPACING * 2.0)
	_cast(c)
	_land(c)
	assert_eq(c.enemies.size(), 2)
	_shut(c)
	assert_false(c.enemies.has(beside))
	assert_true(c.enemies.has(far))
	c.tear = {"id": "void_rend", "mult": 22.0, "enemy": -1, "x": 32.0, "at": c.distance, "time": 0.5}
	far["x"] = 140.0
	assert_eq(_shut(c).size(), 1, "(no one near: it closes on nothing)")


func test_void_rend_waits_for_the_armor_break() -> void:
	var c := _combat("void_rend")
	c.skills.append({"id": "rend", "level": 1, "cd": 3.0})
	_enemy(c, 1e6, Combat.ATTACK_RANGE, true)
	assert_eq(_cast(c).size(), 0)
	c.skills[1]["cd"] = 0.0
	assert_eq(_cast(c)[0]["id"], "rend")
	_land(c)
	assert_eq(_cast(c)[0]["id"], "void_rend", "(into the broken armor)")
	var late := _combat("void_rend")
	late.skills.append({"id": "rend", "level": 1, "cd": 3.0})
	_enemy(late, 1e6, Combat.ATTACK_RANGE, true)
	late._tick_held(1.5)
	assert_eq(_cast(late).size(), 1, "(it can't come in time any more)")


func test_a_big_hit_waits_for_a_last_stack_that_is_nearly_there() -> void:
	for at in [[5, 3.6, 0], [5, 3.4, 1], [4, 4.9, 1], [6, 0.0, 1]]: # stacks, seconds toward the next, casts
		var c := _combat("rend")
		c.skills.append({"id": "cinderbrand", "level": 1, "cd": 0.0})
		c.stacks["cinderbrand"] = at[0]
		c._heat = at[1]
		_enemy(c, 1e6, Combat.ATTACK_RANGE)
		assert_eq(_cast(c).size(), at[2], str(at))
	var blow := _combat("rend")
	blow.skills.append({"id": "heavy_blow", "level": 1, "cd": 0.0})
	blow.stacks["heavy_blow"] = 7
	blow.swings_landed = 4
	_enemy(blow, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_cast(blow).size(), 0, "(the next swing brings it)")
	blow.swings_landed = 0
	assert_eq(_cast(blow).size(), 1)


func test_battle_cry_makes_them_lose_their_blow() -> void:
	var c := _combat("battle_cry")
	var boss := _enemy(c, 5000.0, Combat.ATTACK_RANGE, true)
	var far := _enemy(c, 5000.0, Combat.reach_px(3) + 1.0)
	boss["blows"] = Combat.SPECIAL_EVERY - 1
	boss["attack_cd"] = 0.2
	far["attack_cd"] = 0.2
	var events := _cast(c)
	assert_false(Combat.is_special(boss), "the special it was winding up is lost")
	assert_near(boss["attack_cd"], Combat._blow_interval(boss), 0.001, "(it starts over)")
	assert_near(far["attack_cd"], 0.2, 0.001, "(out of reach)")
	assert_eq(boss["stun"], 0.0, "(no stun)")
	assert_eq(events.filter(func(e): return e.get("status", "") == "flinch").size(), 1)


func test_battle_cry_goes_before_what_it_raises() -> void:
	var c := _combat("shoulder_bash")
	c.skills.append({"id": "battle_cry", "level": 1, "cd": 0.0})
	var e := _enemy(c, 100000.0, Combat.ATTACK_RANGE)
	c.skills[0]["held"] = Combat.BLOW_WAIT
	var order := _cast(c).filter(func(ev): return ev["type"] == "skill").map(func(ev): return ev["id"])
	assert_eq(order, ["battle_cry", "shoulder_bash"], "whatever slot it's in")
	assert_near(100000.0 - e["hp"], 600.0 * 1.6, 0.01)


func test_rend_is_raised_before_it_lands() -> void:
	var c := _combat("rend")
	var e := _enemy(c, 100000.0, Combat.reach_px(2) + 1.0)
	assert_eq(_cast(c).size(), 0, "(beyond its two steps)")
	e["x"] = Combat.reach_px(2)
	c.swing = {"enemy": e["id"], "time": 0.05}
	var events := _cast(c)
	assert_eq(events[0]["type"], "raise")
	assert_eq(e["hp"], 100000.0, "(not yet)")
	assert_true(c.swing.is_empty(), "(the swing under way is let go)")
	c.skills.append({"id": "thrown_dagger", "level": 1, "cd": 0.0})
	assert_true(c.request_cast("thrown_dagger"))
	assert_eq(_casts(_cast(c)), 0, "nothing else casts meanwhile")
	c._land_raised(0.1, PlayerState.new(), _rng(), events)
	assert_eq(_casts(events), 0, "(still raised)")
	assert_eq(_casts(_land(c)), 1)
	assert_near(e["hp"], 99200.0, 0.01)
	assert_eq(_casts(_cast(c)), 1, "and the tap waited for it")


func test_rend_finds_another_when_its_target_falls() -> void:
	var c := _combat("rend")
	var first := _enemy(c, 9000.0, 40.0)
	var second := _enemy(c, 5000.0, 70.0)
	_cast(c)
	c.enemies.erase(first)
	_land(c)
	assert_near(second["hp"], 4200.0, 0.01)
	c.skills[0]["cd"] = 0.0
	_cast(c)
	assert_true(c.skills[0]["cd"] > 0.0)
	c.enemies.clear()
	assert_eq(_casts(_land(c)), 0)
	assert_eq(c.skills[0]["cd"], 0.0, "no one left: it's ready again")


func test_rend_waits_for_a_buff_but_not_for_long() -> void:
	var c := _combat("rend")
	c.skills.append({"id": "battle_cry", "level": 1, "cd": 3.0})
	_enemy(c, 100000.0, Combat.ATTACK_RANGE)
	assert_eq(_cast(c).size(), 0, "(the cry is nearly ready)")
	c._tick_held(1.5)
	assert_false(_cast(c).is_empty(), "(it can't come within the 4 seconds any more)")
	var far_off := _combat("rend")
	far_off.skills.append({"id": "battle_cry", "level": 1, "cd": 10.0})
	_enemy(far_off, 100000.0, Combat.ATTACK_RANGE)
	assert_false(_cast(far_off).is_empty(), "(no use waiting)")
	var up := _combat("rend")
	up.skills.append({"id": "battle_cry", "level": 1, "cd": 0.0})
	var e := _enemy(up, 100000.0, Combat.ATTACK_RANGE)
	_cast(up)
	_land(up)
	assert_near(100000.0 - e["hp"], 800.0 * 1.6, 0.01, "(the cry first, then the blow inside it)")
	var tapped := _combat("rend")
	tapped.skills.append({"id": "battle_cry", "level": 1, "cd": 3.0})
	_enemy(tapped, 100000.0, Combat.ATTACK_RANGE)
	tapped.request_cast("rend")
	assert_false(_cast(tapped).is_empty(), "a tap doesn't wait")


func test_frenzy_swings_wide_and_hard() -> void:
	var c := _combat("frenzy")
	var slow := c._swing_interval()
	var front := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	var behind := _enemy(c, 5000.0, Combat.ATTACK_RANGE + Combat.SPACING)
	_cast(c)
	assert_near(c._swing_interval(), slow / 1.3, 0.0001, "(only a little faster)")
	assert_near(c._eff_atk(), 100.0, 0.001, "(only swings, not skills)")
	_swings(c, front, 1)
	assert_near(5000.0 - front["hp"], 260.0, 0.01)
	assert_near(5000.0 - behind["hp"], 130.0, 0.01, "(half of it)")
	c._tick_buffs(8.1, [])
	assert_near(c._swing_interval(), slow, 0.0001)


func test_ember_wave_rolls_from_one_enemy_to_the_next() -> void:
	var c := _combat("ember_wave")
	var near := _enemy(c, 100000.0, Combat.ATTACK_RANGE)
	var far := _enemy(c, 100000.0, 130.0)
	var beyond := _enemy(c, 100000.0, Combat.reach_px(4) + 1.0)
	assert_eq(_casts(_cast(c)), 1)
	assert_eq(near["hp"], 100000.0, "(it has to get there)")
	var events: Array[Dictionary] = []
	c._tick_wave(50.0 / Combat.WAVE_SPEED, PlayerState.new(), _rng(), events)
	assert_near(near["hp"], 98400.0, 0.01)
	assert_eq(far["hp"], 100000.0)
	assert_eq(near["dots"][0]["kind"], "burn")
	c._tick_wave(1.0, PlayerState.new(), _rng(), events)
	assert_near(near["hp"], 98400.0, 0.01, "(once each)")
	assert_near(far["hp"], 98400.0, 0.01)
	assert_eq(beyond["hp"], 100000.0, "(four steps)")
	assert_true(c.wave.is_empty())


func test_ember_wave_waits_for_a_buff_on_a_boss_only() -> void:
	var pack := _combat("ember_wave")
	pack.skills.append({"id": "battle_cry", "level": 1, "cd": 3.0})
	_enemy(pack, 100000.0, 40.0)
	_enemy(pack, 100000.0, 70.0)
	assert_eq(_casts(_cast(pack)), 1, "(a pack doesn't wait)")
	var c := _combat("ember_wave")
	c.skills.append({"id": "battle_cry", "level": 1, "cd": 3.0})
	_enemy(c, 100000.0, 40.0)
	c._tick_held(10.0) # one tough enemy isn't worth it, and isn't a wait either
	c.enemies.clear()
	_enemy(c, 1e6, 40.0, true)
	assert_eq(_casts(_cast(c)), 0)
	c._tick_held(1.5)
	assert_eq(_casts(_cast(c)), 1, "(the cry can't come in time any more)")
	c.skills[0]["cd"] = 0.0
	assert_true(c.request_cast("ember_wave"), "a tap doesn't wait")


func test_heartfire_takes_in_damage_then_bursts() -> void:
	var c := _combat("heartfire")
	var e := _enemy(c, 1e6, Combat.ATTACK_RANGE)
	_cast(c)
	_land(c)
	assert_near(1e6 - e["hp"], 2600.0, 0.01, "(the thrust isn't in it)")
	e["vuln"] = 0.4
	e["vuln_time"] = 60.0
	_swings(c, e, 10)
	assert_near(e["ember"]["stored"], 1400.0, 0.01)
	var hp: float = e["hp"]
	var events: Array[Dictionary] = []
	c._tick_statuses(4.9, PlayerState.new(), events)
	assert_eq(e["hp"], hp)
	c._tick_statuses(0.2, PlayerState.new(), events)
	assert_near(hp - e["hp"], 350.0, 0.01, "(a quarter; the broken armor counts once)")
	assert_eq(events.filter(func(ev): return ev["type"] == "ember").size(), 1)
	assert_false(e.has("ember"))


func test_an_ember_bursts_on_the_neighbours_when_its_enemy_falls() -> void:
	var c := _combat("heartfire")
	var e := _enemy(c, 3000.0, Combat.ATTACK_RANGE)
	var beside := _enemy(c, 1e6, Combat.ATTACK_RANGE + Combat.SPACING)
	var far := _enemy(c, 1e6, Combat.ATTACK_RANGE + Combat.SPACING * 2.0)
	c._apply_effect(SkillDB.effect("heartfire"), e, 0.0, [])
	c._damage(e, 9999.0, false, false, PlayerState.new(), [])
	assert_false(c.enemies.has(e))
	assert_near(1e6 - beside["hp"], 750.0, 0.01, "(a quarter of what it had left, not of the overkill)")
	assert_eq(far["hp"], 1e6)


func test_two_embers_that_set_each_other_off_pay_once_each() -> void:
	var c := _combat("heartfire")
	var state := PlayerState.new()
	var e := _enemy(c, 3000.0, Combat.ATTACK_RANGE)
	var beside := _enemy(c, 100.0, Combat.ATTACK_RANGE + Combat.SPACING)
	for o in [e, beside]:
		c._apply_effect(SkillDB.effect("heartfire"), o, 0.0, [])
	var waves := state.waves
	var events: Array[Dictionary] = []
	c._damage(e, 9999.0, false, false, state, events)
	assert_true(c.enemies.is_empty())
	assert_eq(events.filter(func(ev): return ev["type"] == "kill").size(), 2)
	assert_eq(state.waves, waves + 1)


func test_heartfire_goes_in_just_before_a_big_hit() -> void:
	var c := _combat("rend")
	c.skills.append({"id": "heartfire", "level": 1, "cd": 0.0})
	_enemy(c, 1e6, Combat.ATTACK_RANGE)
	var raised := _cast(c).filter(func(ev): return ev["type"] == "raise")
	assert_eq(raised[0]["id"], "heartfire", "(whatever slot it's in)")
	_land(c)
	assert_eq(_cast(c)[0]["id"], "rend")
	var waits := _combat("heartfire")
	waits.skills.append({"id": "rend", "level": 1, "cd": 2.0})
	_enemy(waits, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_cast(waits).size(), 0, "(the big hit is on its way)")
	waits._tick_held(Combat.LEAD_WAIT)
	assert_eq(_cast(waits)[0]["id"], "heartfire", "(but not for long)")
	var far_off := _combat("heartfire")
	far_off.skills.append({"id": "rend", "level": 1, "cd": 9.0})
	_enemy(far_off, 1e6, Combat.ATTACK_RANGE)
	assert_false(_cast(far_off).is_empty(), "(no use waiting)")
	var cry := _combat("heartfire")
	cry.skills.append({"id": "battle_cry", "level": 1, "cd": 0.0})
	_enemy(cry, 1e6, Combat.ATTACK_RANGE)
	var ids := _cast(cry).filter(func(ev): return ev["type"] in ["skill", "raise"]).map(func(ev): return ev["id"])
	assert_eq(ids, ["battle_cry", "heartfire"])


func test_heartfire_and_a_waiting_big_hit_come_together() -> void:
	# Rend holds for the cry, so the ember holds with it: both land inside the buff.
	var c := _combat("heartfire")
	c.skills.append({"id": "rend", "level": 1, "cd": 0.0})
	c.skills.append({"id": "battle_cry", "level": 1, "cd": 2.0})
	_enemy(c, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_cast(c).size(), 0)
	c.skills[2]["cd"] = 0.0
	_cast(c)
	assert_eq(c.raised["id"], "heartfire")
	assert_eq(c.buffs.size(), 1)


func test_bloodrite_is_stronger_when_he_is_hurt() -> void:
	for at in [[1.0, 0.45], [0.5, 0.625], [0.0001, 0.8]]:
		var c := _combat("bloodrite")
		c.hero_hp = 1000.0 * at[0]
		_enemy(c, 5000.0, 60.0)
		assert_true(c.request_cast("bloodrite"))
		var events := _cast(c)
		assert_near(c._eff_crit_rate(), at[1], 0.001)
		assert_near(events[0]["value"], at[1], 0.001)


func test_bloodrite_waits_a_little_for_a_wound() -> void:
	var c := _combat("bloodrite")
	_enemy(c, 5000.0, 60.0)
	assert_eq(_casts(_cast(c)), 0, "(unhurt)")
	c._tick_held(Combat.WOUND_WAIT)
	assert_eq(_casts(_cast(c)), 1, "(waited long enough)")
	c.skills[0].merge({"cd": 0.0, "held": 0.0}, true)
	c.hero_hp = 690.0
	assert_eq(_casts(_cast(c)), 1, "(hurt)")
	# A big hit doesn't hold for a rite that itself waits longer than the hit would.
	var both := _combat("rend")
	both.skills.append({"id": "bloodrite", "level": 1, "cd": 0.0})
	_enemy(both, 1e6, Combat.ATTACK_RANGE)
	assert_false(_cast(both).is_empty())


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
	var events := _cast(c)
	assert_near(c.hero_hp, 650.0, 0.001)
	var cost := events.filter(func(e): return e["type"] == "hp_cost")
	assert_eq(cost.size(), 1, "the battle view floats the cost")
	assert_near(cost[0]["amount"], 350.0, 0.001)


func test_auto_pays_for_the_pact_only_above_half_his_hp() -> void:
	var c := _combat("abyssal_pact")
	c.hero_hp = 500.0
	_enemy(c, 5000.0, 60.0)
	c._tick_held(60.0)
	assert_eq(_casts(_cast(c)), 0, "(however long it has waited)")
	assert_true(c.request_cast("abyssal_pact"), "a tap may")
	assert_eq(_casts(_cast(c)), 1)
	assert_near(c.hero_hp, 325.0, 0.001)
	# A big hit doesn't wait for a pact he can't pay for.
	var both := _combat("rend")
	both.skills.append({"id": "abyssal_pact", "level": 1, "cd": 0.0})
	both.hero_hp = 400.0
	_enemy(both, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_cast(both)[0]["id"], "rend")


func test_the_pact_holds_for_a_big_hit() -> void:
	var c := _combat("abyssal_pact")
	c.skills.append({"id": "rend", "level": 1, "cd": 3.0})
	_enemy(c, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_cast(c).size(), 0)
	c.skills[1]["cd"] = 0.0
	var ids := _cast(c).filter(func(ev): return ev["type"] in ["skill", "raise"]).map(func(ev): return ev["id"])
	assert_eq(ids, ["abyssal_pact", "rend"])
	var far_off := _combat("abyssal_pact")
	far_off.skills.append({"id": "rend", "level": 1, "cd": 9.0})
	_enemy(far_off, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_casts(_cast(far_off)), 1, "(no use waiting)")


func test_the_pact_feeds_bloodrite() -> void:
	var c := _combat("bloodrite") # in the first slot, but the pact still goes first
	c.skills.append({"id": "abyssal_pact", "level": 1, "cd": 0.0})
	_enemy(c, 1e6, Combat.ATTACK_RANGE)
	var ids := _cast(c).filter(func(ev): return ev["type"] == "skill").map(func(ev): return ev["id"])
	assert_eq(ids, ["abyssal_pact", "bloodrite"])
	assert_near(c._eff_crit_rate(), 0.45 + 0.35 * 0.35, 0.001)
	var hurt := _combat("bloodrite")
	hurt.hero_hp = 650.0
	hurt.skills.append({"id": "abyssal_pact", "level": 1, "cd": 2.0})
	_enemy(hurt, 1e6, Combat.ATTACK_RANGE)
	assert_eq(_casts(_cast(hurt)), 0, "(the price is about to make it stronger)")
	hurt.skills[1]["cd"] = 20.0
	assert_eq(_casts(_cast(hurt)), 1)


## Runs the sun and the road for `seconds`, without swings or blows.
func _sun_for(c: Combat, seconds: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in roundi(seconds / 0.05):
		c._move(0.05)
		c._tick_sun(0.05, PlayerState.new(), _rng(), events)
	return events


func test_black_sun_bunches_the_pack_and_falls_on_it() -> void:
	var c := _combat("black_sun")
	var pack := [32.0, 66.0, 100.0].map(func(x): return _enemy(c, 1e6, x))
	pack[0]["attack_cd"] = 0.2
	assert_eq(_casts(_cast(c)), 1)
	assert_true(pack[0]["attack_cd"] > 1.0, "(it loses the blow it was about to land)")
	_sun_for(c, Combat.SUN_GATHER)
	for i in 3:
		assert_near(pack[i]["x"], Combat.ATTACK_RANGE + i * Combat.SUN_GAP, 0.01)
		assert_eq(c.until_blow(pack[i]), INF)
	var events := _sun_for(c, 1.6)
	assert_eq(events[0]["type"], "sunfall")
	assert_near(1e6 - pack[2]["hp"], 6000.0, 0.01, "(half as hard again for the two beyond the first)")
	assert_true(c.sun.is_empty())
	var from: float = pack[2]["x"]
	c._move(0.05)
	assert_true(pack[2]["x"] - from < 6.0, "(they step apart, they don't jump)")
	_sun_for(c, 2.0)
	assert_near(pack[1]["x"], 32.0 + Combat.SPACING * 0.85, 0.01)


func test_black_sun_only_hits_a_boss() -> void:
	var c := _combat("black_sun")
	var boss := _enemy(c, 1e6, 60.0, true)
	boss["attack_cd"] = 0.2
	assert_eq(_casts(_cast(c)), 1)
	assert_near(boss["attack_cd"], 0.2, 0.001)
	assert_false(c.held(boss))
	_sun_for(c, 2.1)
	assert_near(1e6 - boss["hp"], 8000.0, 0.01, "(a boss counts as five)")


func test_black_sun_takes_hold_of_those_who_come_into_reach_late() -> void:
	var c := _combat("black_sun")
	_enemy(c, 1e6, 32.0)
	_enemy(c, 1e6, 66.0)
	_cast(c)
	var late := _enemy(c, 1e6, Combat.SKILL_RANGE + 20.0)
	assert_false(c.held(late))
	late["x"] = Combat.SKILL_RANGE - 10.0
	_sun_for(c, 1.5)
	assert_true(c.held(late))
	assert_near(late["x"], Combat.ATTACK_RANGE + 2 * Combat.SUN_GAP, 0.01)


func test_area_skills_wait_for_black_sun() -> void:
	var c := _combat("cleave")
	c.skills.append({"id": "black_sun", "level": 1, "cd": 1.0})
	for x in [32.0, 60.0, 130.0]:
		_enemy(c, 1e6, x)
	assert_eq(_casts(_cast(c)), 0)
	c.skills[1]["cd"] = 0.0
	assert_eq(_cast(c)[0]["id"], "black_sun")
	_sun_for(c, Combat.SUN_GATHER)
	assert_eq(_casts(_cast(c)), 1)
	assert_true(c.enemies.all(func(e): return e["hp"] < 1e6), "(all three are in its reach now)")
	var slow := _combat("cleave")
	slow.skills.append({"id": "black_sun", "level": 1, "cd": 1.5})
	_enemy(slow, 1e6, 32.0)
	_enemy(slow, 1e6, 60.0)
	slow._tick_held(1.0)
	assert_eq(_casts(_cast(slow)), 1, "(never more than two seconds)")


func test_whirlwind_hits_everyone_in_reach_harder_each_spin() -> void:
	var c := _combat("whirlwind")
	var near := _enemy(c, 100000.0, Combat.ATTACK_RANGE)
	var second := _enemy(c, 100000.0, Combat.reach_px(2))
	var far := _enemy(c, 100000.0, Combat.reach_px(2) + 1.0)
	var hits := _cast(c).filter(func(e): return e["type"] == "hit" and e["enemy"] == near["id"])
	assert_eq(hits.size(), 4)
	for i in 4:
		assert_near(hits[i]["dmg"], 90.0 * pow(1.15, i), 0.01)
		assert_eq(hits[i]["round"], i)
	assert_near(second["hp"], near["hp"], 0.01)
	assert_eq(far["hp"], 100000.0, "(out of reach)")


func test_shoulder_bash_waits_for_the_blow_and_stops_it() -> void:
	var c := _combat("shoulder_bash")
	var e := _enemy(c, 100000.0, Combat.ATTACK_RANGE)
	e["attack_cd"] = 1.0
	assert_eq(_casts(_cast(c)), 0, "(no blow coming yet)")
	e["attack_cd"] = 0.2
	assert_eq(_casts(_cast(c)), 1)
	assert_near(e["stun"], 1.5, 0.001)
	assert_near(e["attack_cd"], Combat.ENEMY_ATTACK_INTERVAL, 0.001, "(it starts over)")
	assert_near(e["hp"], 99400.0, 0.01)


func test_shoulder_bash_is_saved_for_a_boss_special_but_not_for_long() -> void:
	var c := _combat("shoulder_bash")
	var boss := _enemy(c, 100000.0, Combat.ATTACK_RANGE, true)
	boss["attack_cd"] = 0.2
	assert_eq(_casts(_cast(c)), 0, "(an ordinary blow)")
	boss["blows"] = Combat.SPECIAL_EVERY - 1
	assert_true(Combat.is_special(boss))
	assert_eq(_casts(_cast(c)), 1)
	assert_false(Combat.is_special(boss), "the special is lost, not put off")
	var idle := _combat("shoulder_bash")
	_enemy(idle, 100000.0, Combat.ATTACK_RANGE, true)["attack_cd"] = 0.9
	idle._tick_held(Combat.BLOW_WAIT)
	assert_eq(_casts(_cast(idle)), 1, "(no chance came)")


func test_a_tap_bashes_at_any_time() -> void:
	var c := _combat("shoulder_bash")
	_enemy(c, 100000.0, Combat.ATTACK_RANGE)["attack_cd"] = 1.0
	assert_true(c.request_cast("shoulder_bash"))
	assert_eq(_casts(_cast(c)), 1)


# --- Passives, support and innate skills ----------------------------------------

func test_heavy_blow_lands_every_fifth_swing() -> void:
	var c := _combat("heavy_blow")
	var e := _enemy(c, 1000000.0, Combat.ATTACK_RANGE)
	var events: Array[Dictionary] = []
	for i in 5:
		c.swing = {"enemy": e["id"], "time": 0.0}
		c._attack_cd = 1.0
		c._hero_attacks(0.01, PlayerState.new(), _rng(), events)
	var procs := events.filter(func(ev): return ev["type"] == "skill")
	assert_eq(procs.size(), 1)
	assert_true(procs[0]["passive"])
	assert_near(1000000.0 - e["hp"], 5 * 100.0 + 160.0, 0.01)


func test_heavy_blow_builds_atk_that_fades_when_fighting_stops() -> void:
	var c := _combat("heavy_blow")
	var e := _enemy(c, 1e9, Combat.ATTACK_RANGE)
	for i in 50:
		c.swing = {"enemy": e["id"], "time": 0.0}
		c._attack_cd = 1.0
		c._hero_attacks(0.01, PlayerState.new(), _rng(), [])
		if i == 4:
			assert_near(c._eff_atk(), 104.0, 0.001, "(+4%)")
	assert_eq(c.stacks["heavy_blow"], 8, "(at most eight)")
	assert_near(c._eff_atk(), 132.0, 0.001)
	c._tick_stacks(Combat.STACK_HOLD)
	assert_eq(c.stacks["heavy_blow"], 8, "(held between packs)")
	c._tick_stacks(Combat.STACK_FADE)
	assert_eq(c.stacks["heavy_blow"], 7, "(then one at a time)")
	c._tick_stacks(Combat.STACK_FADE * 7)
	assert_true(c.stacks.is_empty())
	assert_near(c._eff_atk(), 100.0, 0.001)


func test_stacks_go_with_their_skill() -> void:
	var c := _combat("heavy_blow")
	c.stacks = {"heavy_blow": 5}
	c.set_stats(c.stats) # its slot is empty in the stats
	assert_true(c.stacks.is_empty())


func test_passives_are_never_cast() -> void:
	var c := _combat("heavy_blow")
	_enemy(c, 5000.0, 60.0, true)
	assert_eq(_casts(_cast(c)), 0)


## Fights on for `seconds`, his swings landing on `e` all the while.
func _fight(c: Combat, e: Dictionary, seconds: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in seconds:
		events.append_array(_swings(c, e, 1))
		c._tick_stacks(1.0)
		c._tick_heat(1.0, events)
	return events


func test_cinderbrand_heats_with_the_time_he_fights() -> void:
	var c := _combat("cinderbrand")
	var e := _enemy(c, 1e9, Combat.ATTACK_RANGE)
	assert_eq(_casts(_fight(c, e, 4)), 0)
	assert_eq(_casts(_fight(c, e, 1)), 1, "(every five seconds)")
	assert_near(c._eff_atk(), 108.0, 0.001)
	_fight(c, e, 24)
	assert_true(e["dots"].is_empty(), "(not white-hot yet)")
	_fight(c, e, 20)
	assert_eq(c.stacks["cinderbrand"], 6, "(six at most)")
	assert_near(c._eff_atk(), 148.0, 0.001)
	_swings(c, e, 1)
	assert_near(e["dots"][0]["dps"], 148.0 * 0.4 / 2.0, 0.01, "(white-hot: the swings burn)")
	c._tick_stacks(Combat.STACK_HOLD + Combat.STACK_FADE)
	assert_near(c._eff_atk(), 140.0, 0.001, "(it cools when the fighting stops)")


func test_quick_swings_keep_a_burn_ticking() -> void:
	var c := _combat("cinderbrand")
	c.stacks["cinderbrand"] = 6
	var e := _enemy(c, 1e9, Combat.ATTACK_RANGE)
	var events: Array[Dictionary] = []
	for i in 20: # ten a second, each starting the burn over
		events.append_array(_swings(c, e, 1))
		c._tick_statuses(0.1, PlayerState.new(), events)
	var burnt := 0.0
	for ev in events:
		burnt += ev["dmg"] if ev.get("dot", "") == "burn" else 0.0
	assert_near(burnt, 148.0 * 0.2 * 2.0, 15.0, "(two seconds of it, give or take a tick)")


func test_a_weak_burn_leaves_a_strong_one_alone() -> void:
	var c := _combat("cinderbrand")
	c.stacks["cinderbrand"] = 6
	var e := _enemy(c, 1e9, Combat.ATTACK_RANGE)
	c._apply_effect(SkillDB.effect("ember_wave"), e, 1600.0, [])
	_swings(c, e, 1)
	assert_eq(e["dots"].size(), 1)
	assert_near(e["dots"][0]["dps"], 120.0, 0.01, "(the wave's burns on)")
	assert_near(e["dots"][0]["time"], 4.0, 0.01)


func test_riposte_parries_and_strikes_back_once_per_cooldown() -> void:
	var c := _combat("riposte")
	var e := _enemy(c, 1000000.0, Combat.ATTACK_RANGE)
	var events: Array[Dictionary] = []
	for i in 2:
		e["attack_cd"] = 0.0
		c._enemy_attacks(0.01, e, PlayerState.new(), events)
	assert_near(1000000.0 - e["hp"], 280.0, 0.01, "(only the first blow is answered)")
	assert_near(c.skills[0]["cd"], 3.0, 0.001)
	var blows := events.filter(func(ev): return ev["type"] == "hero_hit")
	assert_near(blows[0]["dmg"], 5.0, 0.001, "(half of it turned aside)")
	assert_true(blows[0]["parried"])
	assert_near(blows[1]["dmg"], 10.0, 0.001)
	assert_false(blows[1]["parried"])


func test_riposte_opens_the_enemy_to_his_next_swing() -> void:
	var c := _combat("riposte")
	var e := _enemy(c, 1000000.0, Combat.ATTACK_RANGE)
	e["attack_cd"] = 0.0
	c._enemy_attacks(0.01, e, PlayerState.new(), [])
	var hits := _swings(c, e, 2).filter(func(ev): return ev["type"] == "hit")
	assert_near(hits[0]["dmg"], 150.0, 0.01)
	assert_true(hits[0]["opening"])
	assert_near(hits[1]["dmg"], 100.0, 0.01, "(one swing only)")


func test_riposte_is_saved_for_a_boss_special() -> void:
	# Every special of a long fight is parried, though they come exactly as often as the parry does.
	var c := _combat("riposte")
	c.stats["hp"] = 1e9
	c.hero_hp = 1e9
	var boss := _enemy(c, 1e12, Combat.ATTACK_RANGE, true)
	var events: Array[Dictionary] = []
	for i in 60 * 30:
		c.skills[0]["cd"] -= 1.0 / 60.0
		c._tick_statuses(1.0 / 60.0, PlayerState.new(), events)
		c._enemy_attacks(1.0 / 60.0, boss, PlayerState.new(), events)
	var blows := events.filter(func(ev): return ev["type"] == "hero_hit")
	assert_true(blows.size() >= 19)
	for b in blows:
		assert_eq(b["parried"], b["special"])


func test_battle_tempo_quickens_then_hits_harder() -> void:
	var c := _combat("battle_tempo")
	var e := _enemy(c, 1e9, Combat.ATTACK_RANGE)
	var slow := c._swing_interval()
	var events := _swings(c, e, 5)
	assert_eq(_casts(events), 1)
	assert_eq(events.filter(func(ev): return ev["type"] == "hit").size(), 5, "(no hit of its own)")
	assert_near(c._swing_interval(), slow / 1.05, 0.0001)
	assert_near(c._eff_atk(), 100.0, 0.001, "(no ATK from it)")
	events = _swings(c, e, 30)
	assert_eq(_casts(events), 5, "(six in all, then it's full)")
	assert_near(c._swing_interval(), slow / 1.3, 0.0001)
	assert_near(events[-1]["dmg"], 160.0, 0.01, "(at full tempo)")
	assert_near(c._eff_atk(), 100.0, 0.001, "(only swings, not skills)")
	c._tick_stacks(Combat.STACK_HOLD + Combat.STACK_FADE)
	assert_near(_swings(c, e, 1)[-1]["dmg"], 100.0, 0.01, "(lost with the first stack)")


func test_vigil_hardens_him_with_each_blow() -> void:
	var c := _combat("vigil")
	var e := _enemy(c, 5000.0, Combat.ATTACK_RANGE)
	var events: Array[Dictionary] = []
	for i in 12:
		e["attack_cd"] = 0.0
		c._enemy_attacks(0.01, e, PlayerState.new(), events)
	assert_near(events[0]["dmg"], 10.0, 0.001)
	assert_near(events[1]["dmg"], 9.8, 0.001, "(2% less)")
	assert_near(events[11]["dmg"], 8.0, 0.001, "(10 times at most)")
	assert_eq(c.stacks["vigil"], 10)
	assert_near(c._eff_atk(), 100.0, 0.001, "(no ATK from it)")
	c._tick_stacks(Combat.STACK_HOLD + Combat.STACK_FADE)
	assert_eq(c.stacks["vigil"], 9, "(fades when the fighting stops)")


func test_moonwell_waits_until_most_of_it_is_used() -> void:
	var c := _combat("moonwell")
	c.skills.append({"id": "rend", "level": 1, "cd": 2.0}) # 3.6 to take off
	c.skills.append({"id": "whirlwind", "level": 1, "cd": 0.0}) # 3 more, but it's ready
	_enemy(c, 5000.0, 60.0)
	assert_false(c._charge_worth(c.skills[0]))
	c.skills[1]["cd"] = 10.0
	c.skills[2]["cd"] = 5.0
	assert_eq(_casts(_cast(c)), 1, "(both are spent)")
	assert_near(c.skills[1]["cd"], 10.0 - 12.0 * 0.3, 0.001)
	assert_near(c.skills[2]["cd"], 5.0 - 10.0 * 0.3, 0.001)


func test_moonwell_does_not_wait_for_long_and_never_for_a_tap() -> void:
	var c := _combat("moonwell")
	c.skills.append({"id": "rend", "level": 1, "cd": 1.0})
	_enemy(c, 5000.0, 60.0)
	assert_eq(_casts(_cast(c)), 0)
	assert_true(c.request_cast("moonwell"))
	assert_eq(_casts(_cast(c)), 1, "(a tap casts it)")
	c.raised = {} # the charge made Rend ready, and it went up at once
	c.skills[0]["cd"] = 0.0
	c.skills[1]["cd"] = 1.0
	c._tick_held(Combat.CHARGE_WAIT)
	assert_eq(_casts(_cast(c)), 1, "(waited long enough)")


func test_moonwell_waits_when_nothing_is_on_cooldown() -> void:
	var c := _combat("moonwell")
	c.skills.append({"id": "void_rend", "level": 1, "cd": 0.0})
	_enemy(c, 50.0, 60.0) # it holds for something tougher, so stays ready
	assert_eq(_casts(_cast(c)), 0)


## A combat with Full Moon beside the skills `ids`, all ready, `n` quarters filled.
func _moon_combat(ids: Array, n: int) -> Combat:
	var c := _combat("full_moon")
	for id in ids:
		c.skills.append({"id": id, "level": 1, "cd": 0.0})
	if n > 0:
		c.stacks["full_moon"] = n
	return c


func test_full_moon_fills_with_casts_and_doubles_a_big_hit() -> void:
	var c := _moon_combat(["thrown_dagger", "whirlwind"], 2)
	var boss := _enemy(c, 1e6, Combat.ATTACK_RANGE, true)
	c.skills[2]["cd"] = 99.0
	assert_eq(_casts(_cast(c)), 1, "(the dagger)")
	assert_eq(c.stacks["full_moon"], 3)
	c.skills[1]["cd"] = 0.0
	assert_eq(_casts(_cast(c)), 2, "(the dagger, and the moon is full)")
	c.skills[1]["cd"] = 0.0
	var hp: float = boss["hp"]
	_cast(c)
	assert_true(c.full_moon("full_moon"), "(a quick skill never uses it)")
	assert_near(hp - boss["hp"], 125.0, 0.01)
	c.skills[2]["cd"] = 0.0
	c.skills[1]["cd"] = 99.0
	hp = boss["hp"]
	var events := _cast(c)
	assert_true(events[0]["moonlit"])
	assert_near(hp - boss["hp"], 90.0 * SkillDB.hit_total("whirlwind") * 2.0, 0.01)
	assert_false(c.stacks.has("full_moon"), "(used up)")


func test_full_moon_lasts_until_it_is_used_or_he_falls() -> void:
	var c := _moon_combat(["rend"], 4)
	c._tick_stacks(60.0)
	assert_true(c.full_moon("full_moon"), "(it doesn't fade)")
	var e := _enemy(c, 1e6, Combat.ATTACK_RANGE)
	_cast(c)
	assert_false(c.stacks.has("full_moon"), "(used as he raises it)")
	c.enemies.clear()
	_land(c)
	assert_true(c.full_moon("full_moon"), "(no one left to hit: it's full again)")
	c.enemies.append(e)
	_cast(c)
	_land(c)
	assert_near(1e6 - e["hp"], 1600.0, 0.01)
	e["atk"] = 1e9
	e["attack_cd"] = 0.0
	c.stacks["full_moon"] = 3
	c._enemy_attacks(0.01, e, PlayerState.new(), [])
	assert_true(c.stacks.is_empty())


func test_full_moon_uses_any_damage_skill_when_there_is_no_big_hit() -> void:
	var c := _moon_combat(["thrown_dagger"], 4)
	var e := _enemy(c, 1e6, Combat.ATTACK_RANGE)
	_cast(c)
	assert_near(1e6 - e["hp"], 250.0, 0.01)


func test_a_moonlit_flurry_keeps_it_for_every_cut() -> void:
	var c := _moon_combat(["moon_flurry"], 4)
	var e := _enemy(c, 1e6, Combat.ATTACK_RANGE)
	_cast(c)
	_land(c)
	_open_cuts(c)
	assert_near(1e6 - e["hp"], 250.0 * 9.0 * 2.0, 0.01)


func test_a_big_hit_waits_for_the_last_quarter() -> void:
	var c := _moon_combat(["rend", "thrown_dagger"], 3)
	_enemy(c, 1e6, Combat.ATTACK_RANGE)
	c.skills[2]["cd"] = 2.0
	assert_eq(_cast(c).size(), 0, "(the dagger will fill it soon)")
	c.skills[1]["held"] = Combat.BUFF_WAIT - 1.0
	assert_false(_cast(c).is_empty(), "(but not in time)")
	var early := _moon_combat(["rend", "thrown_dagger"], 1)
	_enemy(early, 1e6, Combat.ATTACK_RANGE)
	early.skills[2]["cd"] = 2.0
	assert_false(_cast(early).is_empty(), "(two casts away: no use waiting)")


func test_void_heart_works_without_a_slot() -> void:
	var s := PlayerState.new()
	var before: float = Stats.compute(s)["skill_dmg"]
	SkillBook.add_skill(s, "void_heart")
	assert_false("void_heart" in s.skill_slots, "(never slotted)")
	assert_false(SkillBook.equip(s, 0, "void_heart"))
	assert_near(Stats.compute(s)["skill_dmg"], before + 0.3, 0.0001)
	SkillBook.equip_best(s)
	assert_false("void_heart" in s.skill_slots)


func test_every_grade_has_at_least_three_skills() -> void:
	for g in SkillDB.MAX_GRADE + 1:
		assert_true(SkillDB.ids_of_grade(g).size() >= 3, "(grade %d)" % g)


# --- The table ---------------------------------------------------------------------

func test_every_cast_skill_has_a_second_effect_and_a_description() -> void:
	for id in SkillDB.SKILLS:
		var cast: bool = SkillDB.SKILLS[id]["kind"] in ["strike", "aoe", "heal", "buff"]
		if cast:
			assert_false(SkillDB.effect(id).is_empty(), "(%s)" % id)
		assert_eq(SkillDB.effect_text(id) != "", not SkillDB.effect(id).is_empty(), "(%s)" % id)
		for lvl in [1, SkillDB.MAX_LEVEL]:
			assert_true(SkillDB.numbers(id, lvl).length() > 10, "(%s)" % id)
		assert_true(SkillDB.cast_rule(id) != "")


func test_skills_cast_in_normal_play() -> void:
	# A hero at a stage where enemies take a few blows: every kind gets its moment.
	var s := PlayerState.new()
	s.stage = 14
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


func test_damage_skills_fit_their_grade_budget() -> void:
	for id in SkillDB.SKILLS:
		var v := SkillDB.value(id)
		if v <= 0.0:
			continue
		var ratio := v / SkillDB.budget(SkillDB.SKILLS[id]["grade"])
		assert_true(ratio >= SkillDB.BUDGET_RANGE[0] and ratio <= SkillDB.BUDGET_RANGE[1],
			"(%s at %.2f of its budget)" % [id, ratio])


func test_each_grade_is_a_clear_step_up() -> void:
	var prev := 0.0
	for g in SkillDB.MAX_GRADE + 1:
		var best := 0.0
		for id in SkillDB.ids_of_grade(g):
			best = maxf(best, SkillDB.value(id))
		if prev > 0.0:
			assert_true(best >= prev * 1.3, "(grade %d: x%.2f)" % [g, best / prev])
		prev = best


func test_area_skills_beat_strikes_from_two_enemies() -> void:
	# Cleave and Lunge share a grade: one enemy favors Lunge, two favor Cleave.
	var per_enemy := SkillDB.value("cleave") * SkillDB.AOE_SHARE
	assert_true(per_enemy < SkillDB.value("lunge"))
	assert_true(per_enemy * 2.0 > SkillDB.value("lunge"))


func test_bleed_on_a_broken_enemy_is_not_raised_twice() -> void:
	var c := _combat("cleave")
	var a := _enemy(c, 100000.0, 60.0)
	_enemy(c, 100000.0, 70.0)
	a["vuln"] = 0.25
	a["vuln_time"] = 10.0
	_cast(c)
	var hit: float = 100000.0 - a["hp"] # 150 raised by a quarter
	var after: float = a["hp"]
	for i in 120:
		c._tick_statuses(1.0 / 30.0, PlayerState.new(), [])
	assert_near(after - a["hp"], hit * 0.5, 0.5, "(half the hit, raised once by the tick)")


# --- Casting on a tap (request_cast) ----------------------------------------------

func test_a_tap_casts_a_held_strike() -> void:
	var c := _combat("lunge")
	var weak := _enemy(c, 50.0, Combat.ATTACK_RANGE) # the rules hold Lunge for something tougher
	assert_true(c.request_cast("lunge"))
	assert_eq(_casts(_cast(c)), 1, "a tap casts it anyway")
	assert_true(weak["hp"] < 50.0 or not c.enemies.has(weak))
	assert_false(c.request_cast("lunge"), "on cooldown now")


func test_a_tap_casts_an_area_skill_on_one_enemy() -> void:
	var c := _combat("cleave")
	_enemy(c, 5000.0, 60.0)
	assert_eq(_casts(_cast(c)), 0, "(held for 2+ enemies)")
	assert_true(c.request_cast("cleave"))
	assert_eq(_casts(_cast(c)), 1)


func test_a_tap_needs_something_to_do() -> void:
	var c := _combat("rend")
	assert_false(c.request_cast("rend"), "no enemy in sight")
	_enemy(c, 5000.0, 60.0)
	c.skills[0]["cd"] = 1.0
	assert_false(c.request_cast("rend"), "on cooldown")
	assert_false(c.request_cast("cleave"), "not equipped")
	var passive := _combat("heavy_blow")
	_enemy(passive, 5000.0, 60.0)
	assert_false(passive.request_cast("heavy_blow"), "passives don't cast")
	var heal := _combat("second_wind")
	_enemy(heal, 50.0, 60.0)
	assert_false(heal.request_cast("second_wind"), "unhurt: nothing to do")
	heal.hero_hp = 900.0
	assert_true(heal.request_cast("second_wind"), "a little hurt: a tap heals")
	_cast(heal)
	assert_near(heal.hero_hp, 1000.0, 0.001)
	var moonwell := _combat("moonwell")
	_enemy(moonwell, 5000.0, 60.0)
	assert_false(moonwell.request_cast("moonwell"), "no other skill waiting")


func test_a_tap_lasts_one_step() -> void:
	var c := _combat("shoulder_bash") # AUTO has no use for it on a weak one
	_enemy(c, 50.0, Combat.ATTACK_RANGE)
	assert_true(c.request_cast("shoulder_bash"))
	c.enemies.clear()
	_cast(c) # nothing in sight when it came to cast
	_enemy(c, 50.0, Combat.ATTACK_RANGE)
	assert_eq(_casts(_cast(c)), 0, "the tap doesn't wait around")


func test_auto_off_casts_only_on_a_tap() -> void:
	var c := _combat("lunge")
	_enemy(c, 1e6, 10.0)
	var manual := PlayerState.new()
	manual.settings["auto_skills"] = false
	var events: Array[Dictionary] = []
	c._cast_skills(manual, _rng(), events)
	assert_eq(_casts(events), 0, "AUTO off: a ready skill waits")
	assert_true(c.request_cast("lunge"))
	c._cast_skills(manual, _rng(), events)
	assert_eq(_casts(events), 1, "a tap still casts")


func test_auto_is_on_for_new_and_old_saves() -> void:
	assert_true(PlayerState.new_game().settings["auto_skills"])
	var d := PlayerState.new_game().to_dict()
	d["settings"].erase("auto_skills")
	assert_true(PlayerState.from_dict(d).settings["auto_skills"], "a save from before the switch keeps auto casting")
	var off := PlayerState.new_game()
	off.settings["auto_skills"] = false
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(off.to_dict())))
	assert_false(back.settings["auto_skills"], "the switch is saved")
