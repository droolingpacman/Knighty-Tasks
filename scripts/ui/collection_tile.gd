class_name CollectionTile
extends Button
## A collection tile, as used for gear and skills: a frame in the grade's color
## with the icon, an "E" badge (top left), a corner note such as "+12" or "Lv 4"
## (top right), a line along the bottom of the frame (stars), a copies bar under
## the frame with "3/5" on it, an optional name under that, and a red dot when
## something can be done with it.

const BAR_H := 24
const NAME_H := 28

var frame_size := Vector2(100, 100)
var with_name := false
var selected := false:
	set(v):
		selected = v
		queue_redraw()

var frame_bg := Color("101216")
var frame_border := UITheme.BORDER
var frame_width := 1
var frame_art: StyleBox ## A drawn border, in place of the plain frame.
var bar_gap := 4 ## From the frame to the bar under it.
var bar_fraction := -1.0 ## Hidden below 0.
var bar_color := UITheme.GOOD

var icon_rect := TextureRect.new()
var badge := Label.new()
var corner := Label.new()
var bottom := Label.new()
var bar_label := Label.new()
var name_label := Label.new()
var dot := TextureRect.new()


func _init(size_px := Vector2(100, 100), named := false) -> void:
	frame_size = size_px
	with_name = named
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(frame_size.x, frame_size.y + BAR_H + 4 + (NAME_H if named else 0))
	for c in [icon_rect, badge, corner, bottom, bar_label, name_label, dot]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	var inset := roundi(frame_size.x * 0.16)
	icon_rect.position = Vector2(inset, inset * 0.8)
	icon_rect.size = frame_size - Vector2(inset * 2, inset * 1.9)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_style(badge, 20, UITheme.CYAN)
	badge.position = Vector2(5, 1)
	_style(corner, 20, UITheme.TEXT)
	corner.position = Vector2(4, 1)
	corner.size = Vector2(frame_size.x - 10, 26)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style(bottom, 18, UITheme.GOLD)
	bottom.position = Vector2(0, frame_size.y - 27)
	bottom.size = Vector2(frame_size.x, 24)
	bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style(bar_label, 20, UITheme.TEXT)
	bar_label.position = Vector2(0, frame_size.y + 2)
	bar_label.size = Vector2(frame_size.x, BAR_H)
	bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(name_label, 20, UITheme.TEXT)
	name_label.position = Vector2(-24, frame_size.y + BAR_H + 4) # names may spill into the gap between tiles
	name_label.size = Vector2(frame_size.x + 48, NAME_H)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.visible = named
	dot.texture = UITheme.nav_icon("alert", 2)
	dot.position = Vector2(frame_size.x - 16, -10)
	dot.visible = false


func _style(l: Label, font_size: int, color: Color) -> void:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", UITheme.INK)
	l.add_theme_constant_override("outline_size", 6)


## The frame's colors; width 3 draws a thick border (owned, highlighted).
func set_frame(bg: Color, border: Color, width := 2) -> void:
	frame_bg = bg
	frame_border = border
	frame_width = width
	queue_redraw()


## The copies bar under the frame: fraction 0..1 and its text; fraction < 0 hides it.
func set_bar(fraction: float, text := "", color := UITheme.GOOD) -> void:
	bar_fraction = fraction
	bar_color = color
	bar_label.text = text if fraction >= 0.0 else ""
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, frame_size)
	if selected:
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), UITheme.GOLD, 3, 10, 0), r.grow(12 if frame_art else 3))
	draw_style_box(frame_art if frame_art else UITheme.box(frame_bg, frame_border, frame_width, 8, 0), r)
	if badge.text != "":
		draw_rect(Rect2(Vector2(3, 3), Vector2(badge.get_minimum_size().x + 6, 24)), Color(UITheme.INK, 0.85))
	if bar_fraction >= 0.0:
		var b := Rect2(Vector2(4, frame_size.y + bar_gap), Vector2(frame_size.x - 8, BAR_H - 4))
		draw_rect(b, UITheme.INK)
		draw_rect(b.grow(-2), Color("1d2026"))
		var fill := b.grow(-2)
		fill.size.x *= clampf(bar_fraction, 0.0, 1.0)
		draw_rect(fill, bar_color.darkened(0.15))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 3)), bar_color.lightened(0.25))
