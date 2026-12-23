extends TestCase

const TODAY := "2026-12-16" # a Wednesday


func _journal() -> Journal:
	return Journal.new()


func test_add_and_find_ignores_case_and_spaces() -> void:
	var j := _journal()
	var id := j.add_task("  Fed the dogs ", "care", 0, TODAY)
	assert_eq(j.find_by_name("fed THE dogs"), id)
	assert_eq(j.find_by_name("walked the dogs"), "")


func test_reward_by_category_and_tier() -> void:
	var j := _journal()
	var small := j.add_task("Dishes", "chores", 0, TODAY)
	var big := j.add_task("Work", "work", 2, TODAY)
	assert_eq(j.set_done(small, TODAY, true, TODAY), {"ingots": Journal.BASE_REWARD["ingots"]})
	assert_eq(j.set_done(big, TODAY, true, TODAY), {"scrolls": Journal.BASE_REWARD["scrolls"] * 8})


func test_pays_once_per_day() -> void:
	var j := _journal()
	var id := j.add_task("Shower", "health", 0, TODAY)
	assert_false(j.set_done(id, TODAY, true, TODAY).is_empty())
	assert_true(j.set_done(id, TODAY, false, TODAY).is_empty())
	assert_false(j.is_done(id, TODAY))
	assert_true(j.set_done(id, TODAY, true, TODAY).is_empty(), "re-checking should not pay again")
	assert_true(j.is_done(id, TODAY))


func test_yesterday_pays_but_older_days_do_not() -> void:
	var j := _journal()
	var id := j.add_task("Read", "personal", 0, "2026-11-01")
	assert_false(j.set_done(id, DayKey.shift(TODAY, -1), true, TODAY).is_empty())
	assert_true(j.set_done(id, DayKey.shift(TODAY, -5), true, TODAY).is_empty())
	assert_true(j.is_done(id, DayKey.shift(TODAY, -5)), "old days still get logged")
	assert_true(j.set_done(id, DayKey.shift(TODAY, 1), true, TODAY).is_empty(), "future days never pay")


func test_streak_and_bonus() -> void:
	var j := _journal()
	var id := j.add_task("Walk", "health", 1, "2026-11-01")
	for back in range(1, 11): # done the previous 10 days
		j.set_done(id, DayKey.shift(TODAY, -back), true, "2000-01-01")
	assert_eq(j.streak(id, TODAY), 10, "streak continues from yesterday")
	var reward := j.set_done(id, TODAY, true, TODAY)
	assert_eq(j.streak(id, TODAY), 11)
	var expected := int(round(Journal.BASE_REWARD["crystals"] * 3 * (1.0 + 10 * Journal.STREAK_BONUS_PER_DAY)))
	assert_eq(reward, {"crystals": expected})


func test_streak_bonus_is_capped() -> void:
	var j := _journal()
	var id := j.add_task("Walk", "health", 0, "2026-01-01")
	for back in range(0, 200):
		j.set_done(id, DayKey.shift(TODAY, -back), true, "2000-01-01")
	var r := j.reward_for(id, TODAY)
	assert_eq(r["crystals"], int(round(Journal.BASE_REWARD["crystals"] * (1.0 + Journal.STREAK_BONUS_CAP))))


func test_daily_chest() -> void:
	var j := _journal()
	for i in Journal.DAILY_GOAL:
		assert_false(j.can_claim_chest(TODAY))
		j.set_done(j.add_task("Task %d" % i, "chores", 0, TODAY), TODAY, true, TODAY)
	assert_true(j.claim_chest(TODAY))
	assert_false(j.claim_chest(TODAY), "only once per day")


func test_suggestions_learn_weekdays() -> void:
	var j := _journal()
	var created := DayKey.shift(TODAY, -60)
	var work := j.add_task("Went to work", "work", 2, created)
	var dogs := j.add_task("Fed the dogs", "care", 0, created)
	var rare := j.add_task("Cleaned gutters", "chores", 2, created)
	for back in range(1, 57):
		var d := DayKey.shift(TODAY, -back)
		j.set_done(dogs, d, true, "2000-01-01")
		if DayKey.weekday(d) in [1, 2, 3, 4, 5]:
			j.set_done(work, d, true, "2000-01-01")
	j.set_done(rare, DayKey.shift(TODAY, -40), true, "2000-01-01")

	var wednesday := j.suggestions(TODAY)
	assert_true(dogs in wednesday)
	assert_true(work in wednesday)
	assert_false(rare in wednesday)
	assert_eq(wednesday[0], dogs, "every-day task ranks first")

	var sunday := DayKey.shift(TODAY, 4)
	assert_eq(DayKey.weekday(sunday), 0)
	assert_false(work in j.suggestions(sunday), "no work on Sundays")


func test_new_pinned_hidden_and_done_tasks() -> void:
	var j := _journal()
	var old := DayKey.shift(TODAY, -30)
	var fresh := j.add_task("New habit", "health", 0, TODAY)
	var pinned := j.add_task("Vitamins", "health", 0, old)
	var hidden := j.add_task("Mow lawn", "chores", 1, old)
	var plain := j.add_task("Nap", "personal", 0, old)
	j.tasks[pinned]["pinned"] = true
	j.tasks[hidden]["hidden"] = true
	for back in range(1, 30):
		j.set_done(hidden, DayKey.shift(TODAY, -back), true, "2000-01-01")
	var s := j.suggestions(TODAY)
	assert_true(fresh in s, "new tasks show while history builds")
	assert_eq(s[0], pinned, "pinned first")
	assert_false(hidden in s)
	assert_false(plain in s)
	j.set_done(plain, TODAY, true, TODAY)
	assert_true(plain in j.suggestions(TODAY), "anything done today stays visible")


func test_archived_tasks_keep_history() -> void:
	var j := _journal()
	var id := j.add_task("Old job", "work", 2, TODAY)
	j.set_done(id, TODAY, true, TODAY)
	j.tasks[id]["archived"] = true
	assert_false(id in j.active_ids())
	assert_eq(j.find_by_name("Old job"), "")
	assert_eq(j.done_on(TODAY), [id])


func test_an_empty_journal_survives_saving() -> void:
	var copy := Journal.from_dict(JSON.parse_string(JSON.stringify(Journal.new().to_dict())))
	assert_true(copy.tasks.is_empty(), "no tasks are put back")
	assert_eq(copy.suggestions(TODAY), [])
	assert_eq(copy.add_task("Dishes", "chores", 0, TODAY), "t1")


func test_save_round_trip() -> void:
	var j := SampleTasks.journal(TODAY)
	var id := j.find_by_name("Went to work")
	j.set_done(id, TODAY, true, TODAY)
	var copy := Journal.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	assert_true(copy.is_done(id, TODAY))
	assert_eq(copy.tasks[id]["tier"], 2)
	assert_true(copy.set_done(id, TODAY, false, TODAY).is_empty())
	assert_true(copy.set_done(id, TODAY, true, TODAY).is_empty(), "paid-out record survives saving")
	assert_eq(copy.add_task("Another", "care", 0, TODAY), "t%d" % (j.next_id))


func test_guess_category() -> void:
	assert_eq(Journal.guess_category("Walked the dogs"), "care")
	assert_eq(Journal.guess_category("Did laundry"), "chores")
	assert_eq(Journal.guess_category("Took a shower"), "health")
	assert_eq(Journal.guess_category("Went to work"), "work")
	assert_eq(Journal.guess_category("Played guitar"), "personal")


# --- Time of day -------------------------------------------------------------

## A task checked off at each of `minutes`, one day each, the latest yesterday.
func _timed(j: Journal, name: String, minutes: Array) -> String:
	var id := j.add_task(name, "care", 0, DayKey.shift(TODAY, -minutes.size()))
	for i in minutes.size():
		var day := DayKey.shift(TODAY, -1 - i)
		j.set_done(id, day, true, day, minutes[i])
	return id


func test_usual_time_is_the_middle_of_the_last_checks() -> void:
	var j := _journal()
	assert_eq(j.usual_minute(_timed(j, "Once", [480, 480]), TODAY), -1, "too few checks")
	assert_eq(j.usual_minute(_timed(j, "Dogs", [420, 430, 1200, 425, 415]), TODAY), 420, "one late day doesn't move it")
	assert_eq(j.usual_minute(_timed(j, "Anytime", [300, 600, 900, 1200]), TODAY), -1, "no settled time")
	var bed := j.usual_minute(_timed(j, "Bed", [1430, 5, 10, 1435, 0]), TODAY)
	assert_true(bed >= 1430 or bed <= 10, "both sides of midnight count as close")


func test_only_checks_made_that_day_teach_the_time() -> void:
	var j := _journal()
	var id := j.add_task("Read", "personal", 0, TODAY)
	j.set_done(id, DayKey.shift(TODAY, -1), true, TODAY, 600)
	assert_true(j.times.is_empty(), "filled in a day late")
	j.set_done(id, TODAY, true, TODAY, 600)
	assert_eq(j.times, {TODAY: {id: 600}})
	j.set_done(id, TODAY, false, TODAY, 610)
	assert_true(j.times.is_empty(), "unchecking forgets it")


func test_the_list_puts_what_is_due_now_first() -> void:
	var j := _journal()
	var dogs := _timed(j, "Dogs", [420, 420, 420, 420])
	var lunch := _timed(j, "Lunch", [720, 720, 720, 720])
	var dinner := _timed(j, "Dinner", [1080, 1080, 1080, 1080])
	var bed := _timed(j, "Bed", [1320, 1320, 1320, 1320])
	var any := j.add_task("Any time", "care", 0, TODAY)
	assert_eq(j.suggestions(TODAY, 430), [dogs, any, lunch, dinner, bed], "morning")
	assert_eq(j.suggestions(TODAY, 1090), [dinner, lunch, dogs, any, bed], "evening: due, latest missed, any time, later")
	j.tasks[bed]["pinned"] = true
	assert_eq(j.suggestions(TODAY, 430)[0], bed, "pinned stays first")


func test_times_and_firesides_survive_saving() -> void:
	var j := _journal()
	var id := _timed(j, "Dogs", [420, 420, 420])
	assert_true(j.add_fireside(TODAY, {"mood": 4}, "  A good day. "))
	assert_false(j.add_fireside(TODAY, {"mood": 1}, ""), "once a day")
	var copy := Journal.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	assert_false(copy.damaged)
	assert_eq(copy.usual_minute(id, TODAY), 420)
	assert_eq(copy.firesides[TODAY]["note"], "A good day.")
	assert_eq(Fireside.answer_text(copy.firesides[TODAY], "mood"), "Good")
	assert_false(copy.add_fireside(TODAY, {"mood": 1}, ""), "still once a day")


func test_a_journal_from_before_times_and_firesides_loads() -> void:
	var d := SampleTasks.journal(TODAY).to_dict()
	d.erase("times")
	d.erase("firesides")
	var j := Journal.from_dict(d)
	assert_false(j.damaged)
	assert_eq(j.suggestions(TODAY, 600).size(), 7)


func test_damaged_times_and_firesides_cost_only_themselves() -> void:
	var j := _journal()
	var id := _timed(j, "Dogs", [420, 420, 420, 420])
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.to_dict()))
	d["times"][DayKey.shift(TODAY, -1)] = "x"
	d["times"][DayKey.shift(TODAY, -2)][id] = null
	d["firesides"] = {TODAY: 5, "2026-12-01": {"mood": "?", "note": 3}}
	var copy := Journal.from_dict(d)
	assert_true(copy.damaged)
	assert_eq(copy.usual_minute(id, TODAY), -1, "two good checks left")
	assert_eq(copy.firesides.keys(), ["2026-12-01"])
	assert_eq(Fireside.answer_text(copy.firesides["2026-12-01"], "mood"), "")


## After a rollback: a tier and a category only the newer build has.
func test_a_newer_builds_tier_and_category_are_kept() -> void:
	var j := _journal()
	var id := j.add_task("Climb", "health", 2, TODAY)
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.to_dict()))
	d["tasks"][id]["tier"] = 4
	d["tasks"][id]["category"] = "adventure"
	var copy := Journal.from_dict(d)
	assert_false(copy.damaged)
	assert_eq(copy.set_done(id, TODAY, true, TODAY).keys(), ["stars"], "it can still be checked off")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(copy.to_dict()))
	assert_eq(int(saved["tasks"][id]["tier"]), 4)
	assert_eq(saved["tasks"][id]["category"], "adventure")
	assert_eq(copy.tasks[id]["tier"], 2, "(the live task isn't touched)")
	copy.tasks[id]["tier"] = 0
	copy.tasks[id]["category"] = "care"
	saved = copy.to_dict()
	assert_eq(saved["tasks"][id]["tier"], 0, "a change by the player wins")
	assert_eq(saved["tasks"][id]["category"], "care")
	copy.tasks.erase(id)
	assert_false(copy.to_dict()["tasks"].has(id))


func test_a_restored_backup_does_not_pay_again() -> void:
	var yesterday := DayKey.shift(TODAY, -1)
	var old := DayKey.shift(TODAY, -2)
	var before := _journal()
	var id := before.add_task("Dogs", "care", 0, old)
	var backup: Dictionary = JSON.parse_string(JSON.stringify(before.to_dict()))
	for day in [yesterday, TODAY]:
		assert_false(before.set_done(id, day, true, TODAY).is_empty())
		before.chests[day] = true
		before.add_fireside(day, {"mood": 4}, "")
	before.paid[old] = [id]
	var extra := before.add_task("Later", "care", 0, TODAY)
	var j := Journal.from_dict(backup)
	j.keep_paid(before, TODAY)
	for day in [yesterday, TODAY]:
		assert_true(j.set_done(id, day, true, TODAY).is_empty(), day)
		assert_true(j.chests.has(day))
		assert_false(j.add_fireside(day, {}, ""))
	assert_false(j.paid.has(old), "only days that still pay")
	assert_true(j.add_task("New", "care", 0, TODAY) != extra, "a new task gets an id of its own")
	j.keep_paid(before, TODAY)
	assert_eq(j.paid[TODAY], [id], "(once each)")
	assert_eq(before.paid[TODAY], [id])
