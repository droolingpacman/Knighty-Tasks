class_name TopBar
extends PanelContainer
## Currency strip above the battle: Gold, then the task currencies (Stars, Ingots,
## Scrolls, Hearts, Crystals), and the Journal and Settings buttons.
## Combat Power shows on the Hero tab.

const BUTTON := Vector2(76, 76) ## About 43dp drawn; the bar's padding brings the touch area to 48dp.
## [icon, currency key]; "gold" is PlayerState.gold, the rest live in PlayerState.currencies.
const COUNTERS := [["coin", "gold"], ["star", "stars"], ["ingot", "ingots"], ["scroll", "scrolls"],
	["heart", "hearts"], ["crystal", "crystals"]]
const ICON := 32
const FONT := 24
const FONT_TIGHT := 22 ## When long numbers wouldn't fit at FONT (the readability minimum).

var _row: HBoxContainer
var _chips: HBoxContainer
var _labels := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.piece("topbar", 6))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 4)
	add_child(_row)
	_chips = HBoxContainer.new()
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_chips)
	for entry in COUNTERS:
		_chips.add_child(_chip(entry[0], entry[1]))
	_row.add_child(UITheme.icon_button("journal", "Journal", BUTTON, func(): JournalDialog.open(self)))
	_row.add_child(UITheme.icon_button("settings", "Settings", BUTTON, func(): SettingsDialog.open(self)))
	Game.changed.connect(refresh)
	resized.connect(_fit)
	refresh()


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


func refresh() -> void:
	var s := Game.state
	_labels["gold"].text = Stats.short(s.gold)
	for entry in COUNTERS.slice(1):
		_labels[entry[1]].text = Stats.short(s.currencies[entry[1]])
	_fit()


## Spreads the counters over the room beside the buttons, and drops the numbers to
## FONT_TIGHT when they wouldn't all fit at FONT.
func _fit() -> void:
	var width := size.x if size.x > 0 else get_viewport_rect().size.x
	var room := width - get_theme_stylebox("panel").get_minimum_size().x
	room -= 2 * BUTTON.x + 3 * _row.get_theme_constant("separation")
	var px := FONT
	var needed := _needed(px)
	if needed > room:
		px = FONT_TIGHT
		needed = _needed(px)
	for key in _labels:
		_labels[key].add_theme_font_size_override("font_size", px)
	var gap := floori((room - needed) / (COUNTERS.size() - 1))
	_chips.add_theme_constant_override("separation", clampi(gap, 0, 24))


## Width of the six counters side by side at font size `px`, without gaps.
func _needed(px: int) -> float:
	var font: Font = _labels["gold"].get_theme_font("font")
	var outline: int = _labels["gold"].get_theme_constant("outline_size")
	var total := 0.0
	for entry in COUNTERS:
		var text: String = _labels[entry[1]].text
		total += ICON - 2 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + outline
	return total
