class_name ItemCell
extends Button
## A gear tile: grade-colored frame, icon, stars, level, merge progress and an
## "E" badge when equipped. Locked items show as dark silhouettes.

const SIZE := Vector2(104, 110)

var slot := ""
var rank := 0
var selected := false:
	set(v):
		selected = v
		queue_redraw()

var _icon := TextureRect.new()
var _stars := Label.new()
var _level := Label.new()
var _count := Label.new()
var _badge := Label.new()


func _init() -> void:
	custom_minimum_size = SIZE
	flat = true
	focus_mode = Control.FOCUS_NONE
	for c in [_icon, _stars, _level, _count, _badge]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_icon.position = Vector2(16, 10)
	_icon.size = Vector2(72, 72)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_style(_stars, 18, UITheme.GOLD)
	_stars.position = Vector2(5, 0)
	_label_style(_level, 20, UITheme.TEXT)
	_level.position = Vector2(5, 80)
	_label_style(_count, 20, UITheme.DIM)
	_count.position = Vector2(5, 80)
	_count.size = Vector2(SIZE.x - 10, 28)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label_style(_badge, 22, UITheme.CYAN)
	_badge.position = Vector2(SIZE.x - 22, 0)


func _label_style(l: Label, font_size: int, color: Color) -> void:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("0b0c10"))
	l.add_theme_constant_override("outline_size", 6)


func show_item(state: PlayerState, item_slot: String, item_rank: int) -> void:
	slot = item_slot
	rank = item_rank
	var it = state.items.get(GearDB.item_id(slot, rank))
	_icon.texture = load("res://assets/sprites/icons/gear/%s_%d.png" % [slot, Balance.grade_of(rank)])
	_stars.text = GearDB.stars(rank)
	if it == null:
		_icon.modulate = Color(0, 0, 0, 0.75)
		_level.text = ""
		_count.text = ""
		_badge.text = ""
	else:
		_icon.modulate = Color.WHITE
		_level.text = "Lv%d" % it["level"] + ("✦%d" % it["awaken"] if it.get("awaken", 0) > 0 else "")
		_count.text = "%d/%d" % [it["count"], Balance.MERGE_COST] if rank < Balance.RANKS - 1 else ""
		_count.add_theme_color_override("font_color", UITheme.GOOD if it["count"] >= Balance.MERGE_COST else UITheme.DIM)
		_badge.text = "E" if state.equipped[slot] == rank else ""
	queue_redraw()


func _draw() -> void:
	var c := GearDB.grade_color(rank)
	var owned := Game.state.items.has(GearDB.item_id(slot, rank))
	var bg := c.darkened(0.78) if owned else Color("101216")
	draw_style_box(UITheme.box(bg, c if owned else c.darkened(0.6), 3, 8), Rect2(Vector2.ZERO, size))
	if selected:
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), UITheme.CYAN, 3, 10), Rect2(Vector2(-3, -3), size + Vector2(6, 6)))
