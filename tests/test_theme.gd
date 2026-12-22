extends TestCase
## The medieval menu theme (scripts/ui/ui_theme.gd) and its art.


func test_every_piece_has_art() -> void:
	for piece_name in UITheme.MARGINS:
		assert_true(ResourceLoader.exists(UITheme.UI_DIR % piece_name), piece_name)
	for icon in ["toggle_on", "toggle_off", "check_on", "check_off", "grabber", "divider"]:
		assert_true(ResourceLoader.exists(UITheme.UI_DIR % icon), icon)


func test_theme_has_accent_buttons() -> void:
	var t := UITheme.build()
	assert_true(t.is_type_variation("AccentButton", "Button"))
	assert_true(t.get_stylebox("normal", "AccentButton") is StyleBoxTexture)
	assert_true(t.default_font != null)


func test_box_is_cached_and_sized() -> void:
	var a := UITheme.box(UITheme.PANEL, UITheme.BORDER, 2, 6, 10)
	assert_true(a == UITheme.box(UITheme.PANEL, UITheme.BORDER, 2, 6, 10))
	assert_false(a == UITheme.box(UITheme.PANEL, UITheme.GOLD, 2, 6, 10))
	assert_eq(a.content_margin_left, 10.0)


func test_fonts_load() -> void:
	assert_true(UITheme.font("body") != null)
	assert_true(UITheme.font("title") != null)


func test_frame_dialog() -> void:
	var d := AcceptDialog.new()
	var box := UITheme.frame_dialog(d, "Hello", "Some text")
	assert_true(d.borderless)
	assert_eq(d.title, "Hello")
	assert_eq(box.get_child_count(), 2) # the title band, text
	assert_eq(d.get_ok_button().theme_type_variation, "AccentButton")
	d.free()
	var closer := AcceptDialog.new()
	closer.ok_button_text = "Done"
	UITheme.frame_dialog(closer, "Hello")
	assert_true(closer.get_ok_button().theme_type_variation != "AccentButton", "a button that only closes stays plain")
	closer.free()


func test_a_pop_up_dims_what_it_opened_from() -> void:
	var root: Window = Engine.get_main_loop().root
	var layers := func(at: Node) -> int:
		return at.get_children().filter(func(c): return c is CanvasLayer and c.layer == Scrim.LAYER).size()
	var before: int = layers.call(root)
	var d := AcceptDialog.new()
	UITheme.frame_dialog(d, "First")
	root.add_child(d)
	d.popup_centered()
	assert_eq(layers.call(root), before + 1, "the game is dimmed")
	var inner := AcceptDialog.new()
	UITheme.frame_dialog(inner, "Second")
	d.add_child(inner)
	inner.popup_centered()
	assert_eq(layers.call(d), 1, "a pop-up over a pop-up dims that one")
	assert_eq(layers.call(root), before + 1, "not the game again")
	d.free()
