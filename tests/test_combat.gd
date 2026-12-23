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
	assert_true(c.can_challenge())
	c.request_boss()
	assert_false(c.can_challenge(), "(button hides once tapped)")
	events = _run(c, s, 40)
	assert_eq(_count(events, "boss_spawned"), 1)
	assert_eq(s.stage, 1, "(beat the first boss; the next one waits for its own challenge)")
	assert_true(s.kills > 0, "(fighting on the new stage)")


func test_challenge_at_any_time() -> void:
	for auto in [false, true]:
		var s := _auto() if auto else PlayerState.new()
		var c := Combat.new(Stats.compute(s))
		assert_eq(s.kills, 0)
		assert_true(c.can_challenge(), "(no kills needed, auto-boss %s)" % auto)
		c.request_boss()
		var events := _run(c, s, 3)
		assert_eq(_count(events, "boss_spawned"), 1, "(the boss comes before any run is done)")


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
	assert_true(c.can_challenge())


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
	var st := Stats.compute(s)
	assert_near(kills.size(), 60.0 * Balance.KILLS_PER_STAGE / Combat.seconds_per_run(st, 0), 2.0,
		"(a run's kills at one per spawn gap, then its chest and the fade)")


## Standing ready for the whole walk-in would take this long; charging is much quicker.
const STAND_AND_WAIT := (Combat.SPAWN_X - Combat.ATTACK_RANGE) / Combat.BOSS_WALK


## Counts frames where the hero stands still with a boss or the Trial monster out of reach.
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


func test_hero_charges_to_meet_the_trial_monster() -> void:
	var s := _auto()
	s.best_stage = Promotion.required_stage(s.rank + 1)
	var c := _strong(s)
	c.request_trial()
	var stood := [0]
	var tl := _timeline(c, s, 4, _stood_still.bind(stood))
	var spawned: Array = _times(tl, "trial_spawned")
	assert_eq(spawned.size(), 1)
	assert_eq(stood[0], 0, "(runs at the monster rather than waiting)")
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


# --- Runs: a chest, a fade and a fresh start ------------------------------------

func _first(tl: Array, type: String) -> Array:
	for p in tl:
		if p[1]["type"] == type:
			return p
	return []


func test_a_run_ends_with_a_chest_then_resets() -> void:
	var s := PlayerState.new()
	var c := _strong(s)
	var tl := _timeline(c, s, 40)
	var kills: Array = _times(tl, "kill")
	var spawned: Array = _first(tl, "chest_spawned")
	var opened: Array = _first(tl, "chest_opened")
	var reset: Array = _first(tl, "run_reset")
	assert_false(spawned.is_empty(), "(a chest after the run's kills)")
	assert_true(kills.filter(func(t): return t < spawned[0]).size() == Balance.KILLS_PER_STAGE)
	assert_false(opened.is_empty(), "(the knight opens it)")
	assert_near(opened[1]["gold"], Balance.enemy_gold(0) * Balance.CHEST_KILLS * c.stats["gold_find"], 0.001)
	assert_near(opened[1]["exp"], Balance.kill_exp(0) * Balance.CHEST_KILLS * c.stats["exp_find"], 0.001)
	assert_false(reset.is_empty())
	assert_near(reset[0] - opened[0], Combat.RUN_LINGER + Combat.FADE_TIME * 0.5, 0.05, "(then the fade)")
	assert_eq(kills.filter(func(t): return t > opened[0] and t < reset[0]).size(), 0, "(no fighting meanwhile)")
	assert_true(kills.filter(func(t): return t > reset[0]).size() > 0, "(the next run starts)")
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
	s.kills = Balance.KILLS_PER_STAGE
	var c := _strong(s)
	var tl := _timeline(c, s, 6)
	var clear: Array = _first(tl, "stage_clear")
	assert_false(clear.is_empty())
	var reset: Array = _first(tl, "run_reset")
	assert_false(reset.is_empty(), "(the win fades into a run)")
	assert_near(reset[0] - clear[0], Combat.RUN_LINGER + Combat.FADE_TIME * 0.5, 0.05)
	assert_eq(_times(tl, "chest_spawned").size(), 0)
	assert_eq(s.stage, 1, "(on the next stage)")


func test_challenge_cuts_the_run_short() -> void:
	var s := PlayerState.new() # auto-boss off
	var c := Combat.new(Stats.compute(s))
	_run(c, s, 4) # mid-run, enemies on the road
	assert_false(c.enemies.is_empty())
	assert_true(c.can_challenge())
	c.request_boss()
	var tl := _timeline(c, s, 2)
	var reset: Array = _first(tl, "run_reset")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(boss.is_empty(), "(the boss comes at once)")
	assert_near(reset[0], Combat.FADE_TIME * 0.5, 0.05, "(after a quick fade)")
	assert_true(boss[0] >= reset[0])
	assert_eq(_times(tl, "chest_spawned").size(), 0, "(no chest for a run cut short)")
	assert_eq(c.hero_hp, c.stats["hp"], "(the fight starts at full HP)")


func test_auto_boss_comes_after_the_first_runs_chest() -> void:
	var s := _auto()
	var c := _strong(s)
	var tl := _timeline(c, s, 40)
	var opened: Array = _first(tl, "chest_opened")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(opened.is_empty())
	assert_false(boss.is_empty())
	assert_true(opened[0] < boss[0], "(the run's chest first, then the boss)")


## The boss's kills are saved but a run starts afresh on each launch: with auto-boss on, a boss due
## partway through a run still waits for that run's chest.
func test_auto_boss_waits_for_the_chest_of_a_run_under_way() -> void:
	var s := _auto()
	s.kills = Balance.KILLS_PER_STAGE - 3 # carried over from the last launch
	var c := _strong(s)
	var tl := _timeline(c, s, 40)
	var opened: Array = _first(tl, "chest_opened")
	var boss: Array = _first(tl, "boss_spawned")
	assert_false(opened.is_empty())
	assert_false(boss.is_empty())
	assert_true(opened[0] < boss[0], "(the run's chest first, then the boss)")


func test_travel_keeps_the_knights_hp() -> void:
	var s := PlayerState.new()
	s.best_stage = 5
	var c := Combat.new(Stats.compute(s))
	c.hero_hp = 1.0
	assert_true(c.go_to_stage(s, 3))
	assert_eq(c.hero_hp, 1.0, "(no healing by travelling)")


func test_a_lost_boss_fades_back_into_a_run() -> void:
	var s := PlayerState.new()
	s.stage = 40 # far too hard for a fresh hero
	s.best_stage = 40
	s.kills = Balance.KILLS_PER_STAGE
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


func test_offline_estimate_matches_the_live_runs() -> void:
	for strong in [true, false]:
		var s := PlayerState.new()
		var st := Stats.compute(s)
		if strong:
			st["atk"] = 1e9
			st["dps"] = 1e9
		var c := Combat.new(st)
		var tl := _timeline(c, s, 300)
		var paid: float = _times(tl, "kill").size() + _times(tl, "chest_opened").size() * Balance.CHEST_KILLS
		assert_near(paid / 300.0, Combat.farm_rate(st, 0), Combat.farm_rate(st, 0) * 0.08)


func test_challenge_while_fading_in_starts_the_fight_without_a_second_fade() -> void:
	var s := PlayerState.new()
	s.kills = Balance.KILLS_PER_STAGE # the boss is open
	var c := _strong(s)
	var rng := _rng()
	var reset := false
	for i in 40 * 60:
		for e in c.step(1.0 / 60.0, s, rng):
			reset = reset or e["type"] == "run_reset"
		if reset:
			break
	c.step(1.0 / 60.0, s, rng) # the new run's pack comes behind the black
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
	assert_true(c.boss_active and c.enemies.size() == 1, "(the run's pack made way for it)")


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
