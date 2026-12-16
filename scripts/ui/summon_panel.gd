class_name SummonPanel
extends VBoxContainer
## "Summon" tab: three banners (Weapons, Armor, Accessories). Each pull costs
## Stars; pulling raises the banner's summon level, which improves the odds.

const AMOUNTS := [1, 10, 30]
const BANNER_ICONS := {"weapon": "weapon_3", "armor": "armor_3", "accessory": "ring_3"}

var _rows := {}
var _results: GridContainer
var _results_title: Label
var _odds: Label


func _ready() -> void:
	name = "Summon"
	add_theme_constant_override("separation", 8)
	for banner in GearDB.BANNERS:
		add_child(_make_banner(banner))

	var res_panel := PanelContainer.new()
	res_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	res_panel.add_theme_stylebox_override("panel", UITheme.box(Color("101216"), UITheme.BORDER, 1, 6, 8))
	add_child(res_panel)
	var res_box := VBoxContainer.new()
	res_panel.add_child(res_box)
	_results_title = UITheme.label("", 20, UITheme.DIM)
	_results_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_box.add_child(_results_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	res_box.add_child(scroll)
	_results = GridContainer.new()
	_results.columns = 10
	_results.add_theme_constant_override("h_separation", 4)
	_results.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_results)
	_odds = UITheme.label("", 17, UITheme.DIM)
	_odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_box.add_child(_odds)

	Game.changed.connect(refresh)
	refresh()


func _make_banner(banner: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/gear/%s.png" % BANNER_ICONS[banner])
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var title := UITheme.label("", 23)
	text.add_child(title)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UITheme.box(UITheme.CYAN.darkened(0.3), UITheme.CYAN, 0, 3, 0))
	text.add_child(bar)
	var sub := UITheme.label("", 16, UITheme.DIM)
	text.add_child(sub)

	var buttons: Array[Button] = []
	for a in AMOUNTS:
		var b := UITheme.button("x%d\n★%d" % [a, a * Balance.SUMMON_COST], 19)
		b.custom_minimum_size = Vector2(76, 72)
		b.pressed.connect(_summon.bind(banner, a))
		b.mouse_entered.connect(_show_odds.bind(banner))
		row.add_child(b)
		buttons.append(b)
	_rows[banner] = {"title": title, "bar": bar, "sub": sub, "buttons": buttons}
	return panel


func _summon(banner: String, count: int) -> void:
	var results := Armory.summon(Game.state, banner, count, Game.rng)
	if results.is_empty():
		return
	Game.gear_changed()
	_show_results(banner, results)


func _show_results(banner: String, results: Array) -> void:
	for c in _results.get_children():
		c.queue_free()
	var best := 0
	for i in results.size():
		var r: Dictionary = results[i]
		best = maxi(best, r["rank"])
		var tile := _result_tile(r)
		_results.add_child(tile)
		# Quick staggered reveal, brighter grades pop a little bigger.
		tile.modulate.a = 0.0
		tile.pivot_offset = Vector2(26, 26)
		var t := tile.create_tween()
		t.tween_interval(0.04 * i)
		t.tween_property(tile, "modulate:a", 1.0, 0.12)
		if Balance.grade_of(r["rank"]) >= 3:
			t.tween_property(tile, "scale", Vector2(1.25, 1.25), 0.1)
			t.tween_property(tile, "scale", Vector2.ONE, 0.1)
	_results_title.text = "%s ×%d — best: %s" % [GearDB.BANNER_NAMES[banner], results.size(), GearDB.full_name(_best_slot(results, best), best)]
	_results_title.add_theme_color_override("font_color", GearDB.grade_color(best))
	_show_odds(banner)


static func _best_slot(results: Array, rank: int) -> String:
	for r in results:
		if r["rank"] == rank:
			return r["slot"]
	return results[0]["slot"]


func _result_tile(r: Dictionary) -> Control:
	var rank: int = r["rank"]
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(52, 52)
	var c := GearDB.grade_color(rank)
	tile.add_theme_stylebox_override("panel", UITheme.box(c.darkened(0.75), c, 2, 4, 0))
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/gear/%s_%d.png" % [r["slot"], Balance.grade_of(rank)])
	icon.position = Vector2(4, 4)
	icon.size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.add_child(icon)
	var tier := UITheme.outlined_label(str(Balance.tier_of(rank) + 1), 13, UITheme.GOLD)
	tier.position = Vector2(3, -2)
	tile.add_child(tier)
	if r["new"]:
		var n := UITheme.outlined_label("NEW", 12, UITheme.GOOD)
		n.position = Vector2(18, 34)
		tile.add_child(n)
	return tile


func _show_odds(banner: String) -> void:
	var lvl := Balance.summon_level(Game.state.summons[banner]["pulls"])
	var odds := Balance.grade_odds(lvl)
	var parts := []
	for g in odds.size():
		parts.append("%s %s%%" % [Balance.GRADES[g], _odds_text(odds[g])])
	_odds.text = "%s Lv %d odds: %s" % [GearDB.BANNER_NAMES[banner], lvl, ", ".join(parts)]


static func _odds_text(v: float) -> String:
	if v >= 10.0:
		return "%d" % roundi(v)
	if v >= 1.0:
		return "%.1f" % v
	return "%.2f" % v


func refresh() -> void:
	var s := Game.state
	for banner in _rows:
		var r: Dictionary = _rows[banner]
		var info: Dictionary = s.summons[banner]
		var pulls: int = info["pulls"]
		var lvl := Balance.summon_level(pulls)
		r["title"].text = "%s  ·  Lv %d" % [GearDB.BANNER_NAMES[banner], lvl]
		var bar: ProgressBar = r["bar"]
		if lvl >= Balance.SUMMON_LEVEL_PULLS.size():
			bar.max_value = 1
			bar.value = 1
			r["sub"].text = "Max level · pity %d/%d" % [info["pity"], Balance.PITY_PULLS]
		else:
			var lo: int = Balance.SUMMON_LEVEL_PULLS[lvl - 1]
			var hi: int = Balance.SUMMON_LEVEL_PULLS[lvl]
			bar.max_value = hi - lo
			bar.value = pulls - lo
			r["sub"].text = "%d/%d to Lv %d · Moonsteel+ pity %d/%d" % [pulls - lo, hi - lo, lvl + 1, info["pity"], Balance.PITY_PULLS]
		var buttons: Array = r["buttons"]
		for i in AMOUNTS.size():
			buttons[i].disabled = s.currencies["stars"] < AMOUNTS[i] * Balance.SUMMON_COST
	if _results.get_child_count() == 0:
		_results_title.text = "Spend Stars to summon gear. Stars come from clearing stages (and soon, your tasks)."
		_show_odds("weapon")
