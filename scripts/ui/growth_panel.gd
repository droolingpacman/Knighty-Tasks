class_name GrowthPanel
extends VBoxContainer
## Self › Growth: Combat Power with the x1 / x10 / x100 amount, then the Gold-bought growth stats,
## and all the hero's stats at the end of the list. Each row previews the
## real stat before and after the purchase, at the picked amount.

const STAT_ORDER := ["atk", "hp", "regen", "crit_rate", "crit_dmg", "atk_speed"]
const AMOUNTS := [1, 10, 100]
## The stat summary: [label, Stats.compute key], laid out two per line.
const SUMMARY := [["ATK", "atk"], ["HP", "hp"], ["HP Regen", "regen"], ["Attack Speed", "atk_speed"],
	["Crit Rate", "crit_rate"], ["Crit DMG", "crit_dmg"], ["Gold", "gold_find"], ["Damage/s", "dps"]]

var _amount := 1
var _rows := {}
var _summary := {}
var _power: Label
var _amount_buttons: Array[Button] = []


func _ready() -> void:
	name = "Growth"
	add_theme_constant_override("separation", 14)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	add_child(header)
	var swords := TextureRect.new()
	swords.texture = UITheme.nav_icon("power", 2)
	swords.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(swords)
	var power := VBoxContainer.new()
	power.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	power.add_theme_constant_override("separation", -4)
	header.add_child(power)
	power.add_child(UITheme.label("Combat Power", 22, UITheme.DIM))
	_power = UITheme.label("", 32, UITheme.CYAN)
	power.add_child(_power)
	for a in AMOUNTS:
		var b := UITheme.pick(UITheme.button("x%d" % a, 22))
		b.custom_minimum_size = Vector2(84, 64)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_set_amount.bind(a))
		header.add_child(b)
		_amount_buttons.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	# One column of rows on a phone, two on a wide screen.
	var stats := _row_grid()
	list.add_child(stats)
	for stat in STAT_ORDER:
		stats.add_child(_make_row(stat))
	list.add_child(UITheme.title("Totals", 26))
	list.add_child(_build_summary())

	Game.changed.connect(refresh)
	_set_amount(1)


func _row_grid() -> ReflowGrid:
	var grid := ReflowGrid.new(600.0)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	return grid


## Label/value pairs, two per line: labels dim on the left, values bright on the right.
func _build_summary() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.row(16))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 48)
	panel.add_child(columns)
	var grids: Array[GridContainer] = []
	for i in 2:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 12)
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
func _make_row(stat: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slab: StyleBoxTexture = UITheme.row(12).duplicate()
	slab.content_margin_top = 4 # the price button fills the row
	slab.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", slab)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var icon := TextureRect.new()
	icon.texture = UITheme.nav_icon("stat_" + stat)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(52, 0)
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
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
	var preview := UITheme.label("", 22, UITheme.GOOD)
	preview.clip_text = true
	text.add_child(preview)

	var buy := UITheme.button("", 24)
	buy.custom_minimum_size = Vector2(168, 84) # 48dp
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.icon = CurrencyChip.icon_of("gold")
	buy.expand_icon = false
	buy.add_theme_constant_override("icon_max_width", 32)
	UITheme.hold_repeat(buy, _buy.bind(stat))
	row.add_child(buy)

	_rows[stat] = {"title": title, "level": level, "preview": preview, "buy": buy}
	return panel


## The button Vesper's guide points at for a stat.
func guide_target(what: String) -> Control:
	return _rows[what]["buy"]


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
			r["preview"].text = Stats.text(stat, st[stat]) + " (max)"
			b.text = "MAX"
			b.disabled = true
			continue
		var info := _cost_of(stat, _amount)
		var p := Growth.preview(s, "growth", stat, info[1], stat)
		r["preview"].text = Stats.change_text(stat, p[0], p[1])
		b.text = "%s +%d" % [Stats.short(info[0]), info[1]] if info[1] > 1 else Stats.short(info[0])
		b.disabled = s.gold < Growth.cost(s, stat)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
