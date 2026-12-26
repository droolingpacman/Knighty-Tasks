class_name SpoilsButton
extends Button
## The sack at the top right of the battle, under the lasting buffs if there are any: the Gold and EXP the knight earned while the game
## wasn't running (Offline). It shows only while some waits, and says so once it holds all it can. A tap pays it all.

signal collected(paid: Dictionary, from: Vector2) ## Paid (Offline.collect): show it, from the sack's middle on the screen.

const SIDE := Vector2(92, 94) ## As the scroll above it (FiresideButton).
const REACH := 8.0 ## Taps count this far outside it, for a thumb-sized target.
const HOP_EVERY := 4.0 ## Seconds between hops.
const HOP := [0, 2, 4, 4, 2, 0, 1, 0] ## Its height through a hop, in screen pixels...
const HOP_STEP := 0.05 ## ...and the seconds each lasts.

var _sack := TextureRect.new()
var _full := UITheme.outlined_label("Full", 22, UITheme.GOLD)
var _time := 0.0


func _init() -> void:
	name = "Spoils"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Earned while you were away"
	theme_type_variation = "FloatingButton"
	custom_minimum_size = SIDE
	size = SIDE
	_sack.texture = UITheme.floating_icon("spoils", 2)
	_sack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sack.position.x = (SIDE.x - _sack.texture.get_width()) / 2.0
	add_child(_sack)
	_full.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_full.position = Vector2(0, 64)
	_full.size = Vector2(SIDE.x, 30)
	_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_full)
	pressed.connect(_on_pressed)


func _ready() -> void:
	Game.changed.connect(refresh)
	refresh()


func refresh() -> void:
	var waiting := Offline.is_waiting(Game.state)
	if waiting and not visible:
		_time = 0.0
	visible = waiting
	_full.visible = Offline.room(Game.state) < Offline.MIN_SECONDS


## A small hop now and then, so it's noticed up there without a light or a dot.
func _process(delta: float) -> void:
	_time = fmod(_time + delta, HOP_EVERY)
	var step := int(_time / HOP_STEP)
	_sack.position.y = -float(HOP[step]) if step < HOP.size() else 0.0


func _on_pressed() -> void:
	var from := _sack.global_position + _sack.size / 2.0
	var paid := Game.collect_spoils()
	if not paid.is_empty():
		collected.emit(paid, from)


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
