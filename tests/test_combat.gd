extends TestCase


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


## Runs the simulation for `seconds` in 1/30 s steps, returning all events.
func _run(combat: Combat, state: PlayerState, seconds: float) -> Array:
	var rng := _rng()
	var events := []
	for i in int(seconds * 30):
		events.append_array(combat.step(1.0 / 30.0, state, rng))
	return events


func _count(events: Array, type: String) -> int:
	return events.filter(func(e): return e["type"] == type).size()


## A save with auto-boss on, as the tests that need the boss to come by itself use.
func _auto() -> PlayerState:
	var s := PlayerState.new()
	s.settings["auto_boss"] = true
	return s


func test_fresh_hero_clears_first_stage() -> void:
	var s := _auto()
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 120)
	assert_true(_count(events, "stage_clear") >= 1, "(cleared stage 1-1)")
	assert_true(s.stage >= 1)
	assert_true(s.gold > 0)
	assert_true(s.currencies["ingots"] > 0, "(first-clear reward)")


func test_auto_boss_needs_a_whole_lap() -> void:
	var s := _auto()
	var c := Combat.new(Stats.compute(s))
	var before := {"kill": 0, "wave_cleared": 0, "chest_opened": 0}
	var boss := false
	for e in _run(c, s, 120):
		if e["type"] == "boss_spawned":
			boss = true
			break
		if before.has(e["type"]):
			before[e["type"]] += 1
	assert_true(boss)
	assert_eq(before, {"kill": Balance.WAVES * Balance.wave_size(0), "wave_cleared": Balance.WAVES, "chest_opened": 1})

func test_weak_hero_fails_boss_and_owes_another_lap() -> void:
	var s := _auto()
	s.stage = 40 # far too hard for a fresh hero
	s.best_stage = 40
	s.lap_done = true
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 40)
	assert_eq(_count(events, "boss_failed"), 1)
	assert_false(s.lap_done, "(a whole lap before the next try)")
	assert_eq(s.stage, 40, "(did not advance)")


func test_auto_boss_is_off_for_new_games() -> void:
	assert_false(PlayerState.new_game().settings["auto_boss"])


func test_boss_waits_for_challenge() -> void:
	var s := PlayerState.new() # auto-boss off
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 90)
	assert_true(s.lap_done, "(a lap is done)")
	assert_eq(_count(events, "boss_spawned"), 0, "(no boss until challenged)")
	assert_true(_count(events, "wave_cleared") > Balance.WAVES, "(keeps farming after the lap)")
	assert_true(c.can_challenge())
	c.request_boss()
	assert_false(c.can_challenge(), "(button hides once tapped)")
	events = _run(c, s, 40)
	assert_eq(_count(events, "boss_spawned"), 1)
	assert_eq(s.stage, 1, "(beat the first boss; the next one waits for its own challenge)")
	assert_false(s.lap_done)
	assert_true(s.waves > 0, "(fighting on the new stage)")

func test_challenge_at_any_time() -> void:
	for auto in [false, true]:
		var s := _auto() if auto else PlayerState.new()
		var c := Combat.new(Stats.compute(s))
		assert_true(c.can_challenge(), "(no lap needed, auto-boss %s)" % auto)
		c.request_boss()
		var events := _run(c, s, 3)
		assert_eq(_count(events, "boss_spawned"), 1, "(the boss comes before any lap is done)")


func test_failed_challenge_keeps_farming() -> void:
	var s := PlayerState.new()
	s.stage = 40
	s.best_stage = 40
	s.waves = 7
	s.lap_done = true
	var c := Combat.new(Stats.compute(s))
	c.request_boss()
	var events := _run(c, s, 40)
	assert_eq(_count(events, "boss_failed"), 1)
	assert_true(s.lap_done, "(the lap stays done)")
	assert_eq(s.waves, 7, "(and he's back at the wave he left)")
	events = _run(c, s, 10)
	assert_eq(_count(events, "boss_spawned"), 0, "(no retry until challenged again)")
	assert_true(c.can_challenge())


func test_go_to_stage() -> void:
	var s := PlayerState.new()
	s.stage = 25
	s.best_stage = 25
	s.waves = 7
	s.lap_done = true
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 2)
	assert_true(c.go_to_stage(s, 12), "(back to a cleared stage)")
	assert_eq(s.stage, 12)
	assert_eq(s.waves, 0, "(starts the stage afresh)")
	assert_false(s.lap_done)
	assert_true(c.enemies.is_empty())
	assert_eq(s.best_stage, 25, "(the deepest stage is kept)")
	assert_true(c.go_to_stage(s, 25), "(back to the front)")
	assert_false(c.go_to_stage(s, 26), "(not past the deepest stage)")
	assert_false(c.go_to_stage(s, -1))
	assert_eq(s.stage, 25)


func test_go_to_stage_drops_a_boss_fight() -> void:
	var s := _auto()
	s.stage = 40
	s.best_stage = 40
	s.lap_done = true
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 1)
	assert_true(c.boss_active)
	assert_true(c.go_to_stage(s, 3))
	assert_false(c.boss_active)
	assert_true(c.enemies.is_empty())


func test_no_travel_during_a_trial() -> void:
	var s := PlayerState.new()
	s.stage = 10
	s.best_stage = 10
	var c := Combat.new(Stats.compute(s))
	c.trial_active = true
	assert_false(c.go_to_stage(s, 2))
	assert_eq(s.stage, 10)


func test_replayed_boss_moves_on_without_first_clear_reward() -> void:
	var s := _auto()
	s.best_stage = 30
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 120)
	assert_true(s.stage >= 1, "(beat stage 1-1 again)")
	assert_eq(s.currencies["ingots"], 0, "(already cleared: no first-clear reward)")
	assert_eq(s.best_stage, 30)


func test_hero_runs_when_no_enemy_in_range() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	c.step(0.1, s, _rng())
	assert_true(c.running)
	assert_true(c.distance > 0.0)


func test_offline_gold_is_capped() -> void:
	var st := Stats.compute(PlayerState.new())
	var hour := Combat.offline_gold(st, 0, 3600)
	assert_true(hour > 0)
	assert_eq(Combat.offline_gold(st, 0, 100 * 3600), Combat.offline_gold(st, 0, Balance.OFFLINE_CAP_HOURS * 3600))


## A hero that kills any normal enemy in one hit.
func _strong(s: PlayerState) -> Combat:
	var st := Stats.compute(s)
	st["atk"] = 1e30
	st["hp"] = 1e30
	return Combat.new(st)


## Steps the simulation at 60 fps, returning [time, event] pairs.
func _timeline(c: Combat, s: PlayerState, seconds: float, check := Callable()) -> Array:
	var rng := _rng()
	var out := []
	var dt := 1.0 / 60.0
	for i in int(seconds * 60):
		for e in c.step(dt, s, rng):
			out.append([(i + 1) * dt, e])
		if check.is_valid():
			check.call(c)
	return out


func _times(timeline: Array, type: String) -> Array:
	return timeline.filter(func(p): return p[1]["type"] == type).map(func(p): return p[0])


func test_swing_lands_after_its_windup() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	var tl := _timeline(c, s, 5)
	var swings := tl.filter(func(p): return p[1]["type"] == "swing")
	assert_true(swings.size() >= 2)
	var first: Dictionary = swings[0][1]
	assert_near(first["windup"], Combat.SWING_WINDUP, 0.001)
	var hit: Array = tl.filter(func(p): return p[1]["type"] == "hit")[0]
	assert_eq(hit[1]["enemy"], first["enemy"], "(the swing's target takes the hit)")
	assert_near(hit[0] - swings[0][0], first["windup"], 1.0 / 60.0 + 0.001)


func test_fast_attacks_shorten_the_windup() -> void:
	var s := PlayerState.new()
	var st := Stats.compute(s)
	st["atk_speed"] = 5.0
	var c := Combat.new(st)
	var swing: Dictionary = _timeline(c, s, 3).filter(func(p): return p[1]["type"] == "swing")[0][1]
	assert_near(swing["windup"], Combat.WINDUP_SHARE / 5.0, 0.001)


func test_hero_runs_through_one_hit_enemies() -> void:
	var s := PlayerState.new()
	s.stage = 160 # a long line
	var c := _strong(s)
	c.stats["atk_speed"] = 5.0 # quicker than he runs from one to the next
	var stopped := [0]
	var tl := _timeline(c, s, 12, func(cb: Combat): if not cb.running: stopped[0] += 1)
	assert_eq(stopped[0], 0, "(never stops)")
	assert_true(_times(tl, "kill").size() >= Balance.wave_size(160))
	assert_eq(_times(tl, "hero_hit").size(), 0, "(they die before they can strike)")
	assert_near(c.distance, 12.0 * Combat.RUN_SPEED, 0.01, "(half a screen a second, whatever the stage)")

func test_a_tough_enemy_strikes_before_the_second_blow() -> void:
	var s := PlayerState.new() # a fresh hero needs a few hits on stage 1-1
	var c := Combat.new(Stats.compute(s))
	var reached := [-1.0]
	var t := [0.0]
	var tl := _timeline(c, s, 8, func(cb: Combat):
		t[0] += 1.0 / 60.0 # in step with the timeline's clock
		if reached[0] < 0.0 and not cb.running:
			reached[0] = t[0])
	var hits := _times(tl, "hero_hit")
	assert_true(hits.size() > 0, "(it gets a blow in)")
	assert_near(hits[0] - reached[0], Combat.ENEMY_FIRST_STRIKE, 2.0 / 60.0, "(first blow soon after he gets to it)")
	assert_true(hits[0] < _times(tl, "kill")[0], "(before he finishes it off)")

func test_hero_stops_for_tougher_enemies() -> void:
	var s := PlayerState.new() # a fresh hero needs a few hits on stage 1-1
	var c := Combat.new(Stats.compute(s))
	var stopped := [0]
	_timeline(c, s, 6, func(cb: Combat): if not cb.running: stopped[0] += 1)
	assert_true(stopped[0] > 0)


func test_a_wave_is_a_line_that_stands_and_waits() -> void:
	var s := PlayerState.new()
	s.stage = 40
	var c := Combat.new(Stats.compute(s))
	c.step(0.0, s, _rng())
	assert_eq(c.enemies.size(), Balance.wave_size(40), "(all of it on the road at once)")
	for i in c.enemies.size():
		assert_near(c.enemies[i]["x"], Combat.SPAWN_X + i * Combat.SPACING, 0.001)
	var from: Array = c.enemies.map(func(e): return e["x"])
	for i in 30:
		c.step(1.0 / 60.0, s, _rng())
	for i in c.enemies.size():
		assert_near(from[i] - c.enemies[i]["x"], c.distance, 0.001, "(only he moves)")


func test_the_next_wave_comes_after_a_short_empty_road() -> void:
	var s := PlayerState.new()
	s.stage = 40
	var c := _strong(s)
	var wrong := [0]
	var tl := _timeline(c, s, 40, func(cb: Combat):
		if cb.enemies.size() > Balance.wave_size(40):
			wrong[0] += 1)
	assert_eq(wrong[0], 0, "(never two waves on the road)")
	var cleared := _times(tl, "wave_cleared")
	assert_true(cleared.size() >= 3)
	var next: Array = _times(tl, "hit").filter(func(t): return t > cleared[0])
	assert_near(next[0] - cleared[0], (Combat.SPAWN_X - Combat.ATTACK_RANGE) / Combat.RUN_SPEED, 0.05)
	assert_eq(_times(tl, "kill").filter(func(t): return t <= cleared[0]).size(), Balance.wave_size(40))


func test_wave_sizes_belong_to_the_stage() -> void:
	# As the player counts them, from 1: [first stage, last stage, fewest, most].
	for span in [[1, 10, 1, 3], [11, 30, 3, 4], [31, 60, 5, 5], [61, 100, 6, 8], [101, 120, 10, 10], [121, 150, 12, 16], [151, 151, 18, 18], [151, 400, 6, 18]]:
		var seen := []
		for stage in range(span[0], span[1] + 1):
			seen.append(Balance.wave_size(stage - 1))
		assert_eq([seen.min(), seen.max()], [span[2], span[3]], "stages %d to %d" % [span[0], span[1]])
	var changes := 0
	for stage in range(Balance.WAVE_LATE, Balance.WAVE_LATE + 40):
		changes += int(Balance.wave_size(stage) != Balance.wave_size(stage + 1))
	assert_eq(changes, 40 / Balance.WAVE_HOLD, "(late sizes hold for a few stages at a time)")


func test_a_wave_shares_its_health_blows_and_pay() -> void:
	for stage in [0, 25, 155, 163]:
		var s := PlayerState.new()
		s.stage = stage
		var c := Combat.new(Stats.compute(s))
		c.step(0.0, s, _rng())
		var sum := {"hp": 0.0, "atk": 0.0, "gold": 0.0, "exp": 0.0}
		for e in c.enemies:
			for key in sum:
				sum[key] += e[key]
		assert_near(sum["hp"] / Balance.wave_hp(stage), 1.0, 0.001)
		assert_near(sum["atk"] / Balance.wave_atk(stage), 1.0, 0.001)
		assert_near(sum["gold"] / (Balance.enemy_gold(stage) * Balance.wave_pay(stage)), 1.0, 0.001)
		assert_near(sum["exp"] / (Balance.kill_exp(stage) * Balance.wave_pay(stage)), 1.0, 0.001)


func test_a_wave_waits_for_a_fallen_knight() -> void:
	var s := PlayerState.new()
	s.stage = 60 # far too hard for a fresh hero
	var c := Combat.new(Stats.compute(s))
	var tl := _timeline(c, s, 1.5)
	c.enemies[0]["hp"] -= 1.0
	var left: Array = c.enemies.map(func(e): return [e["id"], e["hp"]])
	c.hero_hp = 0.01
	while c.dead_timer <= 0.0 and tl.size() < 1000:
		tl.append_array(_timeline(c, s, 1.0 / 60.0))
		left = c.enemies.map(func(e): return [e["id"], e["hp"]])
	assert_true(c.dead_timer > 0.0, "(he falls)")
	assert_true(left.size() > 0)
	while c.dead_timer > 0.0:
		_timeline(c, s, 1.0 / 60.0)
	assert_eq(c.enemies.map(func(e): return [e["id"], e["hp"]]), left, "(what's left of the wave is still there)")
	assert_eq(c.hero_hp, c.stats["hp"])
	assert_near(c.enemies[0]["attack_cd"], Combat.ENEMY_FIRST_STRIKE, 0.02, "(and it doesn't strike him as he gets up)")


## Standing ready for the whole walk-in would take this long; charging is much quicker.
const STAND_AND_WAIT := (Combat.SPAWN_X - Combat.ATTACK_RANGE) / Combat.BOSS_WALK


## Counts frames where the hero stands still with a boss or the Trial monster out of reach.
func _stood_still(cb: Combat, stood: Array) -> void:
	if (cb.boss_active or cb.trial_active) and not cb.enemies.is_empty() and not cb.running \
			and cb.enemies[0]["x"] > Combat.ATTACK_RANGE:
		stood[0] += 1


func test_hero_charges_to_meet_the_boss() -> void:
	var s := _auto()
	s.lap_done = true
	var c := _strong(s)
	var stood := [0]
	var tl := _timeline(c, s, 4, _stood_still.bind(stood))
	var spawned: Array = _times(tl, "boss_spawned")
	assert_eq(spawned.size(), 1)
	assert_eq(stood[0], 0, "(never stands still while the boss is out of reach)")
	var hits: Array = _times(tl, "hit")
	assert_true(hits.size() > 0)
	assert_true(hits[0] - spawned[0] < STAND_AND_WAIT * 0.5, "(meets it well before it could stride in)")


func test_hero_charges_to_meet_the_trial_monster() -> void:
	var s := _auto()
	s.best_stage = Promotion.required_stage(s.rank + 1)
	var c := _strong(s)
	c.request_trial()
	var stood := [0]
	var tl := _timeline(c, s, 7, func(cb): if cb.intro <= 0.0 and cb.thrown <= 0.0: _stood_still(cb, stood))
	var spawned: Array = _times(tl, "trial_spawned")
	assert_eq(spawned.size(), 1)
	assert_eq(stood[0], 0, "(runs at the monster rather than waiting)")
	var hits: Array = _times(tl, "hit")
	assert_true(hits.size() > 0)
	assert_true(hits[0] - spawned[0] > Combat.INTRO_TIME, "(its entrance comes first)")
	assert_true(hits[0] - spawned[0] - Combat.INTRO_TIME < 1.0)


func test_a_wave_takes_as_long_as_its_health_or_his_swings() -> void:
	var st := Stats.compute(PlayerState.new())
	st["skills"] = []
	var walk := (Combat.SPAWN_X - Combat.ATTACK_RANGE) / Combat.RUN_SPEED
	var size := Balance.wave_size(155)
	st["atk"] = 1e30
	assert_true(Combat.seconds_per_wave(st, 155) >= walk + (size - 1) / st["atk_speed"], "(a swing each at least)")
	assert_true(Combat.seconds_per_wave(st, 155) <= walk + size * 1.5 / st["atk_speed"])
	st["atk"] = Balance.wave_hp(155) / size / 50.0
	st["crit_rate"] = 0.0
	assert_near(Combat.seconds_per_wave(st, 155), walk + size * 50.0 / st["atk_speed"], size, "(fifty swings each)")


func test_swings_to_kill_counts_the_waste() -> void:
	assert_near(Stats.swings_to_kill(0.2, 0.0, 2.0), 1.0, 0.001, "(never less than one)")
	assert_near(Stats.swings_to_kill(3.5, 0.0, 2.0), 4.0, 0.001, "(the last blow is partly wasted)")
	assert_near(Stats.swings_to_kill(2.0, 0.5, 10.0), 1.5, 0.001, "(the first crit fells it, or the second blow)")
	assert_near(Stats.swings_to_kill(1000.0, 0.5, 3.0), 500.6, 0.05, "(with much health to go, nearly none is)")
	assert_near(Stats.swings_to_kill(390.0, 0.5, 400.0), 2.0, 0.05, "(one crit fells it)")
	assert_near(Stats.swings_to_kill(410.0, 0.5, 400.0), 3.95, 0.1, "(a little more health takes two)")

func test_a_new_stage_sends_a_wave_at_once() -> void:
	var s := PlayerState.new()
	s.best_stage = 5
	var c := Combat.new(Stats.compute(s))
	c.step(0.1, s, _rng()) # the first wave is out
	c.go_to_stage(s, 3)
	c.step(0.1, s, _rng())
	assert_false(c.enemies.is_empty(), "(no wait on an empty road)")


# --- Laps: a chest, a fade and a fresh start ------------------------------------

func _first(tl: Array, type: String) -> Array:
	for p in tl:
		if p[1]["type"] == type:
			return p
	return []


func test_a_lap_ends_with_a_chest_then_resets() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	var tl := _timeline(c, s, 40)
	var kills: Array = _times(tl, "kill")
	var spawned: Array = _first(tl, "chest_spawned")
	var opened: Array = _first(tl, "chest_opened")
	var reset: Array = _first(tl, "run_reset")
	assert_false(spawned.is_empty(), "(a chest after the lap's waves)")
	assert_true(kills.filter(func(t): return t < spawned[0]).size() == Balance.WAVES * Balance.wave_size(0))
	assert_false(opened.is_empty(), "(the knight opens it)")
	assert_near(opened[1]["gold"], Balance.enemy_gold(0) * Balance.wave_pay(0) * Balance.CHEST_WAVES * c.stats["gold_find"], 0.001)
	assert_near(opened[1]["exp"], Balance.kill_exp(0) * Balance.wave_pay(0) * Balance.CHEST_WAVES * c.stats["exp_find"], 0.001)
	assert_false(reset.is_empty())
	assert_near(reset[0] - opened[0], Combat.RUN_LINGER + Combat.FADE_TIME * 0.5, 0.05, "(then the fade)")
	assert_eq(kills.filter(func(t): return t > opened[0] and t < reset[0]).size(), 0, "(no fighting meanwhile)")
	assert_true(kills.filter(func(t): return t > reset[0]).size() > 0, "(the next lap starts)")
	var gap: int = _times(tl, "chest_spawned").size() - _times(tl, "chest_opened").size()
	assert_true(gap == 0 or gap == 1, "(each chest is opened once; the last may still be on the road)")
	assert_eq(s.stage, 0, "(farming the same stage)")


func test_chest_gold_is_paid_once() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	var gold_at_open := [-1.0]
	var tl := _timeline(c, s, 40, func(cb: Combat):
		if gold_at_open[0] < 0.0 and cb.fade_timer > 0.0:
			gold_at_open[0] = s.gold)
	var paid := 0.0
	for p in tl:
		if p[1]["type"] in ["kill", "chest_opened"] and p[0] <= _first(tl, "chest_opened")[0]:
			paid += p[1]["gold"]
	assert_near(gold_at_open[0], paid, 0.001)


func test_reset_refills_hp_and_keeps_cooldowns() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	c.skills = [{"id": "rend", "level": 1, "cd": 100.0}]
	c.buffs = [{"id": "battle_cry", "stat": "atk", "value": 0.1, "time": 100.0}]
	var rng := _rng()
	var t := 0.0
	var reset := false
	while t < 40.0 and not reset:
		if c.fade_timer > 0.0:
			c.hero_hp = 1.0 # hurt just before the reset
		for e in c.step(1.0 / 60.0, s, rng):
			reset = reset or e["type"] == "run_reset"
		t += 1.0 / 60.0
	assert_true(reset)
	assert_eq(c.hero_hp, c.stats["hp"], "(full HP)")
	assert_near(c.skills[0]["cd"], 100.0 - t, 0.05, "(the cooldown kept running)")
	assert_eq(c.buffs.size(), 1, "(buffs carry over)")


func test_fade_goes_to_black_at_the_reset() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	var darkest := [0.0]
	var at_reset := [-1.0]
	var rng := _rng()
	for i in 40 * 60:
		var before := c.fade_alpha()
		for e in c.step(1.0 / 60.0, s, rng):
			if e["type"] == "run_reset":
				at_reset[0] = maxf(before, c.fade_alpha())
		darkest[0] = maxf(darkest[0], c.fade_alpha())
		if at_reset[0] >= 0.0 and c.fade_timer <= 0.0:
			break
	assert_near(at_reset[0], 1.0, 0.05, "(black when the road is cleared)")
	assert_near(darkest[0], 1.0, 0.05)
	assert_eq(c.fade_alpha(), 0.0, "(and back)")


func test_no_chest_after_a_boss() -> void:
	var s := _auto()
	s.lap_done = true
	var c := _strong(s)
	var tl := _timeline(c, s, 6)
	var clear: Array = _first(tl, "stage_clear")
	assert_false(clear.is_empty())
	var reset: Array = _first(tl, "run_reset")
	assert_false(reset.is_empty(), "(the win fades into a lap of the next stage)")
	assert_near(reset[0] - clear[0], Combat.RUN_LINGER + Combat.FADE_TIME * 0.5, 0.05)
	assert_eq(_times(tl, "chest_spawned").size(), 0)
	assert_eq(s.stage, 1, "(on the next stage)")


func test_challenge_cuts_in_on_a_wave() -> void:
	var s := PlayerState.new() # auto-boss off
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 4) # mid-wave, enemies on the road
	assert_false(c.enemies.is_empty())
	assert_true(c.can_challenge())
	c.request_boss()
	var tl := _timeline(c, s, 2)
	var reset: Array = _first(tl, "run_reset")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(boss.is_empty(), "(the boss comes at once)")
	assert_near(reset[0], Combat.FADE_TIME * 0.5, 0.05, "(after a quick fade)")
	assert_true(boss[0] >= reset[0])
	assert_eq(_times(tl, "chest_spawned").size(), 0, "(no chest on the way)")
	assert_eq(c.hero_hp, c.stats["hp"], "(the fight starts at full HP)")


func test_auto_boss_comes_after_the_first_laps_chest() -> void:
	var s := _auto()
	var c := _strong(s)
	var tl := _timeline(c, s, 40)
	var opened: Array = _first(tl, "chest_opened")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(opened.is_empty())
	assert_false(boss.is_empty())
	assert_true(opened[0] < boss[0], "(the lap's chest first, then the boss)")


## The lap goes on where it was after the game is closed: its last waves, its chest and then the boss.
func test_a_lap_goes_on_after_a_restart() -> void:
	var s := _auto()
	s.waves = Balance.WAVES - 2
	var c := _strong(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))))
	var tl := _timeline(c, s, 20)
	var opened: Array = _first(tl, "chest_opened")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(opened.is_empty())
	assert_false(boss.is_empty())
	assert_eq(_times(tl, "wave_cleared").filter(func(t): return t < opened[0]).size(), 2)
	assert_true(opened[0] < boss[0])


func test_the_chest_waits_after_a_restart() -> void:
	var s := PlayerState.new()
	s.waves = Balance.WAVES # closed between the last wave and the chest
	var tl := _timeline(_strong(s), s, 3)
	assert_eq(_times(tl, "chest_opened").size(), 1)
	assert_eq(_times(tl, "kill").size(), 0)


func test_travel_keeps_the_knights_hp() -> void:
	var s := PlayerState.new()
	s.best_stage = 5
	var c := Combat.new(Stats.compute(s))
	c.hero_hp = 1.0
	assert_true(c.go_to_stage(s, 3))
	assert_eq(c.hero_hp, 1.0, "(no healing by travelling)")


func test_a_lost_boss_fades_back_into_the_lap() -> void:
	var s := PlayerState.new()
	s.stage = 40 # far too hard for a fresh hero
	s.best_stage = 40
	var c := Combat.new(Stats.compute(s))
	c.request_boss()
	var tl := _timeline(c, s, 40)
	var failed: Array = _first(tl, "boss_failed")
	assert_false(failed.is_empty())
	var resets: Array = _times(tl, "run_reset").filter(func(t): return t >= failed[0])
	assert_false(resets.is_empty(), "(a fade after the loss)")
	var revived: Array = _times(tl, "hero_revived").filter(func(t): return t >= failed[0])
	if failed[1]["reason"] == "defeat":
		assert_near(resets[0], revived[0], 0.05, "(black just as the knight gets up)")
	assert_eq(_times(tl, "chest_spawned").size(), 0)


## A knight of roughly the year's `day`, on the stage he'd farm then.
func _typical(stage: int, atk_hits: float, speed: float, crit: float, crit_dmg: float, ids: Array) -> Array:
	var s := PlayerState.new()
	s.stage = stage
	s.best_stage = stage
	var st := Stats.compute(s)
	st["atk_speed"] = speed
	st["crit_rate"] = crit
	st["crit_dmg"] = crit_dmg
	st["atk"] = Balance.wave_hp(stage) / Balance.wave_size(stage) / atk_hits
	st["hp"] = 1e30
	st["skills"] = ids.map(func(id): return {"id": id, "level": 2})
	st["dps"] = Stats.estimated_dps(st)
	return [s, st]


## Offline earnings use the estimate, so it has to pay what the live laps do: early, in the middle and late.
func test_offline_estimate_matches_the_live_laps() -> void:
	for knight in [_typical(0, 4.0, 1.0, 0.05, 1.5, []), _typical(45, 6.0, 1.3, 0.12, 3.5, ["whirlwind", "second_wind"]),
			_typical(85, 10.0, 1.75, 0.22, 15.0, ["battle_tempo", "rend", "whirlwind"]),
			_typical(85, 10.0, 1.75, 0.22, 15.0, ["breakthrough", "battle_tempo", "rend"]),
			_typical(120, 12.0, 2.0, 0.3, 20.0, ["frenzy", "moonwell", "cinder_step"]),
			_typical(150, 25.0, 2.3, 0.38, 80.0, ["ember_wave", "bloodrite", "cinderbrand", "full_moon"]),
			_typical(222, 200.0, 2.58, 0.52, 400.0, ["void_rend", "abyssal_pact", "black_sun", "ember_wave", "bloodrite"]),
			_typical(222, 500.0, 2.58, 0.52, 400.0, ["frenzy", "heavy_blow", "battle_tempo", "moonwell", "bloodrite", "cinder_step"])]:
		var s: PlayerState = knight[0]
		var st: Dictionary = knight[1]
		var paid := 0.0
		for p in _timeline(Combat.new(st), s, 400):
			paid += p[1].get("exp", 0.0)
		var live: float = paid / Balance.kill_exp(s.stage) / st["exp_find"] / 400.0
		assert_near(live / Combat.farm_rate(st, s.stage), 1.0, 0.2, "(stage %d)" % s.stage)

func test_challenge_while_fading_in_starts_the_fight_without_a_second_fade() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	var rng := _rng()
	var reset := false
	for i in 40 * 60:
		for e in c.step(1.0 / 60.0, s, rng):
			reset = reset or e["type"] == "run_reset"
		if reset:
			break
	c.step(1.0 / 60.0, s, rng) # the new lap's wave comes behind the black
	assert_true(c.fade_alpha() > 0.5)
	c.request_boss()
	var last := c.fade_alpha()
	var brightened := false
	var resets := 0
	var boss := false
	for i in 60:
		for e in c.step(1.0 / 60.0, s, rng):
			resets += int(e["type"] == "run_reset")
			boss = boss or e["type"] == "boss_spawned"
		brightened = brightened or c.fade_alpha() > last + 0.001
		last = c.fade_alpha()
	assert_true(boss, "(the boss comes)")
	assert_eq(resets, 0, "(no second fade)")
	assert_false(brightened, "(the fade keeps clearing)")
	assert_true(c.boss_active and c.enemies.size() == 1, "(the wave made way for it)")


func test_a_bosss_third_blow_is_its_special_and_its_average_holds() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	var boss := c._make_enemy("old_tusker", 1e9, 10.0, 0.0, true)
	var dealt := 0.0
	var specials := []
	for i in Combat.SPECIAL_EVERY * 2:
		c.hero_hp = 1e9
		boss["attack_cd"] = 0.0
		var events: Array[Dictionary] = []
		c._enemy_attacks(0.0, boss, s, events, _rng_for_blows())
		var hit: Dictionary = events.filter(func(e): return e["type"] == "hero_hit")[0]
		dealt += hit["dmg"]
		specials.append(hit["special"])
	assert_eq(specials, [false, false, true, false, false, true])
	assert_near(dealt / specials.size(), 10.0, 0.001)
	assert_false(Combat.is_special(c._make_enemy("boar", 1.0, 1.0, 0.0, false).merged({"blows": 2}, true)), "only bosses")


func _rng_for_blows() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return rng
