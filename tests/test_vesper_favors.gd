extends TestCase

const TODAY := "2026-03-04"
const ORDER_HASH := 1502970517


func _journal() -> Journal:
	return Journal.new()


func test_first_step_claims_once_when_done() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	assert_false(VesperFavors.can_claim(s, j))
	assert_true(VesperFavors.claim(s, j).is_empty(), "not done yet")
	s.growth["atk"] = 5
	var stars: int = s.currencies["stars"]
	var reward := VesperFavors.claim(s, j)
	assert_eq(reward["stars"], VesperFavors.STEPS[0][3])
	assert_eq(s.currencies["stars"], stars + VesperFavors.STEPS[0][3])
	assert_true(reward["exp"] > 0.0)
	assert_eq(s.errand, 1)
	assert_true(VesperFavors.claim(s, j).is_empty(), "the next step isn't done")


func test_every_step_has_text_and_a_target() -> void:
	for step in VesperFavors.STEPS:
		assert_true(VesperFavors.text(step) != "", str(step))
		assert_true(step[2] > 0, str(step))
		assert_true(step[3] + step[4] > 0, "each step pays something: %s" % str(step))


func test_progress_reads_the_save_and_journal() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	var cases := {
		"stage": func(): s.best_stage = 4,
		"rank": func(): s.rank = 1,
		"level": func(): s.hero_level = 5,
		"gear_pulls": func():
			s.summons["weapon"]["pulls"] = 6
			s.summons["armor"]["pulls"] = 4,
		"skill_pulls": func(): s.summons["skill"]["pulls"] = 5,
		"train": func(): s.training["power"] = 1,
		"techniques": func(): s.techniques["sharpen"] = 1,
	}
	var targets := {"stage": 4, "rank": 1, "level": 5, "gear_pulls": 10, "skill_pulls": 5, "train": 1, "techniques": 1}
	for kind in cases:
		var step := [kind, "power" if kind == "train" else "", targets[kind], 1, 0]
		assert_false(VesperFavors.is_done(step, s, j), kind)
		cases[kind].call()
		assert_true(VesperFavors.is_done(step, s, j), kind)
	var tasks := ["tasks", "", 2, 1, 0]
	var id := j.add_task("Dishes", "chores", 0, TODAY)
	j.set_done(id, TODAY, true, TODAY)
	assert_eq(VesperFavors.progress(tasks, s, j), 1)
	j.set_done(j.add_task("Walk", "health", 0, TODAY), TODAY, true, TODAY)
	assert_true(VesperFavors.is_done(tasks, s, j))
	var points := ["points", "", 1, 1, 0]
	s.hero_level = 2
	HeroLevel.spend(s, "might")
	assert_true(VesperFavors.is_done(points, s, j))
	var enhance := ["enhance", "", 1, 1, 0]
	assert_false(VesperFavors.is_done(enhance, s, j))
	s.items[GearDB.item_id("weapon", s.equipped["weapon"])]["level"] = 1
	assert_true(VesperFavors.is_done(enhance, s, j))


func test_an_old_save_steps_through_what_it_has_done() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	s.growth["atk"] = 50
	s.growth["hp"] = 50
	s.best_stage = 40
	var claimed := 0
	while not VesperFavors.claim(s, j).is_empty():
		claimed += 1
	assert_eq(claimed, 2, "ATK and HP are done; logging a task isn't")
	assert_eq(VesperFavors.current(s)[0], "tasks")


func test_the_chain_ends() -> void:
	var s := PlayerState.new_game()
	s.errand = VesperFavors.count()
	assert_true(VesperFavors.is_finished(s))
	assert_eq(VesperFavors.current(s), [])
	assert_false(VesperFavors.can_claim(s, _journal()))


func test_saved_and_clamped() -> void:
	var s := PlayerState.new_game()
	s.errand = 7
	assert_eq(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).errand, 7)
	var d := s.to_dict()
	d["errand"] = 999
	assert_eq(PlayerState.from_dict(d).errand, VesperFavors.count())


func test_growth_skills_and_chest_goals() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	var growth := ["growth", "crit_rate", 10, 1, 0]
	s.growth["crit_rate"] = 9
	assert_eq(VesperFavors.progress(growth, s, j), 9)
	s.growth["crit_rate"] = 10
	assert_true(VesperFavors.is_done(growth, s, j))
	var skills := ["skills", "", 2, 1, 0]
	assert_eq(VesperFavors.progress(skills, s, j), 1, "a new game has Lunge equipped")
	s.rank = 1
	SkillBook.add_skill(s, "cleave")
	SkillBook.equip_best(s)
	assert_true(VesperFavors.is_done(skills, s, j))
	var chest := ["chests", "", 1, 1, 0]
	assert_false(VesperFavors.is_done(chest, s, j))
	for i in Journal.DAILY_GOAL:
		j.set_done(j.add_task("Task %d" % i, "chores", 0, TODAY), TODAY, true, TODAY)
	assert_true(j.claim_chest(TODAY))
	assert_true(VesperFavors.is_done(chest, s, j))


func test_old_days_filled_in_dont_count_as_logged() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	var id := j.add_task("Dishes", "chores", 0, TODAY)
	j.set_done(id, "2026-02-01", true, TODAY) # a month ago: saved, but it doesn't pay
	assert_eq(VesperFavors.progress(["tasks", "", 1, 1, 0], s, j), 0)


# --- Vesper as the guide -------------------------------------------------------

func test_the_steps_keep_their_places() -> void:
	# The save holds the index: a step moved, added in the middle or taken out would skip or repay some.
	var order := VesperFavors.STEPS.map(func(step): return "%s%s%d" % [step[0], step[1], step[2]])
	assert_eq(" ".join(order.slice(0, 34)).hash(), ORDER_HASH, " ".join(order))


func test_she_has_words_for_every_favor_and_hint() -> void:
	var lines := VesperFavors.STEPS.map(func(step): return step[5]) + VesperFavors.HINTS.values() + [VesperFavors.LAST_WORDS]
	var seen := {}
	var width := VesperSays.WIDTH - 2.0 * VesperSays.PAD - VesperSays.FACE.size.x * 2 - VesperSays.GAP
	for line: String in lines:
		assert_false(seen.has(line), "twice: " + line)
		seen[line] = true
		assert_false(line.contains("!"), "she doesn't exclaim: " + line)
		var p := TextParagraph.new()
		p.width = width
		p.add_string(line, UITheme.font("body"), VesperSays.TEXT_SIZE)
		assert_true(p.get_line_count() <= VesperSays.ROWS, "too long: " + line)
		assert_true(Shopkeeper.fits(line), "too long for the Shop: " + line)


func test_she_has_a_story_and_thanks_for_every_favor() -> void:
	assert_eq(VesperTales.TALES.size(), VesperFavors.count())
	var seen := {}
	for tale in VesperTales.TALES:
		assert_eq(tale.size(), 2)
		for i in 2:
			var line: String = tale[i]
			assert_false(seen.has(line), "twice: " + line)
			seen[line] = true
			assert_false(line.contains("!"), "she doesn't exclaim: " + line)
			var p := TextParagraph.new()
			p.width = FavorsDialog.SPEECH_WIDTH
			p.add_string(line, UITheme.font("body"), 24)
			assert_true(p.get_line_count() <= [5, 3][i], "%d rows: %s" % [p.get_line_count(), line])


func test_the_way_follows_what_is_missing() -> void:
	var s := PlayerState.new_game()
	var j := _journal()
	var tasks := ["tasks", "", 1, 1, 1, ""]
	assert_eq(VesperFavors.way(tasks, s, j, TODAY)["hint"], "no_tasks")
	j.add_task("Dishes", "chores", 0, TODAY)
	assert_eq(VesperFavors.way(tasks, s, j, TODAY)["hint"], "tasks")
	var trial := ["rank", "", 1, 1, 1, ""]
	assert_eq(VesperFavors.way(trial, s, j, TODAY)["page"], "Battle", "the Trial isn't open yet")
	s.best_stage = Promotion.required_stage(1)
	assert_eq(VesperFavors.way(trial, s, j, TODAY)["what"], "trial")
	var skills := ["skills", "", 2, 1, 1, ""]
	assert_eq(VesperFavors.way(skills, s, j, TODAY)["page"], "Shop", "no second skill to equip")
	SkillBook.add_skill(s, "cleave")
	assert_eq(VesperFavors.way(skills, s, j, TODAY)["what"], "equip")
	for step in VesperFavors.STEPS:
		assert_true(VesperFavors.HINTS.has(VesperFavors.way(step, s, j, TODAY)["hint"]), str(step))


func test_what_she_asked_for_is_remembered() -> void:
	var s := PlayerState.new_game()
	assert_eq(s.vesper["favor"], -1)
	s.vesper["favor"] = 3
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	assert_eq(PlayerState.from_dict(d).vesper["favor"], 3)
	d["vesper"].erase("favor") # a save from before she was the guide
	assert_eq(PlayerState.from_dict(d).vesper["favor"], -1)
