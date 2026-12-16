class_name TopBar
extends PanelContainer
## Currency strip above the battle: Gold, Stars, Ingots, Scrolls, Combat Power and Settings.

var _labels := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.box(Color("0e1013"), UITheme.BORDER, 0, 0, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for entry in [["coin", "gold"], ["star", "stars"], ["ingot", "ingots"], ["scroll", "scrolls"]]:
		row.add_child(_chip(entry[0], entry[1]))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var power := UITheme.label("", 24, UITheme.CYAN)
	_labels["power"] = power
	row.add_child(power)
	var gear := Button.new()
	gear.text = "⚙"
	gear.flat = true
	gear.tooltip_text = "Settings"
	gear.add_theme_font_size_override("font_size", 30)
	gear.custom_minimum_size = Vector2(48, 44)
	gear.pressed.connect(func(): SettingsDialog.open(self))
	row.add_child(gear)
	Game.changed.connect(refresh)
	refresh()


func _chip(icon_name: String, key: String) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/%s.png" % icon_name)
	icon.custom_minimum_size = Vector2(36, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)
	var l := UITheme.label("0", 24)
	l.custom_minimum_size = Vector2(66, 0)
	_labels[key] = l
	box.add_child(l)
	return box


func refresh() -> void:
	var s := Game.state
	_labels["gold"].text = Stats.short(s.gold)
	_labels["stars"].text = Stats.short(s.currencies["stars"])
	_labels["ingots"].text = Stats.short(s.currencies["ingots"])
	_labels["scrolls"].text = Stats.short(s.currencies["scrolls"])
	_labels["power"].text = "⚔ " + Stats.short(Stats.compute(s)["power"])
