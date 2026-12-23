class_name FavorButton
extends Button
## Vesper's lantern in the battle's bottom left corner, floating without a plate: opens her Favors (FavorsDialog). Its flame
## flares and lights the air round it, with a red dot, while there's one to claim. It goes once the chain ends.

const SIDE := 72.0
const FLAME := Vector2(36, 45) ## The flame in the icon.
const RINGS := 7
const RING := 5 ## Art pixels, two screen pixels each.
const LIGHT := Color("f0913c")
const REACH := 8.0 ## Taps count this far outside it, for a thumb-sized target.

var _lantern := TextureRect.new()
var _dot := TextureRect.new()
var _ready_to_claim := false
var _glow := TextureRect.new()
var _time := 0.0

static var _halo: Texture2D


func _init() -> void:
	name = "Favors"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Vesper's Favors"
	size = Vector2(SIDE, SIDE)
	custom_minimum_size = size
	theme_type_variation = "FloatingButton"
	_glow.texture = halo()
	_glow.position = FLAME - _glow.texture.get_size() / 2.0
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	add_child(_glow)
	_lantern.texture = UITheme.floating_icon("favors")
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
	_glow.visible = _ready_to_claim


## Breathes like the light Vesper casts on the menus (Lamplight).
func _process(delta: float) -> void:
	_time += delta
	var bright := lerpf(Lamplight.LOW, 1.0, 0.5 - 0.5 * cos(_time / Lamplight.BREATH * TAU))
	_glow.modulate.a = bright
	_lantern.modulate = Color.WHITE.lerp(Color(1.5, 1.4, 1.2), bright if _ready_to_claim else 0.0)


## The light round the flame: rings of art pixels, fainter outward.
static func halo() -> Texture2D:
	if _halo == null:
		var side := RINGS * RING * 2
		var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
		for y in side:
			for x in side:
				var ring := int(Vector2(x + 0.5 - side / 2.0, y + 0.5 - side / 2.0).length() / RING)
				if ring < RINGS:
					img.set_pixel(x, y, Color(LIGHT, 0.5 * pow(1.0 - float(ring) / RINGS, 1.6)))
		img.resize(side * 2, side * 2, Image.INTERPOLATE_NEAREST)
		_halo = ImageTexture.create_from_image(img)
	return _halo


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
