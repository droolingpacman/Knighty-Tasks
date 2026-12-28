class_name ChoiceTile
extends Button
## One of a few choices shown side by side, in place of a pick list: an optional icon, its name and an optional line under it, on a
## slate slab. The picked one is lit, with a gold edge.

var selected := false:
	set(v):
		selected = v
		_name.add_theme_color_override("font_color", UITheme.GOLD.lightened(0.2) if v else UITheme.DIM)
		_icon.modulate = Color.WHITE if v else Color(0.72, 0.72, 0.72)
		_dress()
		queue_redraw()

var _name: Label
var _icon := TextureRect.new()


func _init(title: String, high: float, picture: Texture2D = null, picture_size := 0) -> void:
	custom_minimum_size.y = high
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	name = title
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_icon.texture = picture
	_icon.visible = picture != null
	_icon.custom_minimum_size = Vector2(picture_size, picture_size)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_icon)
	_name = UITheme.label(title, 22)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	pressed.connect(func(): Sound.play("click"))
	selected = false


## Puts a line of something else under the name, such as an amount and its icon.
func add_line(line: Control) -> void:
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.get_parent().add_child(line)


func _dress() -> void:
	var lift := 0.10 if selected else 0.045
	var tint := UITheme.GOLD if selected else Color.WHITE
	for state in [["normal", 0.0], ["hover", 0.03], ["pressed", 0.07], ["hover_pressed", 0.07]]:
		add_theme_stylebox_override(state[0], UITheme.row(0, tint, lift + state[1]))


func _draw() -> void:
	if selected:
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), UITheme.GOLD, 3, 10, 0), Rect2(Vector2.ZERO, size))
