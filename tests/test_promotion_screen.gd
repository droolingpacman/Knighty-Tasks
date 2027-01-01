extends TestCase
## A promotion's own screen (PromotionScreen): it waits for the monster to fall, each rank's crest comes together into the
## crest the game shows, a tap skips to the end, the next closes it.

var _screen: PromotionScreen


func _play(rank := 13) -> void:
	_screen = PromotionScreen.new()
	Engine.get_main_loop().root.add_child(_screen)
	_screen.size = Vector2(720, 1280)
	_screen.play(rank)


func _run(seconds: float) -> void:
	for i in int(seconds * 20.0):
		_screen._process(0.05)


func _parts_on_show() -> int:
	return _screen._parts.filter(func(p): return p[1]["row"] > 0 and p[0].visible).size()


func test_it_stays_away_until_a_promotion() -> void:
	_screen = PromotionScreen.new()
	Engine.get_main_loop().root.add_child(_screen)
	assert_false(_screen.is_processing(), "or it would cover the game as it opens")
	assert_false(_screen.visible)
	_screen.free()


func test_it_waits_then_plays_to_the_crest() -> void:
	_play()
	_run(PromotionScreen.WAIT - 0.2)
	assert_false(_screen.visible, "the monster is still falling")
	_run(1.0)
	assert_true(_screen.visible)
	assert_eq(_parts_on_show(), 0, "the old crest first")
	_run(6.0)
	assert_eq(_parts_on_show(), 1)
	_screen.free()


func test_every_rank_has_an_entrance_that_ends_in_its_crest() -> void:
	assert_eq(PromotionEntrances.ALL.size(), Promotion.RANKS.size() - 1, "all but the one he starts at")
	for rank in range(1, Promotion.RANKS.size()):
		var who := Promotion.name_of(rank)
		var show: Dictionary = PromotionEntrances.ALL[rank]
		var sheet: Image = load("res://assets/sprites/icons/crests/parts/%s.png" % who.to_lower()).get_image()
		sheet.convert(Image.FORMAT_RGBA8)
		var rows := show["parts"].map(func(p): return p["row"]) as Array
		rows.sort()
		assert_eq(rows, range(1, sheet.get_height() / 56), who + ": every part comes, once")
		for p in show["parts"]:
			assert_true(p["at"] + p["secs"] <= show["peak"] + 0.001, "%s: part %d is in place by the peak" % [who, p["row"]])
		for h in show["hits"]:
			assert_true(h[4] == "" or Sound.SFX.has(h[4]), "%s: the sound %s" % [who, h[4]])
		for m in show["motes"]:
			assert_true(m.get("shape", "dot") in ["dot", "flame", "firefly"] or PromotionScreen.SHAPES.has(m["shape"]), who)
		var whole := Image.create(56, 56, false, Image.FORMAT_RGBA8)
		for row in sheet.get_height() / 56:
			whole.blend_rect(sheet, Rect2i(sheet.get_width() - 56, row * 56, 56, 56), Vector2i.ZERO)
		var crest := Promotion.crest(rank).get_image()
		crest.convert(Image.FORMAT_RGBA8)
		var off := 0
		for y in 56:
			for x in 56:
				var c := crest.get_pixel(x, y)
				if c.a > 0.95 and not c.is_equal_approx(whole.get_pixel(x, y)):
					off += 1
		assert_eq(off, 0, who + ": its parts make the crest")


func test_every_entrance_plays_through() -> void:
	for rank in range(1, Promotion.RANKS.size()):
		_play(rank)
		_run(PromotionScreen.WAIT + PromotionEntrances.ALL[rank]["peak"] + 0.1)
		var most := 0
		for i in 60:
			_run(0.05)
			most = maxi(most, _screen._motes.size())
		assert_eq(_parts_on_show(), _screen._parts.size() - 1, Promotion.name_of(rank))
		assert_true(most > 0 and most <= PromotionScreen.MAX, Promotion.name_of(rank) + " has particles")
		_screen.free()


func test_it_waits_for_an_open_pop_up() -> void:
	_play()
	var dialog := Window.new()
	Engine.get_main_loop().root.add_child(dialog)
	_run(3.0)
	assert_false(_screen.visible, "it would play behind the pop-up, unseen")
	dialog.free()
	_run(1.2)
	assert_true(_screen.visible)
	_screen.free()


func test_a_tap_as_it_opens_is_let_pass() -> void:
	_play()
	_run(PromotionScreen.WAIT + 0.2)
	_screen.next()
	assert_true(_screen._time < 1.0, "meant for what was under it")
	_screen.free()


func test_on_a_taller_screen_things_come_from_farther() -> void:
	_play()
	assert_eq(_screen._from_afar(Vector2(40, -100)), Vector2(40, -100))
	_screen.size.y = 1680
	assert_true(_screen._from_afar(Vector2(40, -100)).y < -125.0)
	assert_eq(_screen._from_afar(Vector2(40, 20)), Vector2(40, 20), "the crest itself is where it was")
	_screen.free()


func test_a_tap_skips_and_the_next_closes() -> void:
	_play()
	_run(2.0)
	_screen.next()
	_screen._process(0.05)
	assert_true(_screen.visible, "skipped to the end, not away")
	assert_eq(_screen._gains.modulate.a, 1.0, "what it gives is there")
	_screen.next()
	assert_true(_screen._closing != null, "fades out")
	_screen.close()
	assert_false(_screen.visible)
	_screen.free()
