class_name FavorButton
extends Button
## Vesper's lantern in the battle's bottom right corner (above AUTO while that shows): opens her Favors
## (FavorsDialog). Its flame flares and lights the plate, with a red dot, while there's one to claim, and goes once the chain ends.

const SIDE := 72.0
const REACH := 8.0 ## Taps count this far outside the plate, for a thumb-sized target.

var _lantern := TextureRect.new()
var _dot := TextureRect.new()
var _ready_to_claim := false
var _light: Lamplight


func _init() -> void:
	name = "Favors"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Vesper's Favors"
	size = Vector2(SIDE, SIDE)
	custom_minimum_size = size
	theme_type_variation = "OverlayButton"
	_light = Lamplight.on(self)
	_light.visible = false
	_lantern.texture = UITheme.nav_icon("favors")
	_lantern.position = (size - _lantern.texture.get_size()) / 2.0
	_lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lantern)
	_dot.texture = UITheme.nav_icon("alert", 2)
	_dot.position = Vector2(SIDE - 18, -4)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)


func refresh() -> void:
	visible = not VesperFavors.is_finished(Game.state)
	_ready_to_claim = VesperFavors.can_claim(Game.state, Game.journal)
	_dot.visible = _ready_to_claim
	_light.visible = _ready_to_claim


func _process(_delta: float) -> void:
	_lantern.modulate = Color.WHITE.lerp(Color(1.5, 1.4, 1.2), _light.modulate.a if _ready_to_claim else 0.0)


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
