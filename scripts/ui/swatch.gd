class_name Swatch
extends Button
## A color to tap on the Look page: a plate in the color itself, its second shade along the edge the light or the shadow falls on, or a dark plate with a word
## for a choice that isn't a color. The picked one has a gold edge, as on a collection tile.

const SIZE := Vector2(104, 60)
const SHADE := 15.0 ## How tall the second shade is.

var selected := false:
	set(v):
		selected = v
		queue_redraw()

var _shades: Array[Color] = []


## `shades`: the color and, if it has one, a second shade of it. None for a word.
func _init(shades: Array[Color], word := "") -> void:
	_shades = shades
	text = word if shades.is_empty() else ""
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	add_theme_font_size_override("font_size", UITheme.MIN_FONT)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	# A word's plate is only its edge: the button has written the word by now.
	var face := _shades[0] if not _shades.is_empty() else Color(0, 0, 0, 0)
	draw_style_box(UITheme.box(face, UITheme.BORDER.lightened(0.15), 1, 8, 0), all)
	if _shades.size() > 1:
		var lighter := _shades[1].get_luminance() > face.get_luminance()
		draw_rect(Rect2(6, 6 if lighter else size.y - 6 - SHADE, size.x - 12, SHADE), _shades[1])
	if selected:
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), UITheme.GOLD, 3, 10, 0), all.grow(3))
