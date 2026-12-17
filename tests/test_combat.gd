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


func test_kills_needed_before_boss() -> void:
	var s := _auto()
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 120)
	var first_boss := -1
	var kills_before := 0
	for i in events.size():
		if events[i]["type"] == "boss_spawned":
			first_boss = i
			break
		if events[i]["type"] == "kill":
			kills_before += 1
	assert_true(first_boss > 0)
	assert_eq(kills_before, Balance.KILLS_PER_STAGE)


func test_weak_hero_fails_boss_and_resets_kills() -> void:
	var s := _auto()
	s.stage = 40 # far too hard for a fresh hero
	s.best_stage = 40
	s.kills = Balance.KILLS_PER_STAGE
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 40)
	assert_true(_count(events, "boss_failed") >= 1)
	assert_eq(s.stage, 40, "(did not advance)")


func test_auto_boss_is_off_for_new_games() -> void:
	assert_false(PlayerState.new_game().settings["auto_boss"])


func test_boss_waits_for_challenge() -> void:
	var s := PlayerState.new() # auto-boss off
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 90)
	assert_eq(s.kills, Balance.KILLS_PER_STAGE, "(kills done)")
	assert_eq(_count(events, "boss_spawned"), 0, "(no boss until challenged)")
	assert_true(_count(events, "kill") > Balance.KILLS_PER_STAGE, "(keeps farming after the kills are done)")
	assert_true(c.can_challenge(s))
	c.request_boss()
	assert_false(c.can_challenge(s), "(button hides once tapped)")
	events = _run(c, s, 40)
	assert_eq(_count(events, "boss_spawned"), 1)
	assert_eq(s.stage, 1, "(beat the first boss; the next one waits for its own challenge)")
	assert_true(s.kills > 0, "(fighting on the new stage)")


func test_challenge_needs_the_kills() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	c.request_boss()
	var events := _run(c, s, 3)
	assert_eq(_count(events, "boss_spawned"), 0)


func test_failed_challenge_keeps_farming() -> void:
	var s := PlayerState.new()
	s.stage = 40
	s.best_stage = 40
	s.kills = Balance.KILLS_PER_STAGE
	var c := Combat.new(Stats.compute(s))
	c.request_boss()
	var events := _run(c, s, 40)
	assert_eq(_count(events, "boss_failed"), 1)
	assert_eq(s.kills, Balance.KILLS_PER_STAGE, "(kills stay done)")
	events = _run(c, s, 10)
	assert_eq(_count(events, "boss_spawned"), 0, "(no retry until challenged again)")
	assert_true(c.can_challenge(s))


func test_go_to_stage() -> void:
	var s := PlayerState.new()
	s.stage = 25
	s.best_stage = 25
	s.kills = 7
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 2)
	assert_true(c.go_to_stage(s, 12), "(back to a cleared stage)")
	assert_eq(s.stage, 12)
	assert_eq(s.kills, 0, "(starts the stage afresh)")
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
	s.kills = Balance.KILLS_PER_STAGE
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
