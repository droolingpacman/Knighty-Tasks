extends TestCase
## The evening Fireside: when it opens, what it pays and how long the rest lasts.

const TODAY := "2026-12-16"
const NOW := 1_000_000.0


func test_open_in_the_evening_once_a_day() -> void:
	var j := Journal.new()
	assert_false(Fireside.is_open(j, TODAY, 16))
	assert_true(Fireside.is_open(j, TODAY, 17))
	assert_true(Fireside.is_open(j, TODAY, 23))
	j.add_fireside(TODAY, {}, "")
	assert_false(Fireside.is_open(j, TODAY, 20))
	assert_false(Fireside.is_open(j, DayKey.shift(TODAY, 1), 0), "after midnight it's shut")
	assert_true(Fireside.is_open(j, DayKey.shift(TODAY, 1), 17))


func test_every_question_has_five_answers_and_all_are_needed() -> void:
	var answers := {}
	for q in Fireside.QUESTIONS:
		assert_eq(q[2].size(), 5, q[0])
		assert_false(Fireside.is_complete(answers))
		answers[q[0]] = 3
	assert_true(Fireside.is_complete(answers))
	assert_eq(Fireside.answer_text({"mood": 5.0}, "mood"), "Great", "as loaded from JSON")
	assert_eq(Fireside.answer_text({"mood": 6}, "mood"), "", "an answer this build doesn't have")


func test_the_rest_wears_off() -> void:
	var s := PlayerState.new()
	assert_eq(Fireside.bonus(s, NOW), 1.0)
	Fireside.rest(s, NOW)
	assert_near(Fireside.bonus(s, NOW + 60.0), 1.1, 0.0001)
	assert_eq(Fireside.bonus(s, NOW + Fireside.REST_SECONDS), 1.0)
	assert_eq(Fireside.rest_left(s, NOW - 99999.0), float(Fireside.REST_SECONDS), "a clock set back can't stretch it")
	assert_eq(Fireside.time_text(7200.0), "2h 00m")
	assert_eq(Fireside.time_text(3599.0), "1h 00m")
	assert_eq(Fireside.time_text(61.0), "2m")


func test_the_rest_multiplies_gold_and_exp_only() -> void:
	var s := PlayerState.new_game()
	var plain := Stats.compute(s)
	var rested := Stats.compute(s, 1.1)
	assert_near(rested["gold_find"], plain["gold_find"] * 1.1, 0.0001)
	assert_near(rested["exp_find"], plain["exp_find"] * 1.1, 0.0001)
	assert_eq(rested["power"], plain["power"])


## Four hours away with one hour of rest left at the start: that hour pays 10% more, the others don't.
func test_time_away_counts_only_the_rested_part() -> void:
	var s := PlayerState.new()
	s.rested_until = int(NOW) + 3600
	var st := Stats.compute(s)
	Offline.gather(s, 4 * 3600.0, NOW + 4 * 3600.0)
	var paid := Offline.collect(s)
	assert_eq(paid["gold"], Combat.offline_gold(st, 0, 4.1 * 3600.0))
	assert_eq(paid["exp"], Combat.offline_exp(st, 0, 4.1 * 3600.0))
	assert_eq(paid["seconds"], 4 * 3600.0)
	Offline.gather(s, 3600.0, NOW + 9 * 3600.0)
	var late := Offline.collect(s)
	assert_eq(late["gold"], Combat.offline_gold(st, 0, 3600.0), "worn off before leaving")


func test_the_rest_is_saved() -> void:
	var s := PlayerState.new_game()
	Fireside.rest(s, NOW)
	assert_eq(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).rested_until, int(NOW) + Fireside.REST_SECONDS)
	assert_eq(PlayerState.from_dict({}).rested_until, 0)


func test_a_clock_set_back_does_not_make_the_rest_endless() -> void:
	var s := PlayerState.new()
	Fireside.rest(s, NOW)
	Fireside.settle(s, NOW)
	assert_eq(s.rested_until, int(NOW) + Fireside.REST_SECONDS, "a fresh rest is left whole")
	var back := NOW - 30 * 86400.0
	Fireside.settle(s, back)
	assert_near(Fireside.rest_left(s, back + 3600.0), 3600.0, 1.0)
	assert_eq(Fireside.bonus(s, back + Fireside.REST_SECONDS), 1.0)


func test_one_begun_before_midnight_waits_until_morning() -> void:
	var j := Journal.new()
	var next := DayKey.shift(TODAY, 1)
	Fireside.draft = {"day": TODAY, "answers": {"mood": 4}, "note": ""}
	assert_eq(Fireside.evening(j, TODAY, 23), TODAY)
	assert_eq(Fireside.evening(j, next, 0), TODAY)
	assert_eq(Fireside.evening(j, next, Fireside.MORNING - 1), TODAY)
	assert_eq(Fireside.evening(j, next, Fireside.MORNING), "")
	assert_eq(Fireside.evening(j, next, 18), next, "the new evening is its own")
	assert_eq(Fireside.evening(j, DayKey.shift(TODAY, 2), 0), "", "not two days later")
	j.add_fireside(TODAY, {}, "")
	assert_eq(Fireside.evening(j, next, 0), "", "done")
	Fireside.draft = {"day": TODAY, "answers": {}, "note": ""}
	assert_eq(Fireside.evening(Journal.new(), next, 0), "", "nothing was answered yet")
	Fireside.draft = {}
