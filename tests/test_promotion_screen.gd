extends TestCase
## A promotion's own screen (PromotionScreen): it waits for the monster to fall, a tap skips to the end, the next closes it.

var _screen: PromotionScreen


func _play() -> void:
	_screen = PromotionScreen.new()
	Engine.get_main_loop().root.add_child(_screen)
	_screen.size = Vector2(720, 1280)
	_screen.play(PromotionScreen.RANK)


func _run(seconds: float) -> void:
	for i in int(seconds * 20.0):
		_screen._process(0.05)


func test_it_waits_then_plays_to_the_crest() -> void:
	_play()
	_run(PromotionScreen.WAIT - 0.2)
	assert_false(_screen.visible, "the monster is still falling")
	_run(1.0)
	assert_true(_screen.visible)
	assert_false(_screen._crest.visible, "the old crest first")
	_run(6.0)
	assert_true(_screen._crest.visible)
	assert_true(_screen._motes.size() > 0 and _screen._motes.size() <= PromotionScreen.MAX)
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


func test_its_last_frame_is_the_crest() -> void:
	var sheet := PromotionScreen.SHEET.get_image()
	var crest := Promotion.crest(PromotionScreen.RANK).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	crest.convert(Image.FORMAT_RGBA8)
	var last := sheet.get_region(Rect2i(sheet.get_width() - 56, 0, 56, 56))
	assert_eq(last.get_data(), crest.get_data())
