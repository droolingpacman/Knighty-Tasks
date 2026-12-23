class_name ShopDoor
extends Button
## The door of Vesper's shop at the camp: the way in. It stands open on the lit room (CampScene draws that), with the shop's
## name on a plate over it and a gold edge round its arch that breathes slowly. The edge is at its brightest under a finger
## and while Vesper's light points here (Lamplight calls shine). A red dot on the plate says something can be pulled.

const RIM := preload("res://assets/sprites/camp/door_rim.png")
const AT := Rect2(58, 46, 43, 72) ## The plate, the arch and the steps, in the shop picture's pixels.
const REACH := 10.0 ## Taps count this far around it, for a thumb.
const BREATH := 2.4
const LOW := 0.35
const HIGH := 0.95
const PLATE := Vector2(102, 44)

var dot := TextureRect.new()
var _plate := PanelContainer.new()
var _time := 0.0
var _guided := 0.0


func _init() -> void:
	name = "ShopDoor"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Vesper's shop"
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	size = AT.size * CampScene.PX
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", UITheme.piece("button", 4))
	_plate.size = PLATE
	_plate.position = Vector2(roundf((size.x - PLATE.x) / 2.0), 0)
	var title := UITheme.outlined_label("Shop", 26, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate.add_child(title)
	add_child(_plate)
	dot.texture = UITheme.nav_icon("alert", 2)
	dot.position = Vector2(_plate.position.x + PLATE.x - 14.0, -8.0)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)


## Vesper's light is on it, this strongly (0 to 1).
func shine(strength: float) -> void:
	_guided = strength


func _process(delta: float) -> void:
	_time += delta
	_plate.modulate = Color(1.35, 1.3, 1.2) if is_pressed() else Color.WHITE
	queue_redraw()


func _draw() -> void:
	var glow := lerpf(LOW, HIGH, 0.5 - 0.5 * cos(_time / BREATH * TAU))
	glow = 1.0 if is_pressed() else maxf(glow, _guided)
	var corner := (CampScene.DOOR - Vector2(9, 9) - AT.position) * CampScene.PX
	draw_texture_rect(RIM, Rect2(corner, RIM.get_size() * CampScene.PX), false, Color(1, 1, 1, glow))


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
