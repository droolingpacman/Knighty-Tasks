class_name GrowthPanel
extends VBoxContainer
## "Hero" tab: a stat summary plus the Gold-bought growth stats, with a
## x1 / x10 / x100 buy amount toggle (like most idle RPGs).

const STAT_ORDER := ["atk", "hp", "regen", "crit_rate", "crit_dmg", "atk_speed"]
const AMOUNTS := [1, 10, 100]

var _amount := 1
var _rows := {}
var _training_rows := {}
var _summary: Label
var _amount_buttons: Array[Button] = []


func _ready() -> void:
	name = "Hero"
	add_theme_constant_override("separation", 8)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	add_child(header)
	_summary = UITheme.label("", 21, UITheme.DIM)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_summary)
	for a in AMOUNTS:
		var b := UITheme.button("x%d" % a, 22)
		b.custom_minimum_size = Vector2(76, 52)
		b.toggle_mode = true
		b.pressed.connect(_set_amount.bind(a))
		header.add_child(b)
		_amount_buttons.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for stat in STAT_ORDER:
		list.add_child(_make_row(stat))
	var heading := UITheme.label("Training: paid with task rewards", 20, UITheme.CYAN)
	list.add_child(heading)
	for key in Balance.TRAINING:
		list.add_child(_make_training_row(key))

	Game.changed.connect(refresh)
	_set_amount(1)


func _make_row(stat: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var title := UITheme.label("", 26)
	var detail := UITheme.label("", 20, UITheme.DIM)
	text.add_child(title)
	text.add_child(detail)

	var buy := UITheme.button("", 22)
	buy.custom_minimum_size = Vector2(200, 64)
	buy.icon = load("res://assets/sprites/icons/coin.png")
	buy.expand_icon = false
	buy.add_theme_constant_override("icon_max_width", 32)
	buy.pressed.connect(_buy.bind(stat))
	row.add_child(buy)

	_rows[stat] = {"title": title, "detail": detail, "buy": buy}
	return panel


func _make_training_row(key: String) -> Control:
	var info: Array = Balance.TRAINING[key]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.CYAN.darkened(0.5), 1, 6, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var title := UITheme.label("", 26)
	var detail := UITheme.label("", 20, UITheme.DIM)
	text.add_child(title)
	text.add_child(detail)
	var buy := UITheme.button("", 22)
	buy.custom_minimum_size = Vector2(200, 64)
	buy.icon = load("res://assets/sprites/icons/%s.png" % ("crystal" if info[0] == "crystals" else "heart"))
	buy.add_theme_constant_override("icon_max_width", 32)
	buy.pressed.connect(_train.bind(key))
	row.add_child(buy)
	_training_rows[key] = {"title": title, "detail": detail, "buy": buy}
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
	if _summary == null or (not is_visible_in_tree() and _summary.text != ""):
		return
	var s := Game.state
	var st := Stats.compute(s)
	_summary.text = "ATK %s · HP %s · Regen %s/s\nCrit %.1f%% ×%.2f · Speed %.2f/s · Gold +%d%%" % [
		Stats.short(st["atk"]), Stats.short(st["hp"]), Stats.short(st["regen"]),
		st["crit_rate"] * 100.0, st["crit_dmg"], st["atk_speed"], roundi(st["gold_find"] * 100.0 - 100.0)]
	for stat in STAT_ORDER:
		var r: Dictionary = _rows[stat]
		var lvl: int = s.growth[stat]
		r["title"].text = "%s  Lv %d" % [Growth.NAMES[stat], lvl]
		r["detail"].text = Growth.per_level_text(stat) + " per level"
		var b: Button = r["buy"]
		if Growth.is_maxed(s, stat):
			b.text = "MAX"
			b.disabled = true
			continue
		var info := _cost_of(stat, _amount)
		var cost: float = info[0]
		b.text = "%s  +%d" % [Stats.short(cost), info[1]]
		b.disabled = s.gold < Growth.cost(s, stat)
	for key in _training_rows:
		var tr: Dictionary = _training_rows[key]
		var info: Array = Balance.TRAINING[key]
		var pct: float = Balance.POWER_TRAINING_PCT if key == "power" else Balance.VITALITY_TRAINING_PCT
		tr["title"].text = "%s Training  Lv %d" % [info[1], s.training[key]]
		tr["detail"].text = "+%d%% %s per level · have %d %s" % [pct, info[2], s.currencies[info[0]], Journal.CURRENCY_NAMES[info[0]]]
		var c := Growth.training_cost(s, key)
		tr["buy"].text = "%d" % c
		tr["buy"].disabled = s.currencies[info[0]] < c


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
