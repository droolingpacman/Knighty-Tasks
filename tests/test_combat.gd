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


## A hero that kills any normal enemy in one hit.
func _strong(s: PlayerState) -> Combat:
	var st := Stats.compute(s)
	st["atk"] = 1e9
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
	var c := _strong(s)
	c.stats["atk_speed"] = 5.0 # quick enough for a whole pack
	var stopped := [0]
	var tl := _timeline(c, s, 12, func(cb: Combat): if not cb.running: stopped[0] += 1)
	assert_eq(stopped[0], 0, "(never stops)")
	assert_true(_times(tl, "kill").size() >= 4)
	assert_eq(_times(tl, "hero_hit").size(), 0, "(they die before they can strike)")


func test_a_tough_enemy_strikes_before_the_second_blow() -> void:
	var s := PlayerState.new() # a fresh hero needs two hits on stage 1-1
	var c := Combat.new(Stats.compute(s))
	var reached := [-1.0]
	var t := [0.0]
	var tl := _timeline(c, s, 6, func(cb: Combat):
		t[0] += 1.0 / 60.0 # in step with the timeline's clock
		if reached[0] < 0.0 and not cb.running:
			reached[0] = t[0])
	var hits := _times(tl, "hero_hit")
	assert_true(hits.size() > 0, "(it gets a blow in)")
	assert_near(hits[0] - reached[0], Combat.ENEMY_FIRST_STRIKE, 2.0 / 60.0, "(first blow soon after reaching him)")
	assert_true(hits[0] < _times(tl, "kill")[0], "(before he finishes it off)")


func test_hero_stops_for_tougher_enemies() -> void:
	var s := PlayerState.new() # a fresh hero needs two hits on stage 1-1
	var c := Combat.new(Stats.compute(s))
	var stopped := [0]
	_timeline(c, s, 6, func(cb: Combat): if not cb.running: stopped[0] += 1)
	assert_true(stopped[0] > 0)


func test_enemies_come_in_packs_at_one_per_spawn_gap() -> void:
	var s := PlayerState.new()
	s.kills = Balance.KILLS_PER_STAGE # farming: no cap from the stage's kills
	var c := _strong(s)
	var most := [0]
	var kills := _times(_timeline(c, s, 60, func(cb: Combat): most[0] = maxi(most[0], cb.enemies.size())), "kill")
	var cross: float = (Combat.SPAWN_X - Combat.ATTACK_RANGE) / (Combat.RUN_SPEED + Combat.ENEMY_WALK)
	assert_true(cross > 1.0 and cross < 2.5, "(an enemy is on screen for a moment before it arrives)")
	assert_near(kills[0], cross, 0.1)
	assert_true(most[0] >= Combat.PACK[0], "(several on the field at once)")
	assert_near(kills.size(), 60.0 / Combat.SPAWN_GAP, 3.0)


## Standing ready for the whole walk-in would take this long; charging is much quicker.
const STAND_AND_WAIT := (Combat.SPAWN_X - Combat.ATTACK_RANGE) / Combat.BOSS_WALK


## Counts frames where the hero stands still with a boss or the Trial rival out of reach.
func _stood_still(cb: Combat, stood: Array) -> void:
	if (cb.boss_active or cb.trial_active) and not cb.enemies.is_empty() and not cb.running \
			and cb.enemies[0]["x"] > Combat.ATTACK_RANGE:
		stood[0] += 1


func test_hero_charges_to_meet_the_boss() -> void:
	var s := _auto()
	s.kills = Balance.KILLS_PER_STAGE
	var c := _strong(s)
	var stood := [0]
	var tl := _timeline(c, s, 4, _stood_still.bind(stood))
	var spawned: Array = _times(tl, "boss_spawned")
	assert_eq(spawned.size(), 1)
	assert_eq(stood[0], 0, "(never stands still while the boss is out of reach)")
	var hits: Array = _times(tl, "hit")
	assert_true(hits.size() > 0)
	assert_true(hits[0] - spawned[0] < STAND_AND_WAIT * 0.5, "(meets it well before it could stride in)")


func test_hero_charges_to_meet_the_trial_rival() -> void:
	var s := _auto()
	s.best_stage = Promotion.required_stage(s.rank + 1)
	var c := _strong(s)
	c.request_trial()
	var stood := [0]
	var tl := _timeline(c, s, 4, _stood_still.bind(stood))
	var spawned: Array = _times(tl, "trial_spawned")
	assert_eq(spawned.size(), 1)
	assert_eq(stood[0], 0, "(runs at the rival rather than waiting)")
	var hits: Array = _times(tl, "hit")
	assert_true(hits.size() > 0)
	assert_true(hits[0] - spawned[0] < STAND_AND_WAIT * 0.5)


func test_seconds_per_kill_never_beats_the_spawn_gap() -> void:
	var st := Stats.compute(PlayerState.new())
	st["dps"] = 1e12
	assert_near(Combat.seconds_per_kill(st, 0), Combat.SPAWN_GAP, 0.001)
	st["dps"] = 1.0
	assert_true(Combat.seconds_per_kill(st, 0) > Combat.SPAWN_GAP)


func test_a_new_stage_sends_a_pack_at_once() -> void:
	var s := PlayerState.new()
	s.best_stage = 5
	var c := Combat.new(Stats.compute(s))
	c.step(0.1, s, _rng()) # first pack spawns and starts its timer
	c.go_to_stage(s, 3)
	c.step(0.1, s, _rng())
	assert_false(c.enemies.is_empty(), "(no wait on an empty road)")
