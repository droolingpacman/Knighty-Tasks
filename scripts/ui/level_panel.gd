class_name LevelPanel
extends VBoxContainer
## Hero › Level: the hero level and EXP bar, the points each level gives and the three
## attributes they go into (Might, Fortitude, Fortune), a free reset, and the
## Squire's Errands card.

## Attribute -> the Stats.compute key its preview shows.
const PREVIEW_STAT := {"might": "atk", "fortitude": "hp", "fortune": "exp_find"}
const PREVIEW_NAME := {"might": "ATK", "fortitude": "HP", "fortune": "EXP"} ## Fortune's Gold adds to the amulet's

var _level: Label
var _exp_text: Label
var _bar: ProgressBar
var _points: Label
var _reset: Button
var _rows := {}
var errands: ErrandsCard


func _ready() -> void:
	name = "Level"
	add_theme_constant_override("separation", 8)
	add_child(_build_header())

	var points_row := HBoxContainer.new()
	points_row.add_theme_constant_override("separation", 10)
	add_child(points_row)
	_points = UITheme.label("", 24, UITheme.GOLD)
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_points.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	points_row.add_child(_points)
	_reset = UITheme.button("Reset points", 22)
	_reset.custom_minimum_size = Vector2(0, 60)
	_reset.pressed.connect(_reset_points)
	points_row.add_child(_reset)

	for id in HeroLevel.ORDER:
		add_child(_make_row(id))

	errands = ErrandsCard.new()
	add_child(errands)

	Game.changed.connect(refresh)
	Game.journal_changed.connect(refresh) # task goals of the errand card
	refresh()


func _build_header() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.EXP.darkened(0.45), 1, 6, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_level = UITheme.outlined_label("", 32, UITheme.EXP.lightened(0.35))
	_level.add_theme_constant_override("outline_size", 6)
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_level)
	_exp_text = UITheme.label("", 22, UITheme.DIM)
	_exp_text.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(_exp_text)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.EXP))
	box.add_child(_bar)
	var note := UITheme.label("Kills, logged tasks and the daily chest give EXP. Each level gives a point.",
		22, UITheme.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	return panel


## One attribute: icon, name and points, a before → after preview, and the "+1" button.
func _make_row(id: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.texture = UITheme.nav_icon("stat_" + HeroLevel.ATTRIBUTES[id][1])
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(52, 0)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var top := HBoxContainer.new()
	text.add_child(top)
	var title := UITheme.label("%s  %s" % [HeroLevel.ATTRIBUTES[id][0], HeroLevel.per_point_text(id)], 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	top.add_child(title)
	var pts := UITheme.label("", 22, UITheme.DIM)
	top.add_child(pts)
	var preview_box := PanelContainer.new()
	preview_box.add_theme_stylebox_override("panel", UITheme.box(Color("101216"), UITheme.BORDER, 0, 4, 4))
	text.add_child(preview_box)
	var preview := UITheme.label("", 22, UITheme.GOOD)
	preview.clip_text = true
	preview_box.add_child(preview)
	var add := UITheme.button("+1", 26)
	add.custom_minimum_size = Vector2(120, 76)
	UITheme.hold_repeat(add, _spend.bind(id))
	row.add_child(add)
	_rows[id] = {"points": pts, "preview": preview, "add": add}
	return panel


func _spend(id: String) -> void:
	if HeroLevel.spend(Game.state, id) > 0:
		Sound.play("upgrade")
		Game.stats_changed()


func _reset_points() -> void:
	if HeroLevel.points_spent(Game.state) == 0:
		return
	HeroLevel.reset(Game.state)
	Sound.play("click")
	Game.stats_changed()


func refresh() -> void:
	if _rows.is_empty() or (not is_visible_in_tree() and _level.text != ""):
		return
	var s := Game.state
	_level.text = "Hero Level %d" % s.hero_level
	_exp_text.text = "%s / %s EXP" % [Stats.short(s.hero_exp), Stats.short(Balance.exp_to_next(s.hero_level))]
	_bar.value = HeroLevel.progress(s)
	var free := HeroLevel.points_free(s)
	_points.text = "Points to spend: %d" % free
	_reset.disabled = HeroLevel.points_spent(s) == 0
	for id in _rows:
		var r: Dictionary = _rows[id]
		r["points"].text = "%d pts" % s.attributes[id]
		var stat: String = PREVIEW_STAT[id]
		var p := Growth.preview(s, "attributes", id, 1, stat)
		r["preview"].text = "%s %s" % [PREVIEW_NAME[id], Stats.change_text(stat, p[0], p[1])]
		r["add"].disabled = free <= 0
	errands.refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
