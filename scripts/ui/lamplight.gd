class_name Lamplight
extends Control
## Vesper's light on one of the UI's own plates: its iron trim turns to lit gold and its face warms from the edges
## in (the kit's "lit" piece), brightening and dimming slowly like a flame. It's part of the control it's put on,
## under its icon and dots, and moves and clips with it.

const BREATH := 2.6 ## Seconds from bright to bright.
const LOW := 0.45 ## How bright it stays at its dimmest.
const FADE := 0.35

var _time := 0.0
var _strength := 0.0
var _leaving := false


## Lights `target`'s plate until put_out().
static func on(target: Control) -> Lamplight:
	var l := Lamplight.new()
	target.add_child(l, false, INTERNAL_MODE_FRONT) # under its icon, and out of get_child()'s count
	return l


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fades, then goes.
func put_out() -> void:
	_leaving = true


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.0 if _leaving else 1.0, delta / FADE)
	if _leaving and _strength <= 0.0:
		queue_free()
	_time += delta
	modulate.a = _strength * lerpf(LOW, 1.0, 0.5 - 0.5 * cos(_time / BREATH * TAU))
	if get_parent() is ShopDoor:
		get_parent().shine(0.0 if is_queued_for_deletion() else modulate.a)
	queue_redraw() # its plate may have changed size


func _draw() -> void:
	if get_parent() is ShopDoor:
		return # it has no plate, and shines itself
	draw_style_box(UITheme.lit(), plate_of(get_parent()))


## Where a control's plate is drawn, so that the light's trim lands on the plate's own edge.
static func plate_of(c: Control) -> Rect2:
	var r := Rect2(Vector2.ZERO, c.size)
	if c is CollectionTile:
		var frame := Rect2(Vector2.ZERO, c.frame_size)
		return frame.grow(UITheme.GEAR_FRAME_OUT * UITheme.PX) if c.frame_art else frame
	if c.theme_type_variation == "PageTab": # takes taps over more than its plate
		return Rect2(0, PageHeader.PLATE_TOP, r.size.x, r.size.y - PageHeader.PLATE_BOTTOM)
	if c.has_meta("no_ink"): # their edge is the outermost pixel
		return r.grow(UITheme.PX)
	return r
