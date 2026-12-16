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


func test_fresh_hero_clears_first_stage() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 120)
	assert_true(_count(events, "stage_clear") >= 1, "(cleared stage 1-1)")
	assert_true(s.stage >= 1)
	assert_true(s.gold > 0)
	assert_true(s.currencies["ingots"] > 0, "(first-clear reward)")


func test_kills_needed_before_boss() -> void:
	var s := PlayerState.new()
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
	var s := PlayerState.new()
	s.stage = 40 # far too hard for a fresh hero
	s.kills = Balance.KILLS_PER_STAGE
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 40)
	assert_true(_count(events, "boss_failed") >= 1)
	assert_eq(s.stage, 40, "(did not advance)")


func test_farming_mode_waits_for_request() -> void:
	var s := PlayerState.new()
	s.settings["auto_boss"] = false
	s.stage = 40
	s.kills = Balance.KILLS_PER_STAGE
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 40) # boss spawns once (kills were full), fails, then farming starts
	assert_true(c.farming)
	var events := _run(c, s, 10)
	assert_eq(_count(events, "boss_spawned"), 0, "(no boss until requested)")
	c.request_boss()
	events = _run(c, s, 10)
	assert_eq(_count(events, "boss_spawned"), 1)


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
