extends TestCase
## Scaling the game to the phone's screen (scripts/ui/screen_fit.gd).


func _canvas(device: String) -> Vector2:
	var d: Dictionary = ScreenFit.DEVICES[device]
	return ScreenFit.canvas_size(Vector2(d["size"]), d["dpi"])


func test_a_plain_phone_keeps_the_design_width() -> void:
	var c := _canvas("phone")
	assert_near(c.x, ScreenFit.BASE.x, 1.0)
	assert_near(c.y, ScreenFit.BASE.y, 1.0)


func test_fold_cover_is_a_taller_phone() -> void:
	# 1080 x 2520 (21:9): the width still fits 720, the rest is extra height.
	var c := _canvas("fold8u_cover")
	assert_near(c.x, ScreenFit.BASE.x, 1.0)
	assert_true(c.y > 1600.0, "extra height on the cover: %s" % c)


func test_fold_open_gets_more_room_not_bigger_art() -> void:
	# The inner screen has the cover's pixel density, so things keep their size on the
	# glass and the canvas grows instead of everything being drawn 30% bigger.
	var c := _canvas("fold8u_open")
	assert_true(c.x > 1400.0, "wide canvas when unfolded: %s" % c)
	assert_true(c.y > 1600.0, "tall canvas when unfolded: %s" % c)
	var cover: Dictionary = ScreenFit.DEVICES["fold8u_cover"]
	var open: Dictionary = ScreenFit.DEVICES["fold8u_open"]
	var cover_px := float(cover["size"].x) / _canvas("fold8u_cover").x
	var open_px := float(open["size"].x) / c.x
	assert_near(open_px, cover_px, 0.05, "screen pixels per canvas pixel match")


func test_never_smaller_than_the_design() -> void:
	# A small, dense phone: the layout needs 720 x 1280, so it shrinks to fit rather than overflow.
	var c := ScreenFit.canvas_size(Vector2(720, 1280), 600.0)
	assert_near(c.x, ScreenFit.BASE.x, 1.0)
	assert_near(c.y, ScreenFit.BASE.y, 1.0)
	assert_near(ScreenFit.scale_factor(Vector2(720, 1280), 600.0), 1.0, 0.001)


func test_unknown_density_changes_nothing() -> void:
	assert_eq(ScreenFit.scale_factor(Vector2(2256, 2504), 0.0), 1.0)


func test_halved_simulation_gives_the_same_canvas() -> void:
	# screenshot.gd device= renders at half size with half the density.
	var d: Dictionary = ScreenFit.DEVICES["fold8u_open"]
	var full := ScreenFit.canvas_size(Vector2(d["size"]), d["dpi"])
	var half := ScreenFit.canvas_size(Vector2(d["size"]) * 0.5, d["dpi"] * 0.5)
	assert_near(half.x, full.x, 1.0)
	assert_near(half.y, full.y, 1.0)
