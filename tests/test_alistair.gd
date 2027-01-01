extends TestCase
## Alistair, the owl at the camp: its lines, what it picks and what it remembers.

const TODAY := "2026-10-07" ## A Wednesday.
const BROUGHT := ["brought_morning", "brought_day", "brought_evening", "brought_night"]
const AT := {"day": TODAY, "hour": 21}


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	return r


## One it has met before.
func _friend() -> PlayerState:
	var s := PlayerState.new_game()
	s.alistair["met"] = true
	return s


func test_every_line_fits_its_bubble() -> void:
	var longest: String = Promotion.name_of(0)
	for i in Promotion.RANKS.size():
		if Promotion.name_of(i).length() > longest.length():
			longest = Promotion.name_of(i)
	for topic in AlistairLines.LINES:
		for line in AlistairLines.LINES[topic]:
			for words in [{"n": 17, "rank": longest}, {"n": 5000, "rank": longest}]:
				var text := Talk.fill(line, words)
				assert_true(FiresideTalk.fits(text), "%s: %s" % [topic, text])
				assert_false(text.contains("{"), "a word nobody fills: " + text)
	assert_false(FiresideTalk.fits("A line that goes on and on until it's far too long for the bubble, because the owl got carried away and forgot to stop, and then thought of something else it wanted to say about the moon."))


func test_lines_are_many_all_different_and_never_advice() -> void:
	var seen := {}
	for topic in AlistairLines.LINES:
		for line: String in AlistairLines.LINES[topic]:
			assert_false(seen.has(line), "twice: " + line)
			seen[line] = true
			for word in ["should ", "you must", "you need to", "make sure", "don't forget", "missed"]:
				assert_false(line.to_lower().contains(word), "%s: %s" % [topic, line])
	assert_true(seen.size() >= 450, "%d lines" % seen.size())
	for topic in VesperLines.LINES:
		for line in VesperLines.LINES[topic]:
			assert_false(seen.has(line), "Vesper's: " + line)


func test_there_are_lines_for_everything() -> void:
	var need := ["first", "resume", "hello", "note", "later", "book", "book_days", "bye", "bye_low", "bye_high", "rank", "land", "streak", "total", "evenings"]
	for q in Fireside.QUESTIONS:
		need.append("ask_" + q[0])
		for mood in ["low", "mid", "high"]:
			need.append("%s_%s" % [q[0], mood])
			assert_true(AlistairLines.LINES["%s_%s" % [q[0], mood]].size() >= 8)
	for land in Biomes.LIST:
		need.append("at_" + land["id"])
	need.append_array(Talk.HOLIDAYS.values() + ["easter", "thanksgiving"] + Alistair.CHAT + BROUGHT)
	for topic in need:
		assert_true(AlistairLines.LINES.has(topic), topic)


func test_replies_come_in_three_moods() -> void:
	assert_eq(range(1, 6).map(func(a): return Alistair.mood_of(a)), ["low", "low", "mid", "high", "high"])
	var s := _friend()
	assert_eq(Alistair.reply(s, "sleep", 1, _rng())["topic"], "sleep_low")
	assert_eq(Alistair.reply(s, "stress", 5, _rng())["topic"], "stress_high", "calm is good news")
	assert_eq(Alistair.reply(s, "stress", 5, _rng())["anim"], "happy")
	assert_eq(Alistair.ask(s, "mood", _rng())["anim"], "tilt")


func test_the_goodnight_suits_the_evening() -> void:
	var s := _friend()
	var all := func(a): return {"mood": a, "energy": a, "sleep": a, "stress": a, "productive": a, "connection": a}
	assert_eq(Alistair.goodnight(s, all.call(1), _rng())["topic"], "bye_low")
	assert_eq(Alistair.goodnight(s, all.call(3), _rng())["topic"], "bye")
	assert_eq(Alistair.goodnight(s, all.call(5), _rng())["topic"], "bye_high")
	var mixed: Dictionary = all.call(2)
	mixed["mood"] = 5
	assert_eq(Alistair.goodnight(s, mixed, _rng())["topic"], "bye_low", "a good mood after a hard day isn't cheered at")


func test_it_introduces_itself_once_and_then_tells_only_new_news() -> void:
	var s := PlayerState.new_game()
	var j := Journal.new()
	s.rank = 4
	assert_eq(Alistair.hello(s, j, AT, false, _rng())["topic"], "first")
	for i in 5:
		assert_false(Alistair.hello(s, j, AT, false, _rng())["topic"] in ["first", "rank"], "that was before they met")
	s.rank = 5
	var line := Alistair.hello(s, j, AT, false, _rng())
	assert_eq(line["topic"], "rank")
	assert_true(line["text"].contains(Promotion.name_of(5)))
	assert_false(Alistair.hello(s, j, AT, false, _rng())["topic"] == "rank", "told")


func test_it_notices_the_evening() -> void:
	var s := _friend()
	var j := Journal.new()
	assert_eq(Alistair.hello(s, j, {"day": "2026-12-25", "hour": 18}, false, _rng())["topic"], "christmas")
	assert_eq(Alistair.remarks(s, j, AT, false), ["quiet_day", "at_kingswood"])
	assert_eq(Alistair.remarks(s, j, {"day": "2026-12-04", "hour": 22}, true), ["quiet_day", "friday", "snow", "cat", "late", "at_kingswood"])
	assert_true(Alistair.remarks(s, j, {"day": TODAY, "hour": 17}, false).has("dusk"))


func test_lines_do_not_come_back_soon() -> void:
	var s := _friend()
	var rng := _rng()
	var said := {}
	for i in 40:
		var text: String = Alistair.chat(s, rng)["text"]
		assert_false(said.has(text), text)
		said[text] = true


func test_its_memory_is_saved() -> void:
	var s := _friend()
	s.alistair["marks"]["rank"] = 3
	Alistair.chat(s, _rng())
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.alistair, s.alistair)
	var old := s.to_dict()
	old.erase("alistair")
	assert_eq(PlayerState.from_dict(old).alistair, Alistair.new_memory(), "a save from before it came")
	assert_eq(Alistair.load_memory({"met": 3, "brought": "soon", "perched": 5, "recent": ["x", 5.0], "marks": {"rank": -4, "land": "x"}}),
		{"met": false, "brought": "", "perched": "", "recent": [5], "marks": {"rank": 0, "land": 0, "streak": 0, "total": 0, "evenings": 0}}, "broken")


func test_the_book_comes_after_three_evenings_or_a_week() -> void:
	Vesper.clock = {"day": TODAY, "hour": 12}
	var s := PlayerState.new_game()
	Vesper.clock = {}
	var j := Journal.new()
	assert_eq(s.began, TODAY)
	assert_false(Alistair.has_book(s, j) or Alistair.brings_book(s, j, TODAY))
	assert_false(Alistair.brings_book(s, j, "2026-10-13"), "six days on")
	assert_true(Alistair.brings_book(s, j, "2026-10-14"), "a week")
	for day in ["2026-10-07", "2026-10-08"]:
		j.add_fireside(day, {}, "")
	assert_false(Alistair.brings_book(s, j, "2026-10-09"))
	j.add_fireside("2026-10-09", {}, "")
	assert_true(Alistair.brings_book(s, j, "2026-10-09"))
	var said := Alistair.give_book(s, j, AT, _rng())
	assert_eq(said.map(func(l): return l["topic"]), ["first", "book", "book_days"], "its name first")
	assert_true(Alistair.has_book(s, j))
	assert_false(Alistair.brings_book(s, j, "2026-12-01"), "once")
	assert_eq(Alistair.give_book(s, j, AT, _rng()).size(), 2, "they've met")


func test_nobody_loses_sight_of_their_days() -> void:
	var j := Journal.new()
	var old := PlayerState.from_dict({"rank": 1.0})
	assert_true(Alistair.has_book(old, j), "a save from before the book")
	assert_false(Alistair.brings_book(old, j, TODAY))
	var s := PlayerState.new_game()
	assert_false(Alistair.has_book(s, j))
	s = PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_false(Alistair.has_book(s, j), "saved")
	assert_eq(s.began, DayKey.today())
	j.logs["2020-01-01"] = ["a"]
	assert_true(Alistair.has_book(s, j), "a new game beside an older Ledger")
	j.logs.clear()
	s.began = "2099-01-01"
	assert_false(Alistair.brings_book(s, j, TODAY))
	assert_eq(s.began, TODAY, "the clock was ahead on the first day")
	assert_eq(PlayerState.from_dict({"hidden": [3, "x"], "began": "soon"}).hidden, ["x"], "broken")


func test_what_it_says_with_the_loot_suits_the_hour_and_the_sack() -> void:
	var s := _friend()
	var topic := func(day, hour):
		var said := Alistair.hand_over(s, {"day": day, "hour": hour}, true, _rng())
		assert_true(said["line"])
		return BROUGHT.filter(func(t): return said["text"] in AlistairLines.LINES[t])
	s.spoils["seconds"] = Alistair.A_NIGHT
	assert_eq(topic.call(TODAY, 4), ["brought_night"])
	assert_eq(topic.call(TODAY, 7), ["brought_morning"])
	assert_eq(topic.call(TODAY, 8), ["brought_day"], "the night's loot comes once")
	assert_eq(topic.call("2026-10-08", 12), ["brought_day"])
	assert_eq(topic.call("2026-10-08", 17), ["brought_evening"])
	assert_eq(topic.call("2026-10-08", 23), ["brought_evening"])
	assert_eq(topic.call("2026-10-09", 5), ["brought_morning"])
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.alistair["brought"], "2026-10-09")
	s.spoils["seconds"] = 3600.0
	assert_eq(topic.call("2026-10-10", 7), ["brought_day"], "an hour isn't a night")
	assert_false(Alistair.hand_over(s, AT, false, _rng())["line"], "a line would cover the sack in a low sky")
	s.spoils["seconds"] = 120.0
	var said := Alistair.hand_over(s, AT, true, _rng())
	assert_true(said["text"] in Alistair.HERE and not said["line"], "a word for a small one")
	s = PlayerState.new_game()
	s.spoils["seconds"] = Alistair.A_NIGHT
	assert_eq(Alistair.hand_over(s, AT, true, _rng())["text"], "", "too shy, before they've met")


## Its words over the battle stand in a bubble as low as Vesper's.
func test_what_it_says_with_the_loot_fits_two_rows() -> void:
	var says := VesperSays.new("Alistair")
	var width := VesperSays.WIDTH - 2.0 * VesperSays.PAD - 2.0
	for topic in BROUGHT:
		for line in AlistairLines.LINES[topic]:
			var p := TextParagraph.new()
			p.width = width
			p.add_string(line, UITheme.font("body"), VesperSays.TEXT_SIZE)
			assert_true(p.get_line_count() <= VesperSays.ROWS, line)
	says.free()


func test_it_flies_along_only_while_last_light_waits() -> void:
	var game: Node = Engine.get_main_loop().root.get_node("Game")
	var journal: Journal = game.journal
	game.journal = Journal.new()
	var owl := OwlEscort.new()
	var calls := []
	owl.say = func(text, _at, _color, _size): calls.append(text)
	var fly := func(seconds):
		for i in int(seconds * 10.0):
			owl.step(0.1, Vector2(190, 400), 720.0)
	Vesper.clock = {"day": TODAY, "hour": 16}
	fly.call(3.0)
	assert_false(owl.visible)
	Vesper.clock["hour"] = 17
	fly.call(5.0)
	assert_true(owl.visible and not owl.disabled)
	assert_eq(calls.size(), 1, "one call as it joins him")
	assert_true(Rect2(0, 0, 720, 460).encloses(Rect2(owl.position, owl.size)), "all of it on screen: %s" % owl.position)
	game.journal.add_fireside(TODAY, {}, "")
	fly.call(1.2)
	assert_true(owl.disabled, "no taps as it leaves")
	fly.call(2.0)
	assert_false(owl.visible)
	owl.free()
	Vesper.clock = {}
	game.journal = journal
