class_name ShopDoor
extends Button
## The door of Vesper's shop at the camp: the way in. Candle light shows through its planks, breathing slowly, so that it
## reads as something to tap; it brightens under a finger and when Vesper's light points here (Lamplight calls shine).
## A red dot over the arch says something can be pulled.

const LIGHT := preload("res://assets/sprites/camp/shop_door.png")
const AT := Rect2(62, 64, 38, 54) ## The arch and the steps, in the shop picture's pixels.
const PLANKS := Vector2(70, 72) ## Where LIGHT goes, in the same.
const REACH := 14.0 ## Taps count this far around it, for a thumb.
const BREATH := 3.4
const LOW := 0.12
const HIGH := 0.38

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
	dot.position = Vector2(size.x - 26.0, 2.0)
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
	glow = 1.0 if button_pressed or is_pressed() else maxf(glow, _guided)
	draw_texture_rect(LIGHT, Rect2((PLANKS - AT.position) * CampScene.PX, LIGHT.get_size() * CampScene.PX), false, Color(1, 1, 1, glow))


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
