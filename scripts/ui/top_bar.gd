class_name TopBar
extends PanelContainer
## The strip above the battle, laid out as in most idle games: the hero's portrait with their
## level at the left, the counters the open page spends (show_counters; all six on Today)
## with a thin EXP bar under them, and a menu button at the right that holds the Journal and
## Settings. Combat Power shows on the Hero tab.

signal portrait_pressed

const BUTTON := Vector2(76, 76)
## [icon, currency key]; "gold" is PlayerState.gold, the rest live in PlayerState.currencies.
const COUNTERS := [["coin", "gold"], ["star", "stars"], ["ingot", "ingots"], ["scroll", "scrolls"],
	["heart", "hearts"], ["crystal", "crystals"]]
const ICON := 32
const FONT := 26
const FONT_TIGHT := 22 ## When long numbers wouldn't fit at FONT (the readability minimum).
const EXP_BAR := 10.0 ## Height of the EXP bar.
## The menu's entries: [id, icon, text].
const MENU := [[0, "journal", "Journal"], [1, "settings", "Settings"]]

var portrait: HeroPortrait
var menu: PopupMenu
## A tap on the menu button while the menu is open closes the popup on its press, and the button's
## release would open it again. So the button notes on its press whether the menu was open, or closed
## just now (the two can arrive in either order), and its release then leaves the menu shut.
var _menu_closed_at := -100000
var _menu_was_open := false
const REOPEN_GUARD_MS := 300
var _row: HBoxContainer
var _chips: HBoxContainer
var _labels := {}
var _shown: Array = COUNTERS.map(func(c): return c[1]) ## The currency keys on show.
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

	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 2)
	_row.add_child(middle)
	_chips = HBoxContainer.new()
	middle.add_child(_chips)
	for entry in COUNTERS:
		_chips.add_child(_chip(entry[0], entry[1]))
	middle.add_child(_build_exp())

	var menu_button := UITheme.flat_icon_button("menu", "Menu", BUTTON, _open_menu)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_button.button_down.connect(func():
		_menu_was_open = menu.visible or Time.get_ticks_msec() - _menu_closed_at < REOPEN_GUARD_MS)
	_row.add_child(menu_button)
	menu = PopupMenu.new()
	menu.name = "MenuPopup"
	menu.add_theme_font_size_override("font_size", 26)
	menu.add_theme_constant_override("v_separation", 18)
	menu.add_theme_constant_override("h_separation", 14)
	for entry in MENU:
		menu.add_icon_item(UITheme.nav_icon(entry[1]), entry[2], entry[0])
	menu.id_pressed.connect(_on_menu)
	menu.popup_hide.connect(func(): _menu_closed_at = Time.get_ticks_msec())
	add_child(menu)

	Game.changed.connect(refresh)
	resized.connect(_fit)
	refresh()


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


func _chip(icon_name: String, key: String) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", -2) # The icons have a 3 px transparent margin.
	box.tooltip_text = "Gold" if key == "gold" else Journal.CURRENCY_NAMES[key]
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/%s.png" % icon_name)
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)
	var l := UITheme.outlined_label("0", FONT)
	l.add_theme_constant_override("outline_size", 6)
	_labels[key] = l
	box.add_child(l)
	return box


## Picks which counters show (keys of COUNTERS).
func show_counters(keys: Array) -> void:
	_shown = keys
	for entry in COUNTERS:
		_labels[entry[1]].get_parent().visible = entry[1] in keys
	_fit()


func refresh() -> void:
	var s := Game.state
	_labels["gold"].text = Stats.short(s.gold)
	for entry in COUNTERS.slice(1):
		_labels[entry[1]].text = Stats.short(s.currencies[entry[1]])
	_fit()


## Spreads the counters over the room between the portrait and the menu button, and drops
## the numbers to FONT_TIGHT when they wouldn't all fit at FONT.
func _fit() -> void:
	var width := size.x if size.x > 0 else get_viewport_rect().size.x
	var room := width - get_theme_stylebox("panel").get_minimum_size().x
	room -= BUTTON.x + HeroPortrait.SIZE.x + 2 * _row.get_theme_constant("separation")
	var px := FONT
	var needed := _needed(px)
	if needed > room:
		px = FONT_TIGHT
		needed = _needed(px)
	for key in _labels:
		_labels[key].add_theme_font_size_override("font_size", px)
	var gap := floori((room - needed) / maxi(_shown.size() - 1, 1))
	_chips.add_theme_constant_override("separation", clampi(gap, 0, 44))


## Width of the counters on show side by side at font size `px`, without gaps.
func _needed(px: int) -> float:
	var font: Font = _labels["gold"].get_theme_font("font")
	var outline: int = _labels["gold"].get_theme_constant("outline_size")
	var total := 0.0
	for entry in COUNTERS:
		if entry[1] not in _shown:
			continue
		var text: String = _labels[entry[1]].text
		total += ICON - 2 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + outline
	return total
