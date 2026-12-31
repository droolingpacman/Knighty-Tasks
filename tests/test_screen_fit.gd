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


func test_reflow_columns() -> void:
	assert_eq(ReflowGrid.columns_for(696.0, 600.0, 8.0), 1, "a phone keeps one column")
	assert_eq(ReflowGrid.columns_for(1476.0, 600.0, 8.0), 2, "an opened Fold gets two")
	assert_eq(ReflowGrid.columns_for(2000.0, 600.0, 8.0, 2), 2, "capped")
	assert_eq(ReflowGrid.columns_for(100.0, 600.0, 8.0), 1, "never zero")


func test_reflow_grid_follows_its_parent() -> void:
	var parent := Control.new()
	var grid := ReflowGrid.new(300.0)
	parent.add_child(grid)
	(Engine.get_main_loop() as SceneTree).root.add_child(parent) # resized only fires in the tree
	parent.size = Vector2(1300, 100)
	assert_eq(grid.columns, 4)
	parent.size = Vector2(700, 100)
	assert_eq(grid.columns, 2)
	parent.free()


func test_groups_show_all_or_one() -> void:
	var box := Control.new()
	Engine.get_main_loop().root.add_child(box)
	var grid := ReflowGrid.new(300.0, 3)
	grid.all_or_one = true
	box.add_child(grid)
	for width in [[500.0, 1], [800.0, 1], [1000.0, 3], [800.0, 1]]:
		box.size = Vector2(width[0], 400)
		assert_eq(grid.columns, width[1], "%d wide" % width[0])
	box.free()


func test_menus_open_past_half_and_home_stays_under_it() -> void:
	var main := load("res://scripts/main.gd")
	for h in [1280.0, _canvas("fold8u_cover").y, _canvas("fold8u_open").y]:
		var menu: float = (main.menu_height(h) + NavBar.HEIGHT) / h
		var home: float = (main.menu_height(h, true) + NavBar.HEIGHT) / h
		assert_near(menu, main.MENU_SHARE, 0.001)
		assert_near(home, main.HOME_SHARE, 0.001)
		assert_true(home < 0.5 and menu > 0.5, "the battle leads at home, an open page gets more room")
	var bar := TopBar.new()
	bar.theme = UITheme.build()
	Engine.get_main_loop().root.add_child(bar)
	var left: float = 1280.0 - main.menu_height(1280.0) - NavBar.HEIGHT - bar.get_combined_minimum_size().y
	bar.free()
	assert_true(left >= main.BATTLE_HEIGHT, "under the top bar the battle keeps its least height: %s" % left)


func test_small_display_size_setting_keeps_the_plain_stretch() -> void:
	# A 20:9 phone with Android's display size a notch small (360 dpi) would grow the canvas
	# 17%: not worth changing how the game looks, so it stays as it was.
	assert_eq(ScreenFit.scale_factor(Vector2(1080, 2400), 360.0), 1.0)


func test_a_junk_low_density_is_capped() -> void:
	assert_eq(ScreenFit.scale_factor(Vector2(1080, 2400), 60.0), 0.5)
