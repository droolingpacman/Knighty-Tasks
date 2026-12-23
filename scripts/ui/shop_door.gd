class_name ShopDoor
extends Button
## The door of Vesper's shop at the camp: the way in. It stands open on the lit room under a board with the shop's name
## (CampScene draws those), and a gold edge round it breathes slowly. The edge is at its brightest under a finger and while
## Vesper's light points here (Lamplight calls shine). A red dot on the board says something can be pulled.

const RIM := preload("res://assets/sprites/camp/door_rim.png")
const AT := Rect2(58, 46, 46, 72) ## The board, the doorway, the open door and the steps, in the shop picture's pixels.
const REACH := 10.0 ## Taps count this far around it, for a thumb.
const BREATH := 2.4
const LOW := 0.35
const HIGH := 0.95

var dot := TextureRect.new()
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
	dot.texture = UITheme.nav_icon("alert", 2)
	dot.position = (CampScene.BOARD + Vector2(31, -3) - AT.position) * CampScene.PX
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)


## Vesper's light is on it, this strongly (0 to 1).
func shine(strength: float) -> void:
	_guided = strength


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var glow := lerpf(LOW, HIGH, 0.5 - 0.5 * cos(_time / BREATH * TAU))
	glow = 1.0 if is_pressed() else maxf(glow, _guided)
	var corner := (CampScene.DOOR - Vector2(9, 9) - AT.position) * CampScene.PX
	draw_texture_rect(RIM, Rect2(corner, RIM.get_size() * CampScene.PX), false, Color(1, 1, 1, glow))


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
