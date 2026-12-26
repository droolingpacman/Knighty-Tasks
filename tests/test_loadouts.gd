extends TestCase
## The two sets of skills, Farming and Bosses: SkillBook, Combat and the save.


## A knight with six slots, Lunge for farming and Rend for bosses.
func _state() -> PlayerState:
	var s := PlayerState.new_game()
	s.rank = 11
	s.stage = 30
	s.best_stage = 30
	SkillBook.add_skill(s, "rend")
	s.skill_slots = ["lunge", "", "", "", "", ""]
	s.boss_slots = ["rend", "", "", "", "", ""]
	return s


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _ids(c: Combat) -> Array:
	return c.skills.map(func(sk): return sk["id"])


## Steps the fight until `type` comes, or 60 seconds have passed. Returns whether it came.
func _until(c: Combat, s: PlayerState, type: String) -> bool:
	var rng := _rng()
	for i in 1200:
		if c.step(0.05, s, rng).any(func(e): return e["type"] == type):
			return true
	return false


# --- The sets --------------------------------------------------------------------

func test_a_new_skill_fills_a_slot_of_both_sets() -> void:
	var s := PlayerState.new_game()
	assert_eq(s.skill_slots[0], "lunge")
	assert_eq(s.boss_slots[0], "lunge")


func test_the_sets_are_equipped_apart() -> void:
	var s := _state()
	assert_true(SkillBook.equip(s, 1, "rend"))
	assert_eq(SkillBook.active(s), ["lunge", "rend"])
	assert_eq(SkillBook.active(s, true), ["rend"], "(untouched)")
	assert_true(SkillBook.equip(s, 0, "lunge", true))
	SkillBook.unequip(s, 1)
	assert_eq(SkillBook.active(s), ["lunge"])
	assert_eq(SkillBook.active(s, true), ["lunge"])


func test_equip_best_suits_each_set_to_its_fight() -> void:
	var s := _state()
	s.rank = 7
	s.stage = 160
	for id in SkillDB.SKILLS:
		SkillBook.add_skill(s, id)
	SkillBook.equip_best(s)
	SkillBook.equip_best(s, true)
	var stats := Stats.compute(s)
	for boss in [false, true]:
		var set_now := SkillBook.active(s, boss)
		assert_eq(set_now.size(), 5)
		assert_false("void_heart" in set_now, "(it takes no slot)")
		assert_true(SkillBook.set_worth(s, stats, set_now, boss) >= SkillBook.set_worth(s, stats, SkillBook.active(s, not boss), boss),
			"each is worth the most in its own fight")
	assert_true(SkillBook.active(s) != SkillBook.active(s, true))


func test_what_keeps_him_standing_counts_against_a_boss() -> void:
	var s := _state()
	var plain := Stats.against_boss(Stats.compute(s))
	plain["regen"] = 0.0
	var atk: float = plain["hp"] / 10.0
	var bare := Stats.lasts(plain, atk, 100.0)
	assert_near(bare, 10.0, 0.01)
	for id in ["riposte", "second_wind", "vigil", "shoulder_bash"]:
		assert_true(Stats.lasts(plain.merged({"skills": [{"id": id, "level": 1}]}, true), atk, 100.0) > bare, id)
	assert_true(Stats.lasts(plain.merged({"skills": [{"id": "abyssal_pact", "level": 1}]}, true), atk, 100.0) < bare, "(it costs HP)")
	assert_near(Stats.lasts(plain, 0.0, 100.0), 100.0, 0.01, "(never more than the limit)")


# --- In the fight ----------------------------------------------------------------

func test_a_boss_brings_the_bosses_set_and_the_farming_set_comes_back() -> void:
	var s := _state()
	s.growth["atk"] = 20000
	var c := Combat.new(Stats.compute(s))
	assert_eq(_ids(c), ["lunge"])
	c.request_boss()
	assert_true(_until(c, s, "boss_spawned"))
	assert_eq(_ids(c), ["rend"])
	assert_true(c.boss_set)
	assert_true(_until(c, s, "stage_clear"))
	assert_true(_until(c, s, "run_reset"))
	assert_eq(_ids(c), ["lunge"], "back in the black after the fight")


func test_a_lost_trial_gives_the_farming_set_back() -> void:
	var s := _state()
	var c := Combat.new(Stats.compute(s))
	c.request_sparring(12)
	assert_true(_until(c, s, "trial_spawned"))
	assert_eq(_ids(c), ["rend"])
	c.hero_hp = 0.0
	c._check_fall(c.enemies[0], s, [])
	assert_true(_until(c, s, "run_reset"))
	assert_eq(_ids(c), ["lunge"])


func test_going_to_another_stage_ends_the_boss_fight_and_its_set() -> void:
	var s := _state()
	var c := Combat.new(Stats.compute(s))
	c.request_boss()
	assert_true(_until(c, s, "boss_spawned"))
	assert_true(c.go_to_stage(s, 3))
	assert_eq(_ids(c), ["lunge"])


func test_changing_sets_never_charges_a_skill() -> void:
	var s := _state()
	SkillBook.equip(s, 1, "lunge", true)
	var c := Combat.new(Stats.compute(s))
	c.skills[0]["cd"] = 4.0
	c.resting[0]["cd"] = 9.0
	c._use_set(true)
	assert_eq(_ids(c), ["rend", "lunge"])
	assert_near(c.skills[0]["cd"], 9.0, 0.001)
	assert_near(c.skills[1]["cd"], 4.0, 0.001, "(one that's in both sets keeps its cooldown)")
	c._use_set(false)
	assert_near(c.skills[0]["cd"], 4.0, 0.001)
	c.step(0.5, s, _rng())
	assert_near(c.resting[0]["cd"], 8.5, 0.001, "(the other set's run on)")
	c.set_stats(Stats.compute(s))
	assert_near(c.resting[0]["cd"], 8.5, 0.001, "(also when his stats change)")


func test_away_he_farms_with_the_farming_set() -> void:
	var s := _state()
	var before := Combat.offline_gold(Stats.compute(s), s.stage, 3600.0)
	s.boss_slots = ["", "", "", "", "", ""]
	assert_near(Combat.offline_gold(Stats.compute(s), s.stage, 3600.0), before, 0.001)
	s.skill_slots = ["", "", "", "", "", ""]
	assert_true(Combat.offline_gold(Stats.compute(s), s.stage, 3600.0) < before)


# --- The save --------------------------------------------------------------------

func _reload(d: Dictionary) -> PlayerState:
	return PlayerState.from_dict(JSON.parse_string(JSON.stringify(d)))


func test_both_sets_are_saved() -> void:
	var s := _reload(_state().to_dict())
	assert_eq(s.skill_slots[0], "lunge")
	assert_eq(s.boss_slots[0], "rend")


func test_an_older_save_fights_bosses_with_the_skills_it_had() -> void:
	var d := _state().to_dict()
	d["skill_slots"] = ["rend", "", "lunge", "", "", ""]
	d.erase("boss_slots")
	var s := _reload(d)
	assert_eq(s.boss_slots, ["rend", "", "lunge", "", "", ""])
	SkillBook.unequip(s, 0)
	assert_eq(s.boss_slots[0], "rend", "(a set of its own from then on)")


func test_a_newer_builds_skill_waits_in_the_bosses_set() -> void:
	var d := _state().to_dict()
	d["boss_slots"] = ["future_skill", "rend", "", "", "", "", "lunge"]
	var s := _reload(d)
	assert_eq(s.boss_slots, ["", "rend", "", "", "", ""])
	assert_eq(s.to_dict()["boss_slots"], d["boss_slots"])
	assert_eq(s.to_dict()["skill_slots"][0], "lunge")


func test_a_broken_bosses_set_loads() -> void:
	var d := _state().to_dict()
	d["boss_slots"] = ["rend", null, 5, "void_heart", "not_owned"]
	assert_eq(_reload(d).boss_slots, ["rend", "", "", "", "", ""])
