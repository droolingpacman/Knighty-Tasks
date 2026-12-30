extends TestCase
## What Vesper and Alistair wear on which days (Wardrobe), the art for it, and that everything that draws them puts it on.

const PLAIN := "2026-11-11" ## No occasion.


func _on(day: String, hour := 21) -> void:
	Vesper.clock = {"day": day, "hour": hour}


func _done() -> void:
	Vesper.clock = {}
	Wardrobe.preview = ""


func test_the_days_of_each_occasion() -> void:
	for d in [["2026-12-30", "christmas"], ["2026-12-31", "new_year"], ["2027-01-01", "new_year"], ["2027-01-02", "new_year"], ["2027-01-03", ""],
			["2027-02-09", ""], ["2027-02-10", "valentine"], ["2027-02-14", "valentine"], ["2027-02-15", ""],
			["2027-03-24", ""], ["2027-03-25", "easter"], ["2027-03-28", "easter"], ["2027-03-29", "easter"], ["2027-03-30", ""],
			["2027-06-17", ""], ["2027-06-21", "midsummer"], ["2027-06-25", ""],
			["2026-10-23", ""], ["2026-10-24", "halloween"], ["2026-10-31", "halloween"], ["2026-11-01", ""],
			["2026-11-22", ""], ["2026-11-23", "thanksgiving"], ["2026-11-26", "thanksgiving"], ["2026-11-29", "thanksgiving"], ["2026-11-30", ""],
			["2026-12-11", ""], ["2026-12-12", "christmas"], ["2026-12-25", "christmas"], [PLAIN, ""]]:
		assert_eq(Wardrobe.occasion(d[0]), d[1], d[0])


func test_they_are_dressed_on_the_holidays_they_speak_of() -> void:
	var dressed := {"new_year": "new_year", "new_year_eve": "new_year", "valentine": "valentine", "easter": "easter", "solstice_summer": "midsummer",
		"halloween": "halloween", "thanksgiving": "thanksgiving", "solstice_winter": "christmas", "christmas_eve": "christmas", "christmas": "christmas"}
	var met := {}
	for year in range(2026, 2036):
		var day := "%d-01-01" % year
		while day.begins_with(str(year)):
			var holiday := Talk.holiday(day)
			if dressed.has(holiday):
				assert_eq(Wardrobe.occasion(day), dressed[holiday], day)
				met[holiday] = true
			day = DayKey.shift(day, 1)
	assert_eq(met.size(), dressed.size(), "every holiday came by")


func test_every_theme_of_the_calendar_has_a_border() -> void:
	for id in Wardrobe.OCCASIONS.map(func(o): return o["id"]) + ["april_fools", "friday_13"]:
		assert_true(ResourceLoader.exists("res://assets/sprites/ui/day_%s.png" % id), id)
	assert_eq(Wardrobe.theme("2026-02-13"), "valentine", "a Friday the 13th before Valentine's")
	assert_eq(Wardrobe.event_name("2026-02-13"), "Friday the 13th")
	assert_eq(Wardrobe.theme("2026-11-13"), "friday_13")
	assert_eq(Wardrobe.theme("2025-04-01"), "april_fools")


func test_thanksgiving_is_the_fourth_thursday() -> void:
	assert_eq([2024, 2026, 2029, 2030].map(func(y): return Talk.thanksgiving(y)), ["2024-11-28", "2026-11-26", "2029-11-22", "2030-11-28"])


func test_every_outfit_is_laid_out_as_the_original() -> void:
	for art in [Wardrobe.VESPER, Wardrobe.VESPER_AT_DOOR, Wardrobe.ALISTAIR]:
		_on(PLAIN)
		assert_eq(Wardrobe.worn(art), "")
		var original := Wardrobe.sheet(art)
		assert_eq(original.resource_path, art % "")
		for o in Wardrobe.OCCASIONS:
			Wardrobe.preview = o["id"]
			assert_eq(Wardrobe.worn(art), o["id"], art)
			var sheet := Wardrobe.sheet(art)
			assert_true(sheet != original, o["id"])
			assert_eq(sheet.get_size(), original.get_size(), art % o["id"])
		_done()


func test_who_has_no_outfit_keeps_to_the_everyday_look() -> void:
	_on("2026-10-31")
	assert_eq(Wardrobe.worn("res://assets/sprites/owl/perch%s.png"), "")
	assert_eq(Wardrobe.sheet("res://assets/sprites/owl/perch%s.png").resource_path, "res://assets/sprites/owl/perch.png")
	Wardrobe.preview = Wardrobe.EVERYDAY
	assert_eq(Wardrobe.worn(Wardrobe.VESPER), "", "undressed on purpose")
	assert_eq(Wardrobe.topic(Wardrobe.VESPER), "")
	_done()


func test_both_have_something_to_say_about_it() -> void:
	var s := PlayerState.new_game()
	var j := Journal.new()
	s.alistair["met"] = true
	s.vesper["last_visit"] = PLAIN
	for o in Wardrobe.OCCASIONS:
		Wardrobe.preview = o["id"]
		var topic: String = "wears_" + o["id"]
		assert_true(VesperLines.LINES[topic].size() >= 3, topic)
		assert_true(AlistairLines.LINES[topic].size() >= 3, topic)
		assert_true(Vesper.events(s, j, {"day": PLAIN, "hour": 11})[1].any(func(e): return e["topic"] == topic), "Vesper, " + topic)
		assert_true(Alistair.remarks(s, j, {"day": PLAIN, "hour": 21}, false).has(topic), "Alistair, " + topic)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var worn := range(200).filter(func(_i): return Alistair.chat(s, rng)["topic"].begins_with("wears_")).size()
	assert_eq(worn, AlistairLines.LINES["wears_christmas"].size(), "each once, then it leaves it be")
	Wardrobe.preview = Wardrobe.EVERYDAY
	assert_false(range(50).any(func(_i): return Alistair.chat(s, rng)["topic"].begins_with("wears_")))
	_done()


func test_the_talk_shows_the_whole_hat() -> void:
	for o in Wardrobe.OCCASIONS:
		var head := load(Wardrobe.ALISTAIR % ("_" + o["id"])).get_image().get_region(Rect2i(0, 0, Owl.SIDE, Owl.SIDE)) as Image
		var top := head.get_used_rect().position.y
		var frame := FiresideTalk.FACE.position.y - (FiresideTalk.HAT_ROOM if o["id"] in FiresideTalk.HATS else 0)
		assert_true(top >= frame, "%s begins at %d, its picture at %d" % [o["id"], top, frame])


func test_everything_that_draws_them_dresses_them() -> void:
	_on(PLAIN)
	var root: Window = Engine.get_main_loop().root
	var keeper := Shopkeeper.new()
	var says := VesperSays.new()
	var talk := FiresideTalk.new()
	var owl := Owl.new()
	var escort := OwlEscort.new()
	for node in [keeper, says, talk, owl, escort]:
		root.add_child(node)
	assert_eq(keeper.sheet.resource_path, Wardrobe.VESPER % "")
	assert_eq(owl.texture.resource_path, Wardrobe.ALISTAIR % "")
	_on("2026-10-31") # the day changes with all of them already there
	keeper.speak({"text": "x", "happy": false})
	says.say("x")
	talk.chat()
	owl.come()
	escort.refresh()
	for t in [keeper.sheet, says._face.texture.atlas]:
		assert_eq(t.resource_path, Wardrobe.VESPER % "_halloween")
	for t in [talk._face.atlas, owl.texture, escort._bird.texture]:
		assert_eq(t.resource_path, Wardrobe.ALISTAIR % "_halloween")
	for node in [keeper, says, talk, owl, escort]:
		node.free()
	_done()


func test_the_cheat_goes_through_the_outfits_and_back_to_the_date() -> void:
	var d := CheatsDialog.open(Engine.get_main_loop().root)
	var next: Button = d.find_child("NextOutfit", true, false)
	var shown: Label = d.find_child("Dressed", true, false)
	assert_eq(shown.text, "Outfits: by the date")
	next.pressed.emit()
	assert_eq(Wardrobe.preview, Wardrobe.EVERYDAY)
	next.pressed.emit()
	assert_eq(Wardrobe.preview, "new_year")
	assert_eq(shown.text, "Outfits: New Year")
	for i in Wardrobe.OCCASIONS.size():
		next.pressed.emit()
	assert_eq(Wardrobe.preview, "")
	d.free()
	_done()
