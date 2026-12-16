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
	assert_eq(box.get_child_count(), 3) # heading, divider, text
	assert_eq(d.get_ok_button().theme_type_variation, "AccentButton")
	d.free()
