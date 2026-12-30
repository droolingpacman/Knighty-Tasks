extends TestCase
## What Vesper says: her lines, what comes first, what she remembers, and how that's saved.

const DAY := "2026-11-18" ## A plain Wednesday.
const NOON := {"day": DAY, "hour": 11} ## An hour with no topic of its own.


func _rng(seed_value := 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## A knight she has met: no news, today's free pull gone and a few Stars in the purse.
func _regular() -> PlayerState:
	var s := PlayerState.new_game()
	s.vesper["last_visit"] = DAY
	s.free_pull_day = DAY
	s.currencies["stars"] = 5
	return s


func _reload(s: PlayerState) -> PlayerState:
	return PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func _log(j: Journal, name: String, category: String, day := DAY, tier := 0) -> String:
	var id := j.find_by_name(name)
	if id == "":
		id = j.add_task(name, category, tier, DAY)
	j.set_done(id, day, true, day)
	return id


## Topics of today's events, by tier.
func _topics(s: PlayerState, j: Journal, at := NOON) -> Array:
	return Vesper.events(s, j, at).map(func(tier): return tier.map(func(e): return e["topic"]))


## Every word a topic's lines may hold, at its longest.
func _longest_words() -> Dictionary:
	var words := {"n": 17, "stage": "100-10", "shelf": "the trinket shelf", "stars": 1000, "scrolls": 1000}
	words["rank"] = Array(Promotion.RANKS.map(func(r): return r[0])).reduce(func(a, b): return a if a.length() > b.length() else b)
	words["grade"] = Array(Balance.GRADES).reduce(func(a, b): return a if a.length() > b.length() else b)
	return words


# --- Lines ---------------------------------------------------------------------

func test_every_line_fits_her_bubble() -> void:
	var keeper := Shopkeeper.new()
	var holder := Control.new()
	holder.theme = UITheme.build()
	Engine.get_main_loop().root.add_child(holder)
	holder.add_child(keeper)
	keeper.size = Vector2(ScreenFit.BASE.x - 2.0 * UITheme.PAGE_SIDE, Shopkeeper.HEIGHT)
	keeper._place()
	keeper._bubble.queue_sort()
	keeper._bubble.notification(Container.NOTIFICATION_SORT_CHILDREN)
	keeper._bubble.get_child(0).notification(Container.NOTIFICATION_SORT_CHILDREN)
	var words := _longest_words()
	for topic in VesperLines.LINES:
		for line in VesperLines.LINES[topic]:
			var text := Talk.fill(line, words).replace("{task}", "Did the dishes")
			assert_true(Shopkeeper.fits(text), "%s: %s" % [topic, text])
			keeper.speech.text = text
			assert_true(keeper.speech.get_line_count() <= Shopkeeper.ROWS, "on screen, %s: %s" % [topic, text])
			assert_false(text.contains("{"), "a word nobody fills: " + text)
	assert_near(keeper.speech.size.x, ScreenFit.BASE.x - 2.0 * UITheme.PAGE_SIDE - 336.0, 0.5, "the width fits() uses")
	assert_false(Shopkeeper.fits("A line that goes on and on until it's far too long for the little bubble she has beside her, so it needs a fourth row."))
	holder.free()


func test_lines_are_many_and_all_different() -> void:
	var seen := {}
	for topic in VesperLines.LINES:
		assert_true(VesperLines.LINES[topic].size() >= 2, topic)
		for line in VesperLines.LINES[topic]:
			assert_false(seen.has(line.hash()), "twice: " + line)
			seen[line.hash()] = true
	assert_true(seen.size() >= 300, "a few hundred lines, not %d" % seen.size())


func test_words_only_where_they_are_filled() -> void:
	var allowed := {"n": ["level", "goal", "goal_over", "tasks_today", "task_streak", "streak", "pity_close", "shelf_level"],
		"task": ["task", "task_streak"], "stage": ["boss_stuck", "boss_beaten"], "rank": ["rank_up"], "grade": ["grade_up"],
		"shelf": ["pity_close", "dry"], "stars": ["no_stars"], "scrolls": ["no_scrolls"]}
	for topic in VesperLines.LINES:
		for line in VesperLines.LINES[topic]:
			for word in allowed:
				if line.to_lower().contains("{%s}" % word):
					assert_true(topic in allowed[word], "%s has {%s}: %s" % [topic, word, line])
	for topic in ["task", "task_streak"]:
		for line in VesperLines.LINES[topic]:
			assert_true(line.contains("\"{task}"), "a name is always quoted: " + line)


func test_every_topic_she_can_pick_has_lines() -> void:
	var topics: Array = Vesper.SMALL_TALK + Talk.HOLIDAYS.values() + ["easter", "thanksgiving", "friday_13"]
	for b in Biomes.LIST:
		topics.append("at_" + b["id"])
	for i in range(1, Biomes.LIST.size()):
		topics.append("land_" + Biomes.LIST[i]["id"])
	for i in range(1, Promotion.RANKS.size()):
		topics.append("rank_%d" % i)
	for i in range(Vesper.FIRST_GRADE, Balance.GRADES.size()):
		topics.append("grade_%d" % i)
	for m in Vesper.STREAK_MARKS:
		topics.append("streak_%d" % m)
	for m in Vesper.TOTAL_MARKS:
		topics.append("total_%d" % m)
	for c in Journal.CATEGORIES:
		if c != "health":
			topics.append(c)
	for b in Shop.BANNERS:
		topics.append("pull_" + b)
	for t in topics:
		assert_true(VesperLines.LINES.has(t), t)
	assert_false(VesperLines.LINES.has("health"), "Health tasks are nobody's business")


# --- What comes first ----------------------------------------------------------

func test_news_then_today_then_a_welcome() -> void:
	var s := _regular()
	var j := Journal.new()
	s.rank = 3
	s.best_stage = Biomes.first_stage(2)
	_log(j, "Did the dishes", "chores")
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "rank_3")
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "land_" + Biomes.LIST[2]["id"])
	var today := []
	for i in 3:
		today.append(Vesper.greet(s, j, NOON, _rng(i))["topic"])
	today.sort()
	assert_eq(today, ["chores", "first_task", "task"], "each once")
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "welcome")


func test_a_milestone_is_told_once_even_after_a_reload() -> void:
	var s := _regular()
	var j := Journal.new()
	s.rank = 5
	assert_eq(Vesper.tap(s, j, NOON, _rng())["topic"], "rank_5", "the newest rank, not all five")
	s = _reload(s)
	for i in 30:
		assert_false(Vesper.tap(s, j, NOON, _rng(i))["topic"].begins_with("rank_"))
	s.rank = 6
	assert_eq(Vesper.tap(s, j, NOON, _rng())["topic"], "rank_6")


func test_first_visit_is_for_new_faces() -> void:
	var s := PlayerState.new_game()
	assert_eq(Vesper.greet(s, Journal.new(), NOON, _rng())["topic"], "first_visit")
	assert_eq(Vesper.greet(s, Journal.new(), NOON, _rng())["topic"], "free")
	s = PlayerState.new_game()
	s.summons["armor"]["pulls"] = 40 # played before she kept a memory
	assert_eq(Vesper.greet(s, Journal.new(), NOON, _rng())["topic"], "free")


func test_streaks_and_totals_are_news_at_their_marks() -> void:
	var s := _regular()
	var j := Journal.new()
	for back in 7:
		_log(j, "Read", "personal", DayKey.shift(DAY, -back))
	assert_eq(j.day_streak(DAY), 7)
	assert_eq(j.day_streak(DayKey.shift(DAY, 1)), 7, "today isn't lost yet")
	assert_eq(j.day_streak(DayKey.shift(DAY, 2)), 0)
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "streak_7")
	assert_eq(Vesper.news(s, j, NOON), [])
	for n in 3:
		_log(j, "Task %d" % n, "work")
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "total_10")


func test_events_follow_the_day() -> void:
	var s := _regular()
	var j := Journal.new()
	assert_eq(_topics(s, j), [[], [], []], "an ordinary day, nothing done: not a word about it")
	for n in 5:
		_log(j, "Task %d" % n, "work")
	assert_true("goal" in _topics(s, j)[0])
	for n in 3:
		_log(j, "More %d" % n, "work")
	assert_true("goal_over" in _topics(s, j)[0])
	assert_false("goal" in _topics(s, j)[0])


func test_a_task_after_a_quiet_spell() -> void:
	var s := _regular()
	var j := Journal.new()
	_log(j, "Read", "personal", DayKey.shift(DAY, -3))
	_log(j, "Read", "personal")
	assert_false("return" in _topics(s, j)[0], "two blank days are nothing")
	j.logs.clear()
	_log(j, "Read", "personal", DayKey.shift(DAY, -9))
	assert_eq(_topics(s, j)[0], [], "and she never brings up the quiet itself")
	_log(j, "Read", "personal")
	assert_eq(_topics(s, j)[0], ["return"])


func test_away_for_a_while() -> void:
	var s := _regular()
	var j := Journal.new()
	s.vesper["last_visit"] = DayKey.shift(DAY, -3)
	assert_eq(_topics(s, j)[0], [])
	s.vesper["last_visit"] = DayKey.shift(DAY, -4)
	assert_eq(_topics(s, j)[0], ["away"])
	s.vesper["last_visit"] = DayKey.shift(DAY, -20)
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "away_long")
	assert_eq(s.vesper["last_visit"], DAY)
	assert_eq(Vesper.greet(s, j, NOON, _rng())["topic"], "welcome")
	s.vesper["last_visit"] = "2031-01-01" # the phone's clock was wrong
	assert_eq(_topics(s, j)[0], [])


func test_health_tasks_are_never_named_or_hinted_at() -> void:
	var s := _regular()
	var j := Journal.new()
	_log(j, "Took a shower", "health")
	_log(j, "Picked up meds", "personal") # filed elsewhere, but it sounds like Health
	for tier in Vesper.events(s, j, NOON):
		for e in tier:
			assert_false(e["words"].has("task"), str(e))
			assert_false(e["topic"] == "health")
	for i in 60:
		var text: String = Vesper.tap(s, j, NOON, _rng(i))["text"]
		assert_false(text.contains("shower") or text.contains("meds"), text)


func test_names_that_sound_like_health_stay_private() -> void:
	assert_eq(Journal.guess_category("Took medication"), "health", "not a cat")
	for name in ["Took medication", "Cleaned teeth", "Called the therapist", "Called doctor", "Visited the psychiatrist",
			"Therapy", "Doctor appointment", "Dentist", "Took pills", "Took antidepressants", "Insulin", "Blood test",
			"Picked up prescription", "Went to rehab", "AA meeting", "Dr. Smith", "No drinking"]:
		for category in Journal.CATEGORIES:
			assert_false(Vesper.quotable({"name": name, "category": category}), "%s as %s" % [name, category])
	for name in ["Did the dishes", "Walked the dogs", "Went to work", "Read", "Called mom", "Mowed the lawn"]:
		assert_true(Vesper.quotable({"name": name, "category": "chores"}), name)


func test_an_unknown_category_is_passed_over() -> void:
	var s := _regular()
	var j := Journal.new()
	j.tasks[_log(j, "Read", "personal")]["category"] = "future_category"
	j.tasks["t9"] = {"name": "Swept", "tier": 0}
	j.logs[DAY].append("t9")
	assert_eq(_topics(s, j), [[], ["tasks_today"], []])


func test_a_tap_counts_as_a_visit() -> void:
	var s := _regular()
	var day := DAY
	for i in 8: # the app stays open on the Shop, so nobody "walks in"
		day = DayKey.shift(day, 1)
		s.free_pull_day = day
		for n in 5:
			assert_false(Vesper.tap(s, Journal.new(), {"day": day, "hour": 11}, _rng(n))["topic"].begins_with("away"))
	day = DayKey.shift(day, 6)
	s.free_pull_day = day
	assert_eq(Vesper.tap(s, Journal.new(), {"day": day, "hour": 11}, _rng())["topic"], "away", "after days without one")


func test_task_names_that_do_not_fit_are_left_out() -> void:
	var s := _regular()
	var j := Journal.new()
	var long_name := "Finally sorted out every single box in the attic and the cellar and the shed behind the house"
	_log(j, long_name, "chores")
	Vesper.fits = Shopkeeper.fits
	for i in 20:
		var line := Vesper.greet(s, j, NOON, _rng(i))
		assert_false(line["text"].contains("attic"))
		assert_true(line["text"] != "")
	var odd := "50% {n} \"off\" %s"
	assert_true(Talk.fill("\"{task}.\" {N} days.", {"task": odd, "n": 5}).contains(odd), "names are left as typed")


func test_named_streaks() -> void:
	var s := _regular()
	var j := Journal.new()
	for back in 6:
		_log(j, "Read", "personal", DayKey.shift(DAY, -back))
	var found: Array = Vesper.events(s, j, NOON)[1].filter(func(e): return e["topic"] == "task_streak")
	assert_eq(found.size(), 1)
	assert_eq(found[0]["words"], {"task": "Read", "n": 6})


func test_a_boss_that_keeps_winning_and_then_falls() -> void:
	var s := _regular()
	var j := Journal.new()
	s.stage = 59
	s.best_stage = 59
	s.vesper["marks"]["land"] = 9
	Vesper.note_battle(s, [{"type": "boss_failed"}, {"type": "boss_failed"}])
	assert_eq(_topics(s, j)[1], [])
	Vesper.note_battle(s, [{"type": "boss_failed"}])
	s = _reload(s)
	assert_eq(_topics(s, j)[1], ["boss_stuck"])
	assert_true(Vesper.greet(s, j, NOON, _rng())["text"].contains("6-10"))
	s.stage = 60
	s.best_stage = 60
	Vesper.note_battle(s, [{"type": "stage_clear", "stage": 60}])
	assert_eq(_topics(s, j)[1], [])
	var line := Vesper.greet(s, j, NOON, _rng())
	assert_eq(line["topic"], "boss_beaten")
	assert_true(line["text"].contains("6-10") and line["happy"])
	assert_eq(Vesper.news(s, j, NOON), [], "told once")
	Vesper.note_battle(s, [{"type": "boss_failed"}, {"type": "stage_clear", "stage": 61}])
	assert_eq(Vesper.news(s, j, NOON), [], "one loss is no story")


func test_the_trial_monster() -> void:
	var s := _regular()
	Vesper.note_battle(s, [{"type": "trial_failed"}, {"type": "trial_failed"}])
	assert_eq(_topics(s, Journal.new())[1], ["trial_stuck"])
	Vesper.note_battle(s, [{"type": "promoted"}])
	assert_eq(_topics(s, Journal.new())[1], [])


func test_luck_at_the_shelves() -> void:
	var s := _regular()
	s.summons["armor"]["pity"] = 60
	assert_eq(_topics(s, Journal.new()), [[], [], ["dry"]])
	s.summons["armor"]["pity"] = Balance.PITY_PULLS - 4
	assert_eq(_topics(s, Journal.new()), [[], ["pity_close"], []])
	var text: String = Vesper.greet(s, Journal.new(), NOON, _rng())["text"].to_lower()
	assert_true(text.contains("four") and text.contains("armor shelf"), text)


func test_words_after_a_pull() -> void:
	var s := _regular()
	var steel := {"slot": "weapon", "rank": 8, "new": true}
	var iron := {"slot": "weapon", "rank": 4, "new": true}
	Armory.add_item(s, "weapon", 4)
	assert_true(Vesper.pulled(s, "weapon", [iron], false, 1, _rng())["topic"] in ["pull", "pull_weapon"])
	assert_eq(Vesper.pulled(s, "weapon", [iron], true, 1, _rng())["topic"], "free_pull")
	Armory.add_item(s, "weapon", 8)
	assert_eq(Vesper.pulled(s, "weapon", [iron, steel], false, 1, _rng())["topic"], "grade_2", "a first of its grade")
	assert_true(Vesper.pulled(s, "weapon", [steel], false, 1, _rng())["topic"] in ["pull", "pull_weapon"], "only once")
	assert_eq(Vesper.news(s, Journal.new(), NOON), [], "and it isn't news again on the way in")
	Armory.add_item(s, "weapon", 24)
	Vesper.greet(s, Journal.new(), NOON, _rng())
	var rare := Vesper.pulled(s, "weapon", [{"slot": "ring", "rank": 16, "new": true}], false, 1, _rng())
	assert_eq(rare["topic"], "rare")
	assert_true(rare["happy"])
	s.summons["weapon"]["pulls"] = 50
	assert_eq(Vesper.pulled(s, "weapon", [iron], false, 1, _rng())["topic"], "shelf_level")
	var many := []
	for i in 30:
		many.append(iron)
	assert_eq(Vesper.pulled(s, "weapon", many, false, 2, _rng())["topic"], "big_pull")


func test_missing_currency_counts_one_star() -> void:
	var s := _regular()
	assert_true(Vesper.missing(s, "stars", 1, _rng())["text"].contains("1 Star"))
	for i in 10:
		assert_false(Vesper.missing(s, "stars", 1, _rng(i))["text"].contains("Stars"))
	assert_true(Vesper.missing(s, "scrolls", 12, _rng())["text"].contains("12 Scrolls"))


func test_dates_and_hours() -> void:
	for d in [["2026-04-05", "easter"], ["2027-03-28", "easter"], ["2024-03-31", "easter"], ["2026-11-26", "thanksgiving"],
			["2027-11-25", "thanksgiving"], ["2026-11-13", "friday_13"], ["2026-10-31", "halloween"],
			["2026-12-25", "christmas"], ["2027-01-01", "new_year"], [DAY, ""]]:
		assert_eq(Talk.holiday(d[0]), d[1], d[0])
	for id in Talk.HOLIDAYS.values() + ["easter", "thanksgiving", "friday_13"]:
		assert_true(Talk.HOLIDAY_NAMES.has(id), "Past pages can name " + id)
		assert_true(ResourceLoader.exists("res://assets/sprites/icons/nav/day_%s.png" % id), "and has a picture of " + id)
	var s := _regular()
	assert_true("night" in _topics(s, Journal.new(), {"day": DAY, "hour": 2})[2])
	assert_true("morning" in _topics(s, Journal.new(), {"day": DAY, "hour": 8})[2])
	assert_true("weekend" in _topics(s, Journal.new(), {"day": "2026-11-21", "hour": 11})[2])
	s.vesper["last_visit"] = "2026-12-25"
	assert_eq(Vesper.greet(s, Journal.new(), {"day": "2026-12-25", "hour": 2}, _rng())["topic"], "christmas")


# --- Memory --------------------------------------------------------------------

func test_no_line_comes_back_within_a_long_visit() -> void:
	var s := _regular()
	var j := Journal.new()
	_log(j, "Did the dishes", "chores")
	var heard := {}
	var reactions := 0
	var rng := _rng()
	for i in 100:
		var line := Vesper.tap(s, j, NOON, rng)
		assert_false(heard.has(line["text"]), "again after %d taps: %s" % [i, line["text"]])
		heard[line["text"]] = true
		if not line["topic"] in Vesper.SMALL_TALK:
			reactions += 1
		if i == 50:
			s = _reload(s) # closing the game doesn't make her forget
	assert_true(reactions >= 3, "today's events are mixed in")


func test_a_used_up_topic_starts_over_with_the_oldest_lines() -> void:
	var s := _regular()
	var rng := _rng()
	var last := ""
	for i in 60:
		var text: String = Vesper.missing(s, "stars", 5, rng)["text"]
		assert_true(text != last, "never twice running")
		last = text
	assert_eq(s.vesper["recent"].size(), VesperLines.LINES["no_stars"].size(), "a line is kept once")


func test_told_events_come_back_the_next_day() -> void:
	var s := _regular()
	s.currencies["stars"] = 0
	assert_eq(Vesper.greet(s, Journal.new(), NOON, _rng())["topic"], "nothing")
	assert_eq(Vesper.greet(s, Journal.new(), NOON, _rng())["topic"], "welcome")
	var next := DayKey.shift(DAY, 1)
	s.free_pull_day = next
	assert_eq(Vesper.greet(s, Journal.new(), {"day": next, "hour": 11}, _rng())["topic"], "nothing")


func test_memory_survives_saving_and_old_or_broken_saves() -> void:
	var s := _regular()
	s.rank = 4
	Vesper.greet(s, Journal.new(), NOON, _rng())
	Vesper.note_battle(s, [{"type": "boss_failed"}])
	assert_eq(_reload(s).vesper, s.vesper, "round trip")
	var old := s.to_dict().duplicate(true)
	old.erase("vesper")
	assert_eq(PlayerState.from_dict(old).vesper, Vesper.new_memory(), "a save from before")
	for broken in ["x", [], {"recent": "x", "marks": [], "told": 3, "day": "soon", "boss_stage": "x"},
			{"recent": ["x", null, 4.0], "marks": {"rank": -5, "land": "x"}, "boss_losses": -3, "trial_losses": null}]:
		var m := Vesper.load_memory(broken)
		assert_eq(m["marks"], Vesper.new_memory()["marks"], str(broken))
		assert_eq([m["day"], m["boss_stage"], m["boss_losses"], m["trial_losses"]], ["", -1, 0, 0])
	var newer: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	newer["vesper"]["future"] = 7
	assert_eq(int(PlayerState.from_dict(newer).to_dict()["vesper"]["future"]), 7, "a newer build's memory is kept")
