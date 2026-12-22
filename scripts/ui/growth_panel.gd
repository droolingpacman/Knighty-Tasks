class_name GrowthPanel
extends VBoxContainer
## "Hero" tab: Combat Power and the hero's stats in two columns, then the Gold-bought growth stats
## and task-paid training. Each row previews the real stat before and after the
## purchase, at the x1 / x10 / x100 amount picked beside the stats.

const STAT_ORDER := ["atk", "hp", "regen", "crit_rate", "crit_dmg", "atk_speed"]
const AMOUNTS := [1, 10, 100]
## The stat summary: [label, Stats.compute key], laid out two per line.
const SUMMARY := [["ATK", "atk"], ["HP", "hp"], ["Regen", "regen"], ["Speed", "atk_speed"],
	["Crit", "crit_rate"], ["Crit DMG", "crit_dmg"], ["Gold", "gold_find"], ["Damage/s", "dps"]]
const TRAINING_STAT := {"power": "atk", "vitality": "hp"}

var _amount := 1
var _rows := {}
var _training_rows := {}
var _summary := {}
var _power: Label
var _amount_buttons: Array[Button] = []


func _ready() -> void:
	name = "Hero"
	add_theme_constant_override("separation", 8)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	add_child(header)
	header.add_child(_build_summary())
	var amounts := VBoxContainer.new()
	amounts.add_theme_constant_override("separation", 4)
	header.add_child(amounts)
	for a in AMOUNTS:
		var b := UITheme.button("x%d" % a, 22)
		b.custom_minimum_size = Vector2(96, 54)
		b.toggle_mode = true
		b.pressed.connect(_set_amount.bind(a))
		amounts.add_child(b)
		_amount_buttons.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	# One column of rows on a phone, two on a wide screen.
	var stats := _row_grid()
	list.add_child(stats)
	for stat in STAT_ORDER:
		stats.add_child(_make_row(stat, "stat_" + stat, UITheme.BORDER, _buy.bind(stat), "coin"))
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 20)
	list.add_child(heading)
	var heading_text := UITheme.label("Training: paid with task rewards", 22, UITheme.CYAN)
	heading_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_text)
	for key in Balance.TRAINING:
		heading.add_child(CurrencyChip.new(Balance.TRAINING[key][0]))
	var training := _row_grid()
	list.add_child(training)
	for key in Balance.TRAINING:
		var currency: String = "crystal" if Balance.TRAINING[key][0] == "crystals" else "heart"
		training.add_child(_make_row(key, "stat_" + key, UITheme.CYAN.darkened(0.5), _train.bind(key), currency, true))

	Game.changed.connect(refresh)
	_set_amount(1)


func _row_grid() -> ReflowGrid:
	var grid := ReflowGrid.new(600.0)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	return grid


## Label/value pairs, two per line: labels dim on the left, values bright on the right.
func _build_summary() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(box)
	var power_row := HBoxContainer.new()
	power_row.add_theme_constant_override("separation", 8)
	power_row.tooltip_text = "Combat Power"
	box.add_child(power_row)
	var swords := TextureRect.new()
	swords.texture = UITheme.nav_icon("power")
	swords.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	power_row.add_child(swords)
	var power_name := UITheme.label("Combat Power", 24, UITheme.CYAN)
	power_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	power_row.add_child(power_name)
	_power = UITheme.outlined_label("", 30, UITheme.CYAN)
	_power.add_theme_constant_override("outline_size", 6)
	power_row.add_child(_power)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	box.add_child(columns)
	var grids: Array[GridContainer] = []
	for i in 2:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		columns.add_child(grid)
		grids.append(grid)
	for i in SUMMARY.size():
		var entry: Array = SUMMARY[i]
		var grid := grids[i % 2]
		grid.add_child(UITheme.label(entry[0], 22, UITheme.DIM))
		var value := UITheme.label("", 22)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
		_summary[entry[1]] = value
	return panel


## One upgrade row: icon, name and level, a "before → after" preview, and the buy button.
func _make_row(key: String, icon_name: String, border: Color, action: Callable, currency: String,
		training := false) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, border, 1, 6, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var icon := TextureRect.new()
	icon.texture = UITheme.nav_icon(icon_name)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(52, 0)
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var top := HBoxContainer.new()
	text.add_child(top)
	var title := UITheme.label("", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	top.add_child(title)
	var level := UITheme.label("", 22, UITheme.DIM)
	top.add_child(level)
	var preview_box := PanelContainer.new()
	preview_box.add_theme_stylebox_override("panel", UITheme.box(Color("101216"), UITheme.BORDER, 0, 4, 4))
	text.add_child(preview_box)
	var preview := UITheme.label("", 22, UITheme.GOOD)
	preview.clip_text = true
	preview_box.add_child(preview)

	var buy := UITheme.button("", 24)
	buy.custom_minimum_size = Vector2(170, 76)
	buy.icon = load("res://assets/sprites/icons/%s.png" % currency)
	buy.expand_icon = false
	buy.add_theme_constant_override("icon_max_width", 32)
	UITheme.hold_repeat(buy, action)
	row.add_child(buy)

	var entry := {"title": title, "level": level, "preview": preview, "buy": buy}
	if training:
		_training_rows[key] = entry
	else:
		_rows[key] = entry
	return panel


func _train(key: String) -> void:
	if Growth.train(Game.state, key):
		Game.stats_changed()


func _set_amount(a: int) -> void:
	_amount = a
	for i in AMOUNTS.size():
		_amount_buttons[i].set_pressed_no_signal(AMOUNTS[i] == a)
	refresh()


func _buy(stat: String) -> void:
	if Growth.buy(Game.state, stat, _amount) > 0:
		Sound.play("upgrade")
		Game.stats_changed()


## Total cost of the next `n` levels (stops at the cap).
func _cost_of(stat: String, n: int) -> Array:
	var lvl: int = Game.state.growth[stat]
	var cap := Balance.growth_max_level(stat)
	var total := 0.0
	var count := 0
	while count < n and (cap <= 0 or lvl + count < cap):
		total += Balance.growth_cost(stat, lvl + count)
		count += 1
	return [total, count]


func refresh() -> void:
	if _summary.is_empty() or (not is_visible_in_tree() and _summary["atk"].text != ""):
		return
	var s := Game.state
	var st := Stats.compute(s)
	for key in _summary:
		_summary[key].text = Stats.text(key, st[key])
	_power.text = Stats.short(st["power"])
	for stat in STAT_ORDER:
		var r: Dictionary = _rows[stat]
		r["title"].text = Growth.NAMES[stat]
		r["level"].text = "Lv %d" % s.growth[stat]
		var b: Button = r["buy"]
		if Growth.is_maxed(s, stat):
			r["preview"].text = Stats.text(stat, st[stat]) + "  (max)"
			b.text = "MAX"
			b.disabled = true
			continue
		var info := _cost_of(stat, _amount)
		var p := Growth.preview(s, "growth", stat, info[1], stat)
		r["preview"].text = Stats.change_text(stat, p[0], p[1])
		b.text = "%s +%d" % [Stats.short(info[0]), info[1]] if info[1] > 1 else Stats.short(info[0])
		b.disabled = s.gold < Growth.cost(s, stat)
	for key in _training_rows:
		var tr: Dictionary = _training_rows[key]
		var info: Array = Balance.TRAINING[key]
		var stat: String = TRAINING_STAT[key]
		tr["title"].text = "%s Training" % info[1]
		tr["level"].text = "Lv %d" % s.training[key]
		var p := Growth.preview(s, "training", key, 1, stat)
		tr["preview"].text = "%s %s" % [info[2], Stats.change_text(stat, p[0], p[1])]
		var c := Growth.training_cost(s, key)
		tr["buy"].text = "%d" % c
		tr["buy"].disabled = s.currencies[info[0]] < c


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
