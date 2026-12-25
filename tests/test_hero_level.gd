extends TestCase


func test_level_cost_only_rises() -> void:
	for level in range(1, 400):
		assert_true(Balance.exp_to_next(level + 1) > Balance.exp_to_next(level), "level %d" % level)


func test_kill_exp_grows_with_stage() -> void:
	assert_eq(Balance.kill_exp(0), Balance.EXP_BASE)
	assert_true(Balance.kill_exp(100) > Balance.kill_exp(99))


func test_one_big_gain_gives_several_levels() -> void:
	var s := PlayerState.new()
	var three := Balance.exp_to_next(1) + Balance.exp_to_next(2) + Balance.exp_to_next(3)
	assert_eq(HeroLevel.add_exp(s, three + 1.0), 3)
	assert_eq(s.hero_level, 4)
	assert_near(s.hero_exp, 1.0, 0.001, "the rest carries over")
	assert_eq(HeroLevel.add_exp(s, 0.0), 0)


func test_points_follow_the_level() -> void:
	var s := PlayerState.new()
	assert_eq(HeroLevel.points_free(s), 0, "level 1 has no points")
	s.hero_level = 6
	assert_eq(HeroLevel.points_free(s), 5)
	assert_eq(HeroLevel.spend(s, "might", 3), 3)
	assert_eq(HeroLevel.spend(s, "fortune", 10), 2, "only the free points")
	assert_eq(HeroLevel.spend(s, "fortitude"), 0)
	assert_eq(HeroLevel.points_free(s), 0)
	HeroLevel.reset(s)
	assert_eq(HeroLevel.points_free(s), 5, "reset gives every point back")
	assert_eq(HeroLevel.spend(s, "nonsense"), 0)


func test_attributes_raise_stats() -> void:
	var s := PlayerState.new()
	s.hero_level = 11
	var base := Stats.compute(s)
	HeroLevel.spend(s, "might", 5)
	HeroLevel.spend(s, "fortitude", 3)
	HeroLevel.spend(s, "fortune", 2)
	var st := Stats.compute(s)
	assert_near(st["atk"], base["atk"] * (1.0 + 5 * Balance.ATTRIBUTE_PCT["might"] / 100.0), 0.001)
	assert_near(st["hp"], base["hp"] * (1.0 + 3 * Balance.ATTRIBUTE_PCT["fortitude"] / 100.0), 0.001)
	assert_near(st["exp_find"], 1.0 + 2 * Balance.ATTRIBUTE_PCT["fortune"] / 100.0, 0.0001)
	assert_near(st["gold_find"], base["gold_find"] + 2 * Balance.ATTRIBUTE_PCT["fortune"] / 100.0, 0.0001)


func test_kills_give_exp_and_level_up() -> void:
	var s := PlayerState.new()
	s.stage = 3
	s.hero_exp = Balance.exp_to_next(1) - 1.0 # one kill away from level 2
	var c := Combat.new(Stats.compute(s))
	var rng := RandomNumberGenerator.new()
	var events: Array[Dictionary] = []
	for i in 200:
		events.append_array(c.step(0.1, s, rng))
	var kills := events.filter(func(e): return e["type"] == "kill")
	assert_true(kills.size() > 0, "the knight kills something in 20 s")
	assert_near(kills[0]["exp"], Balance.kill_exp(3) * Balance.wave_pay(3) / Balance.wave_size(3), 0.001)
	var ups := events.filter(func(e): return e["type"] == "level_up")
	assert_true(ups.size() > 0, "the first kill levels up")
	assert_eq(ups[-1]["level"], s.hero_level)


func test_task_exp_by_tier_from_the_deepest_stage() -> void:
	var s := PlayerState.new()
	s.best_stage = 40
	s.stage = 10 # farming lower doesn't shrink task EXP
	assert_eq(HeroLevel.task_exp(s, 0), Balance.TASK_EXP_KILLS[0] * Balance.kill_exp(40))
	assert_true(HeroLevel.task_exp(s, 2) > HeroLevel.task_exp(s, 1))
	assert_true(HeroLevel.task_exp(s, 1) > HeroLevel.task_exp(s, 0))


func test_offline_exp_is_capped() -> void:
	var st := Stats.compute(PlayerState.new())
	var hour := Combat.offline_exp(st, 5, 3600)
	assert_true(hour > 0.0)
	assert_eq(Combat.offline_exp(st, 5, 100 * 3600), Combat.offline_exp(st, 5, Balance.OFFLINE_CAP_HOURS * 3600))


func test_save_round_trip() -> void:
	var s := PlayerState.new_game()
	s.hero_level = 12
	s.hero_exp = 345.5
	HeroLevel.spend(s, "fortitude", 4)
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.hero_level, 12)
	assert_near(back.hero_exp, 345.5, 0.001)
	assert_eq(back.attributes["fortitude"], 4)


func test_old_save_starts_at_level_one() -> void:
	var d := PlayerState.new_game().to_dict()
	d.erase("hero_level")
	d.erase("exp")
	d.erase("attributes")
	var s := PlayerState.from_dict(d)
	assert_eq(s.hero_level, 1)
	assert_eq(s.hero_exp, 0.0)
	assert_eq(HeroLevel.points_spent(s), 0)


func test_overspent_save_is_reset() -> void:
	var d := PlayerState.new_game().to_dict()
	d["hero_level"] = 3
	d["attributes"] = {"might": 9}
	assert_eq(HeroLevel.points_free(PlayerState.from_dict(d)), 2)


func test_negative_points_in_a_save_are_reset() -> void:
	var d := PlayerState.new_game().to_dict()
	d["hero_level"] = 3
	d["attributes"] = {"might": -50}
	var s := PlayerState.from_dict(d)
	assert_eq(s.attributes["might"], 0)
	assert_eq(HeroLevel.points_free(s), 2, "no free points from a negative attribute")


func test_recommended_level_for_every_rank() -> void:
	assert_eq(Promotion.RECOMMENDED_LEVEL.size(), Promotion.RANKS.size())
	for r in range(1, Promotion.RANKS.size()):
		assert_true(Promotion.recommended_level(r) > Promotion.recommended_level(r - 1), "rank %d" % r)
