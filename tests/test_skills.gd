extends TestCase


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _run(combat: Combat, state: PlayerState, seconds: float) -> Array:
	var rng := _rng()
	var events := []
	for i in int(seconds * 30):
		events.append_array(combat.step(1.0 / 30.0, state, rng))
	return events


func _count(events: Array, type: String) -> int:
	return events.filter(func(e): return e["type"] == type).size()


# --- Skill book ----------------------------------------------------------------

func test_every_grade_has_skills() -> void:
	for g in SkillDB.MAX_GRADE + 1:
		assert_true(SkillDB.ids_of_grade(g).size() >= 2, "(grade %d)" % g)


func test_new_game_has_starter_skill_equipped() -> void:
	var s := PlayerState.new_game()
	assert_true(s.skills.has("lunge"))
	assert_eq(SkillBook.active(s), ["lunge"])


func test_summon_costs_scrolls_and_adds_copies() -> void:
	var s := PlayerState.new()
	s.currencies["scrolls"] = SkillBook.SUMMON_COST * 10
	var results := SkillBook.summon(s, 10, _rng())
	assert_eq(results.size(), 10)
	assert_eq(s.currencies["scrolls"], 0)
	var copies := 0
	for id in s.skills:
		copies += 1 + s.skills[id]["count"]
	assert_eq(copies, 10)
	assert_eq(SkillBook.summon(s, 1, _rng()), [], "no scrolls left")


func test_new_skills_fill_only_unlocked_slots() -> void:
	var s := PlayerState.new()
	SkillBook.add_skill(s, "cleave")
	SkillBook.add_skill(s, "lunge")
	assert_eq(SkillBook.active(s), ["cleave"], "Recruit has one slot")
	s.rank = 1
	assert_true(SkillBook.equip(s, 1, "lunge"))
	assert_eq(SkillBook.active(s), ["cleave", "lunge"])
	assert_false(SkillBook.equip(s, 2, "cleave"), "slot 3 still locked")


func test_equip_moves_skill_between_slots() -> void:
	var s := PlayerState.new()
	s.rank = 3
	for id in ["cleave", "lunge", "rend"]:
		SkillBook.add_skill(s, id)
	SkillBook.equip(s, 0, "rend")
	assert_eq(s.skill_slots.count("rend"), 1)
	assert_eq(s.skill_slots[0], "rend")


func test_level_up_uses_copies() -> void:
	var s := PlayerState.new()
	SkillBook.add_skill(s, "cleave")
	assert_false(SkillBook.can_level(s, "cleave"))
	for i in 10:
		SkillBook.add_skill(s, "cleave")
	var gained := SkillBook.level_all(s)
	assert_true(gained >= 3)
	var spent := 0
	for lvl in range(1, s.skills["cleave"]["level"]):
		spent += SkillDB.level_cost(lvl)
	assert_eq(s.skills["cleave"]["count"], 10 - spent)
	assert_true(SkillDB.power("cleave", 5) > SkillDB.power("cleave", 1))


func _maxed(s: PlayerState, id: String, copies: int) -> void:
	SkillBook.add_skill(s, id)
	s.skills[id]["level"] = SkillDB.MAX_LEVEL
	s.skills[id]["count"] = copies


func test_only_maxed_skills_have_spares() -> void:
	var s := PlayerState.new()
	SkillBook.add_skill(s, "cleave")
	s.skills["cleave"]["count"] = 40
	assert_eq(SkillBook.spare(s, "cleave"), 0)
	assert_false(SkillBook.can_fuse(s, "cleave"))
	_maxed(s, "cleave", 40)
	assert_eq(SkillBook.spare(s, "cleave"), 40)
	assert_true(SkillBook.can_fuse(s, "cleave"))


func test_fuse_gives_a_next_grade_skill() -> void:
	var s := PlayerState.new()
	var rng := _rng()
	var id: String = SkillDB.ids_of_grade(0)[0]
	_maxed(s, id, SkillBook.FUSE_COST + 2)
	var r := SkillBook.fuse(s, id, rng)
	assert_eq(s.skills[id]["count"], 2)
	assert_eq(SkillDB.SKILLS[r["id"]]["grade"], 1)
	assert_true(s.skills.has(r["id"]))
	assert_true(r["new"])
	assert_true(SkillBook.fuse(s, id, rng).is_empty(), "not enough spares left")


func test_top_grade_skills_cannot_fuse() -> void:
	var s := PlayerState.new()
	var id: String = SkillDB.ids_of_grade(SkillDB.MAX_GRADE)[0]
	_maxed(s, id, 50)
	assert_false(SkillBook.can_fuse(s, id))


func test_fuse_all_cascades_upward() -> void:
	var s := PlayerState.new()
	var rng := _rng()
	for id in SkillDB.ids_of_grade(0):
		_maxed(s, id, 400)
	var results := SkillBook.fuse_all(s, rng)
	assert_true(results.size() >= 160, "every 5 spares fused (%d)" % results.size())
	for id in SkillDB.ids_of_grade(0):
		assert_true(s.skills[id]["count"] < SkillBook.FUSE_COST)
	var grades := {}
	for r in results:
		grades[SkillDB.SKILLS[r["id"]]["grade"]] = true
	assert_true(grades.has(1))
	assert_false(SkillBook.can_fuse_any(s))


func test_owned_skills_raise_atk() -> void:
	var s := PlayerState.new()
	var before: float = Stats.compute(s)["atk"]
	SkillBook.add_skill(s, "void_rend")
	assert_true(Stats.compute(s)["atk"] > before)


# --- Techniques ------------------------------------------------------------------

func test_techniques_locked_until_rank() -> void:
	var s := PlayerState.new()
	s.currencies["scrolls"] = 1000
	assert_false(Techniques.buy(s, "sharpen"))
	s.rank = 2
	assert_true(Techniques.buy(s, "sharpen"))
	assert_eq(Techniques.level(s, "sharpen"), 1)
	assert_true(Stats.compute(s)["atk"] > Stats.compute(PlayerState.new())["atk"])


func test_technique_rows_need_points_above() -> void:
	var s := PlayerState.new()
	s.currencies["scrolls"] = 100000
	s.rank = 4
	assert_false(Techniques.can_buy(s, "focus"), "row 2 needs points in row 1")
	for i in Techniques.ROWS[1][1]:
		assert_true(Techniques.buy(s, "sharpen") or Techniques.buy(s, "iron_hide"))
	assert_true(Techniques.can_buy(s, "focus"))


func test_technique_max_level() -> void:
	var s := PlayerState.new()
	s.currencies["scrolls"] = 1e9
	s.rank = 2
	var n := 0
	while Techniques.buy(s, "plunder"):
		n += 1
	assert_eq(n, Techniques.LIST["plunder"][4])


# --- Promotion -------------------------------------------------------------------

func test_rank_multiplies_stats_and_unlocks_slots() -> void:
	var s := PlayerState.new()
	var base := Stats.compute(s)
	s.rank = 3
	var st := Stats.compute(s)
	assert_true(absf(st["atk"] / base["atk"] - Promotion.multiplier(3)) < 0.0001)
	assert_eq(Promotion.skill_slots(0), 1)
	assert_eq(Promotion.skill_slots(3), 3)
	assert_eq(Promotion.skill_slots(Promotion.RANKS.size() - 1), 6)


func test_rank_requirements_increase() -> void:
	for i in range(1, Promotion.RANKS.size()):
		assert_true(Promotion.required_stage(i) > Promotion.required_stage(i - 1), "(rank %d)" % i)


func test_trial_needs_stage() -> void:
	var s := PlayerState.new()
	assert_false(Promotion.can_attempt(s))
	s.best_stage = Promotion.required_stage(1)
	assert_true(Promotion.can_attempt(s))


func test_strong_hero_wins_trial() -> void:
	var s := PlayerState.new()
	s.best_stage = Promotion.required_stage(1)
	s.growth["atk"] = 200
	s.growth["hp"] = 200
	var c := Combat.new(Stats.compute(s))
	c.request_trial()
	var events := _run(c, s, 60)
	assert_eq(_count(events, "trial_spawned"), 1)
	assert_eq(_count(events, "promoted"), 1)
	assert_eq(s.rank, 1)


func test_weak_hero_fails_trial() -> void:
	var s := PlayerState.new()
	s.best_stage = Promotion.required_stage(1)
	var c := Combat.new(Stats.compute(s))
	c.request_trial()
	var events := _run(c, s, 60)
	assert_eq(_count(events, "trial_failed"), 1)
	assert_eq(s.rank, 0)


func test_trial_request_ignored_without_stage() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	c.request_trial()
	var events := _run(c, s, 10)
	assert_eq(_count(events, "trial_spawned"), 0)


# --- Skills in battle ----------------------------------------------------------------

func test_equipped_skills_cast_in_battle() -> void:
	var s := PlayerState.new()
	s.rank = 3
	s.stage = 8 # three to a wave
	for id in ["cleave", "second_wind", "battle_cry"]:
		SkillBook.add_skill(s, id)
	var st := Stats.compute(s)
	st["atk"] = 1e30
	var c := Combat.new(st)
	var events := _run(c, s, 60)
	var cast := events.filter(func(e): return e["type"] == "skill").map(func(e): return e["id"])
	assert_true("cleave" in cast)
	# Every enemy here falls to one blow: the buff is held for something tougher.
	assert_false("battle_cry" in cast)
	assert_true(events.any(func(e): return e["type"] == "hit" and e["skill"]))


func test_skills_speed_up_kills() -> void:
	var plain := PlayerState.new()
	plain.stage = 8
	var skilled := PlayerState.new()
	skilled.stage = 8
	skilled.rank = 3
	for id in ["moon_flurry", "ember_wave", "abyssal_pact"]:
		SkillBook.add_skill(skilled, id)
	# Remove the owned-effect ATK so only casting differs.
	var st_plain := Stats.compute(plain)
	var st_skilled := Stats.compute(skilled)
	st_skilled["atk"] = st_plain["atk"]
	var a := Combat.new(st_plain)
	var b := Combat.new(st_skilled)
	var kills_a := _count(_run(a, plain, 60), "kill")
	var kills_b := _count(_run(b, skilled, 60), "kill")
	assert_true(kills_b > kills_a, "(%d vs %d)" % [kills_b, kills_a])
	assert_true(st_skilled["dps"] > st_plain["dps"])


func test_buffs_expire() -> void:
	var s := PlayerState.new()
	SkillBook.add_skill(s, "battle_cry")
	var c := Combat.new(Stats.compute(s))
	var events := _run(c, s, 40)
	assert_true(_count(events, "buff_end") >= 1)


func test_save_round_trip_keeps_skills() -> void:
	var s := PlayerState.new_game()
	s.rank = 4
	SkillBook.add_skill(s, "rend")
	SkillBook.equip(s, 1, "rend")
	s.techniques["sharpen"] = 3
	var copy := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(copy.rank, 4)
	assert_eq(copy.skills["rend"]["level"], 1)
	assert_eq(copy.skill_slots[1], "rend")
	assert_eq(copy.techniques["sharpen"], 3)
	assert_eq(SkillBook.active(copy), SkillBook.active(s))


func test_new_skills_survive_a_save_and_old_saves_load() -> void:
	var s := PlayerState.new_game()
	s.rank = 4
	for id in ["heavy_blow", "riposte", "void_heart"]:
		SkillBook.add_skill(s, id)
	SkillBook.equip(s, 1, "riposte")
	var copy := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	for id in ["heavy_blow", "riposte", "void_heart"]:
		assert_true(copy.skills.has(id), "(%s kept)" % id)
	assert_eq(copy.skill_slots[1], "riposte")
	# A save from before the new skills loads as it was.
	var old := PlayerState.new_game().to_dict()
	var loaded := PlayerState.from_dict(JSON.parse_string(JSON.stringify(old)))
	assert_eq(loaded.skills.keys(), PlayerState.new_game().skills.keys())


func test_an_innate_skill_in_a_slot_is_dropped_on_load() -> void:
	var d := PlayerState.new_game().to_dict()
	d["skills"]["void_heart"] = {"count": 0, "level": 1}
	d["skill_slots"][1] = "void_heart"
	var s := PlayerState.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_true(s.skills.has("void_heart"))
	assert_eq(s.skill_slots[1], "")
