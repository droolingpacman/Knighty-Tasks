class_name StageBar
extends Button
## The bar across the top of the battle: where the knight is ("Rotwood Hollow
## III"), the land and stage number, and kill progress toward the boss. Tapping
## it opens the region map.

const PIP := Vector2(14, 8)
const PIP_GAP := 4.0

var _place: Label
var _land: Label
var _pips: Control
var _kills := 0
var _boss := false


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	var plate := UITheme.box(Color(0.03, 0.03, 0.05, 0.66), UITheme.BORDER, 2, 6, 8)
	var lit := UITheme.box(Color(0.10, 0.09, 0.08, 0.78), UITheme.GOLD.darkened(0.3), 2, 6, 8)
	add_theme_stylebox_override("normal", plate)
	add_theme_stylebox_override("hover", lit)
	add_theme_stylebox_override("pressed", lit)
	add_theme_stylebox_override("hover_pressed", lit)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pressed.connect(func(): Sound.play("click"))

	_place = UITheme.outlined_label("", 28, Color("f4ecd8"))
	_place.position = Vector2(14, 6)
	_land = UITheme.outlined_label("", 18, UITheme.DIM.lightened(0.25))
	_land.position = Vector2(14, 44)
	var map := UITheme.outlined_label("Map ▾", 20, UITheme.GOLD)
	map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map.position = Vector2(-86, 10)
	_pips = Control.new()
	_pips.draw.connect(_draw_pips)
	for c in [_place, _land, map, _pips]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)


## Called every frame by the battle view.
func show_progress(stage: int, kills: int, boss: bool) -> void:
	var place := Biomes.place_name(stage)
	if _place.text != place:
		_place.text = place
		_land.text = "%s · Stage %s" % [Biomes.for_stage(stage)["name"], Balance.stage_name(stage)]
	var n := Balance.KILLS_PER_STAGE
	_pips.position = Vector2(size.x - 14 - n * (PIP.x + PIP_GAP) + PIP_GAP, 52)
	if kills != _kills or boss != _boss:
		_kills = kills
		_boss = boss
		_pips.queue_redraw()


func _draw_pips() -> void:
	for i in Balance.KILLS_PER_STAGE:
		var filled := i < _kills or _boss
		var r := Rect2(Vector2(i * (PIP.x + PIP_GAP), 0), PIP)
		_pips.draw_rect(r.grow(1), UITheme.INK)
		_pips.draw_rect(r, UITheme.CRIMSON.lightened(0.15) if filled else Color(1, 1, 1, 0.12))
