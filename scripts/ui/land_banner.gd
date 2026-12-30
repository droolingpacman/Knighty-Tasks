class_name LandBanner
extends Button
## One land on the region map: a strip of its battle background with its name
## and stages. Dimmed with a lock while the land is out of reach.

const ART_SCALE := 2.0 ## Background art pixels to screen pixels (the battle uses 3).
const GROUND_ROW := 137 ## Art row where the road starts, as in BattleView.

var land := 0
var locked := false
var current := false ## The knight is in this land now.
var opened := false: ## Its stages show under it.
	set(v):
		opened = v
		_arrow.texture = UITheme.nav_icon("expand" if v else "collapse", 2)

var _arrow := TextureRect.new()


func setup(index: int) -> LandBanner:
	land = index
	var s := Game.state
	var first := Biomes.first_stage(land)
	var end := Biomes.end_stage(land)
	locked = first > s.best_stage
	current = Biomes.index_for_stage(s.stage) == land
	custom_minimum_size = Vector2(0, 156)
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	if not locked:
		pressed.connect(func(): Sound.play("click"))

	var b: Dictionary = Biomes.LIST[land]
	var text := VBoxContainer.new()
	text.position = Vector2(18, 14)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 2)
	add_child(text)
	var name_label := UITheme.title(b["name"], 38, UITheme.GOLD if current else Color("f4ecd8"))
	text.add_child(name_label)
	var range_text := "Stages %s – %s" % [Balance.stage_name(first),
		Balance.stage_name(end - 1) if end >= 0 else "…"]
	text.add_child(UITheme.outlined_label(range_text, 20, UITheme.TEXT))
	var status := ""
	var color := UITheme.DIM.lightened(0.3)
	if locked:
		status = "Opens at stage %s" % Balance.stage_name(first)
	elif current:
		status = "You are here: %s" % Biomes.place_name(s.stage)
		color = UITheme.GOLD
	elif end >= 0 and s.best_stage >= end:
		status = "Cleared"
		color = UITheme.GOOD
	else:
		status = "Deepest: %s" % Biomes.place_name(s.best_stage)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	text.add_child(line)
	if locked:
		var lock := TextureRect.new()
		lock.texture = UITheme.nav_icon("lock", 2)
		lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		line.add_child(lock)
	line.add_child(UITheme.outlined_label(status, 20, color))
	opened = false
	_arrow.visible = not locked
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	add_child(_arrow)
	for c in text.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func _draw() -> void:
	paint(self, Biomes.LIST[land]["id"], size.y - 22.0)
	# Shade the left side so the text reads over any land.
	var shade := Color(0, 0, 0, 0.72)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.75, 0),
		Vector2(size.x * 0.75, size.y), Vector2(0, size.y)]),
		PackedColorArray([shade, Color(0, 0, 0, 0), Color(0, 0, 0, 0), shade]))
	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.62))
	var frame := UITheme.box(Color(0, 0, 0, 0), UITheme.GOLD if current else UITheme.BORDER, 2, 6, 0)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))


## Draws a land's battle background over a whole control, its road starting at `ground_y`.
static func paint(on: Control, id: String, ground_y: float) -> void:
	var layers := Biomes.layers(id)
	var top := ground_y - GROUND_ROW * ART_SCALE
	for layer in ["sky", "far", "mid"]:
		_tile(on, layers[layer], top)
	_tile(on, layers["ground"], ground_y)
	_tile(on, layers["fog"], ground_y - 22 * ART_SCALE)


static func _tile(on: Control, tex: Texture2D, y: float) -> void:
	var w := tex.get_width() * ART_SCALE
	var h := tex.get_height() * ART_SCALE
	var x := 0.0
	while x < on.size.x:
		on.draw_texture_rect(tex, Rect2(x, y, w, h), false)
		x += w
