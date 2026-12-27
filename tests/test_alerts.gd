extends TestCase
## The red dots: each one lights only for a choice the player hasn't made yet.

const TODAY := "2026-12-16"


func test_a_new_game_has_nothing_waiting() -> void:
	var s := PlayerState.new()
	s.free_pull_day = TODAY
	var a := Alerts.all(s, Journal.new(), TODAY)
	for key in ["ledger", "self", "gear", "skills_tab", "shop", "camp"]:
		assert_false(a[key], key)


func test_chest_lights_today() -> void:
	var j := Journal.new()
	for i in Journal.DAILY_GOAL:
		j.set_done(j.add_task("Task %d" % i, "chores", 0, TODAY), TODAY, true, TODAY)
	assert_true(Alerts.all(PlayerState.new(), j, TODAY)["ledger"])
	j.chests[TODAY] = true
	assert_false(Alerts.all(PlayerState.new(), j, TODAY)["ledger"], "claimed: no dot")


func test_last_light_lights_the_camp_until_it_is_done() -> void:
	var s := PlayerState.new()
	s.free_pull_day = TODAY
	var j := Journal.new()
	assert_false(Alerts.all(s, j, TODAY, 16)["camp"])
	assert_true(Alerts.all(s, j, TODAY, 17)["camp"])
	assert_false(Alerts.all(s, j, TODAY, 17)["shop"], "not the Shop's door")
	j.add_fireside(TODAY, {}, "")
	assert_false(Alerts.all(s, j, TODAY, 17)["camp"], "done for the day")
	s.free_pull_day = ""
	assert_true(Alerts.all(s, j, TODAY, 17)["camp"], "the Shop's shows there too")


func test_training_and_trial_light_hero() -> void:
	var s := PlayerState.new()
	s.currencies["crystals"] = Growth.training_cost(s, "power")
	assert_true(Alerts.training_ready(s))
	var t := PlayerState.new()
	t.best_stage = Promotion.required_stage(t.rank + 1)
	var a := Alerts.all(t, Journal.new(), TODAY)
	assert_true(a["promotion"])
	assert_true(a["self"])


func test_gear_dot_for_merges_and_better_items() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "weapon", 3)
	assert_false(Alerts.gear_ready(s), "the best item is already equipped")
	Armory.add_item(s, "weapon", 5, false)
	assert_true(Alerts.gear_ready(s), "a stronger item sits unequipped")
	Armory.equip(s, "weapon", 5)
	assert_false(Alerts.gear_ready(s))
	s.items[GearDB.item_id("weapon", 3)]["count"] = Balance.MERGE_COST
	assert_true(Alerts.gear_ready(s), "enough spares to merge")


func test_skill_dot_for_levels_and_empty_slots() -> void:
	var s := PlayerState.new()
	SkillBook.add_skill(s, "lunge")
	SkillBook.equip_best(s)
	assert_false(Alerts.skills_ready(s))
	s.skills["lunge"]["count"] = SkillDB.level_cost(s.skills["lunge"]["level"])
	assert_true(Alerts.skills_ready(s), "enough copies to level up")
	s.skills["lunge"]["count"] = 0
	SkillBook.unequip(s, 0)
	assert_true(Alerts.skills_ready(s), "an open slot is empty")


func test_an_innate_skill_leaves_no_slot_waiting() -> void:
	var s := PlayerState.new()
	s.rank = 1 # two slots
	SkillBook.add_skill(s, "lunge")
	SkillBook.add_skill(s, "void_heart")
	SkillBook.equip_best(s)
	assert_false(Alerts.skills_ready(s), "(Void Heart can't fill the open slot)")


func test_summon_dot_needs_the_big_pull() -> void:
	var s := PlayerState.new()
	s.currencies["stars"] = Alerts.SUMMON_PULL * Balance.SUMMON_COST - 1
	assert_false(Alerts.summon_ready(s))
	s.currencies["stars"] += 1
	assert_true(Alerts.summon_ready(s))


func test_shop_dot_for_the_free_pull() -> void:
	var s := PlayerState.new()
	assert_true(Alerts.all(s, Journal.new(), TODAY)["shop"], "today's free pull waits")
	s.free_pull_day = TODAY
	assert_false(Alerts.all(s, Journal.new(), TODAY)["shop"], "taken")


func test_level_dot_for_points() -> void:
	var s := PlayerState.new_game()
	var j := Journal.new()
	var today := "2026-03-04"
	assert_false(Alerts.all(s, j, today)["level"])
	s.hero_level = 2
	assert_true(Alerts.all(s, j, today)["level"], "a free point")
	assert_true(Alerts.all(s, j, today)["self"])
	HeroLevel.spend(s, "might")
	assert_false(Alerts.all(s, j, today)["level"])
