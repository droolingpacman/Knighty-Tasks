class_name TopBar
extends PanelContainer
## Currency strip above the battle: Gold, Stars, Ingots, Scrolls, Combat Power,
## and the Journal and Settings buttons.

const BUTTON := Vector2(76, 76) ## About 43dp drawn; the bar's padding brings the touch area to 48dp.

var _labels := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.piece("topbar", 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for entry in [["coin", "gold"], ["star", "stars"], ["ingot", "ingots"], ["scroll", "scrolls"]]:
		row.add_child(_chip(entry[0], entry[1]))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var power := UITheme.outlined_label("", 24, UITheme.CYAN)
	power.add_theme_constant_override("outline_size", 6)
	power.tooltip_text = "Combat Power"
	_labels["power"] = power
	row.add_child(power)
	row.add_child(_icon_button("journal", "Journal", func(): JournalDialog.open(self)))
	row.add_child(_icon_button("settings", "Settings", func(): SettingsDialog.open(self)))
	Game.changed.connect(refresh)
	refresh()


func _icon_button(icon_name: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = tip
	b.icon = UITheme.nav_icon(icon_name)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = BUTTON
	# Iron plates with no padding, so the icon keeps its full size.
	for state in [["normal", "button"], ["hover", "button_hover"], ["pressed", "button_pressed"],
			["hover_pressed", "button_pressed"]]:
		b.add_theme_stylebox_override(state[0], UITheme.piece(state[1], 0))
	b.pressed.connect(func(): Sound.play("click"); action.call())
	return b


func _chip(icon_name: String, key: String) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/%s.png" % icon_name)
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)
	var l := UITheme.outlined_label("0", 24)
	l.add_theme_constant_override("outline_size", 6)
	l.custom_minimum_size = Vector2(60, 0)
	_labels[key] = l
	box.add_child(l)
	return box


func refresh() -> void:
	var s := Game.state
	_labels["gold"].text = Stats.short(s.gold)
	_labels["stars"].text = Stats.short(s.currencies["stars"])
	_labels["ingots"].text = Stats.short(s.currencies["ingots"])
	_labels["scrolls"].text = Stats.short(s.currencies["scrolls"])
	_labels["power"].text = "⚔" + Stats.short(Stats.compute(s)["power"])
