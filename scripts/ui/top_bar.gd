class_name TopBar
extends PanelContainer
## The strip above the battle, laid out as in most idle games: the hero's portrait with their
## level and rank crest at the left, the COUNTERS with a thin EXP bar under them, and a menu button
## at the right that holds Past pages and Settings. Hearts and Crystals show beside the training that spends
## them (CurrencyChip), and Combat Power on the Self tab.

signal portrait_pressed
signal crest_pressed

const BUTTON := Vector2(76, 76) ## About 43dp drawn; the bar's padding brings the touch area to 48dp.
const COUNTERS := ["gold", "stars", "ingots", "scrolls"]
const GAP := [8.0, 32.0] ## Least and most between two counters: four with long amounts just fit on a phone.
const CREST := Vector2(64, 76) ## The crest is 32x32 art at 2x, in a taller touch area.
const EXP_BAR := 10.0 ## Height of the EXP bar.
## The menu's entries: [id, icon, text].
const MENU := [[0, "journal", "Past pages"], [1, "settings", "Settings"]]

var portrait: HeroPortrait
var menu: PopupMenu
## A tap on the menu button while the menu is open closes the popup on its press, and the button's
## release would open it again. So the button notes on its press whether the menu was open, or closed
## just now (the two can arrive in either order), and its release then leaves the menu shut.
var _menu_closed_at := -100000
var _menu_was_open := false
const REOPEN_GUARD_MS := 300
var _row: HBoxContainer
var _crest: TextureButton
var _chips := HBoxContainer.new()
var _strip := Control.new() ## What the counters have room in. Not a container, so they never push the bar wider than the screen.
var _crest_rank := -1
var _exp_bar: ProgressBar
var _exp_label: Label
var _exp_shown := -1.0


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.piece("topbar", 6))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	add_child(_row)
	portrait = HeroPortrait.new()
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.pressed.connect(portrait_pressed.emit)
	_row.add_child(portrait)
	_crest = TextureButton.new()
	_crest.name = "Crest"
	_crest.custom_minimum_size = CREST
	_crest.ignore_texture_size = true
	_crest.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_crest.pressed.connect(func(): Sound.play("click"); crest_pressed.emit())
	_row.add_child(_crest)

	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 2)
	_row.add_child(middle)
	middle.add_child(_strip)
	_strip.add_child(_chips)
	for key in COUNTERS:
		var chip := CurrencyChip.new(key, 26)
		chip.name = key
		_chips.add_child(chip)
	_strip.resized.connect(_space_out)
	_chips.minimum_size_changed.connect(_space_out)
	_space_out()
	middle.add_child(_build_exp())

	var menu_button := UITheme.flat_icon_button("menu", "Menu", BUTTON, _open_menu)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_button.button_down.connect(func():
		_menu_was_open = menu.visible or Time.get_ticks_msec() - _menu_closed_at < REOPEN_GUARD_MS)
	_row.add_child(menu_button)
	menu = PopupMenu.new()
	menu.name = "MenuPopup"
	menu.add_theme_font_size_override("font_size", 26)
	menu.add_theme_constant_override("v_separation", 12)
	menu.add_theme_constant_override("h_separation", 14)
	for entry in MENU:
		menu.add_icon_item(UITheme.nav_icon(entry[1]), entry[2], entry[0])
	menu.id_pressed.connect(_on_menu)
	menu.popup_hide.connect(func(): _menu_closed_at = Time.get_ticks_msec())
	add_child(menu)

	_show_crest()


func counter(key: String) -> CurrencyChip:
	return _chips.get_child(COUNTERS.find(key))


## The counters share out the room their amounts leave.
func _space_out() -> void:
	var taken := 0.0
	for chip in _chips.get_children():
		taken += chip.get_combined_minimum_size().x
	var gap := int(clampf((_strip.size.x - taken) / (COUNTERS.size() - 1), GAP[0], GAP[1]))
	if gap != _chips.get_theme_constant("separation"):
		_chips.add_theme_constant_override("separation", gap)
	_strip.custom_minimum_size.y = _chips.get_combined_minimum_size().y


## The end of the EXP bar's fill, on the screen: where EXP flies to.
func exp_spot() -> Vector2:
	return _exp_bar.global_position + _exp_bar.size * Vector2(_exp_bar.value, 0.5)


## The thin EXP bar toward the next level, with the percentage at its end.
func _build_exp() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_exp_bar = ProgressBar.new()
	_exp_bar.name = "ExpBar"
	_exp_bar.show_percentage = false
	_exp_bar.custom_minimum_size = Vector2(0, EXP_BAR)
	_exp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_exp_bar.max_value = 1.0
	_exp_bar.step = 0.0
	_exp_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.EXP))
	_exp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_exp_bar)
	_exp_label = UITheme.outlined_label("0.0%", 22, UITheme.EXP.lightened(0.45))
	_exp_label.add_theme_constant_override("outline_size", 6)
	_exp_label.custom_minimum_size = Vector2(76, 0)
	_exp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_exp_label)
	return row


## Kills add EXP many times a second, so the level and bar follow the state every frame.
func _process(_delta: float) -> void:
	var s := Game.state
	portrait.show_level(s.hero_level)
	if s.rank != _crest_rank:
		_show_crest()
	var p := HeroLevel.progress(s)
	if p != _exp_shown:
		_exp_shown = p
		_exp_bar.value = p
		_exp_label.text = "%.1f%%" % (floorf(p * 1000.0) / 10.0)


func _open_menu() -> void:
	if _menu_was_open:
		_menu_was_open = false
		menu.hide()
		return
	var button: Control = _row.get_child(_row.get_child_count() - 1)
	menu.reset_size()
	var at := button.get_screen_position() + Vector2(button.size.x - menu.size.x, button.size.y + 4)
	menu.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


func _on_menu(id: int) -> void:
	Sound.play("click")
	match id:
		0:
			JournalDialog.open(self)
		1:
			SettingsDialog.open(self)


func _show_crest() -> void:
	_crest_rank = Game.state.rank
	_crest.texture_normal = Promotion.crest(_crest_rank)
	_crest.tooltip_text = Promotion.name_of(_crest_rank)
