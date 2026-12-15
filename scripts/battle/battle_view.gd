class_name BattleView
extends Control
## Placeholder battle scene: the knight walks right through a dark, ruined world.
## Everything is drawn with simple shapes for now. Real pixel-art sprites,
## enemies and combat arrive in Milestone 3.

const WALK_SPEED := 70.0 ## Ground scroll speed, in pixels per second.
const GROUND_HEIGHT := 110.0
const LAYER_SPAN := 1080.0 ## Each parallax layer repeats every this many pixels.
const PIXEL := 6.0 ## Size of one "pixel" of the knight.

const SKY_TOP := Color("0d0f14")
const SKY_BOTTOM := Color("3a2a2e")
const MOON := Color("b9b2a0")
const FAR_RUINS := Color("1f1d24")
const NEAR_RUINS := Color("15141a")
const GROUND := Color("221e1c")
const GROUND_EDGE := Color("2f2925")

const STEEL := Color("6b7480")
const STEEL_DARK := Color("4a515b")
const STEEL_LIGHT := Color("a3adba")
const CAPE := Color("6e1414")
const VISOR := Color("0b0c0e")

var _distance := 0.0
var _time := 0.0
var _far_ruins: Array[Vector2] = [] ## x = position in the layer, y = height
var _near_ruins: Array[Vector2] = []


func _ready() -> void:
	clip_contents = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 # Fixed seed: same skyline every launch.
	for i in 12:
		_far_ruins.append(Vector2(i * 90.0 + rng.randf_range(-25, 25), rng.randf_range(90, 240)))
	for i in 6:
		_near_ruins.append(Vector2(i * 180.0 + rng.randf_range(-40, 40), rng.randf_range(60, 150)))

	var stage_label := Label.new()
	stage_label.text = "Stage 1-1"
	stage_label.position = Vector2(24, 20)
	stage_label.add_theme_font_size_override("font_size", 32)
	stage_label.add_theme_color_override("font_color", Color("d8d4c8"))
	add_child(stage_label)


func _process(delta: float) -> void:
	_time += delta
	_distance += WALK_SPEED * delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var ground_y := size.y - GROUND_HEIGHT

	# Sky: a vertical gradient made of horizontal strips.
	var strips := 20
	for i in strips:
		var t := float(i) / strips
		draw_rect(Rect2(0, ground_y * t, w, ground_y / strips + 1), SKY_TOP.lerp(SKY_BOTTOM, t))
	draw_circle(Vector2(w * 0.78, size.y * 0.2), 30, MOON)

	_draw_ruins(_far_ruins, 0.2, 40.0, ground_y, FAR_RUINS)
	_draw_ruins(_near_ruins, 0.5, 70.0, ground_y, NEAR_RUINS)

	# Ground, with stone edges that scroll at full speed.
	draw_rect(Rect2(0, ground_y, w, GROUND_HEIGHT), GROUND)
	var tile := 48.0
	var offset := fmod(_distance, tile)
	for i in range(-1, int(w / tile) + 2):
		draw_rect(Rect2(i * tile - offset, ground_y, tile - 6, 8), GROUND_EDGE)

	_draw_knight(Vector2(w * 0.3, ground_y))


## Draws one parallax layer of ruined towers. `speed` is relative to the ground.
func _draw_ruins(ruins: Array[Vector2], speed: float, width: float, ground_y: float, color: Color) -> void:
	for ruin in ruins:
		var x := fposmod(ruin.x - _distance * speed, LAYER_SPAN) - width * 2
		var top := ground_y - ruin.y
		draw_rect(Rect2(x, top, width, ruin.y), color)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 6, top), Vector2(x + width / 2, top - width * 0.8), Vector2(x + width + 6, top),
		]), color)


## Draws the knight, standing with their feet at `feet`.
## Coordinates are in knight "pixels": x grows right, y grows UP from the feet.
func _draw_knight(feet: Vector2) -> void:
	var step := int(_time * 6.0) % 2
	var bob := 1.0 if step == 0 else 0.0
	var px := func(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(feet.x + x * PIXEL, feet.y - (y + h) * PIXEL, w * PIXEL, h * PIXEL), color)

	# Legs (alternate each step).
	px.call(-3 + step, 0, 2, 4, STEEL_DARK)
	px.call(1 - step, 0, 2, 4, STEEL_DARK)
	# Cape, flowing behind.
	px.call(-6, 4 + bob, 3, 8, CAPE)
	px.call(-7, 4 + bob, 1, 5, CAPE)
	# Torso.
	px.call(-3, 4 + bob, 6, 7, STEEL)
	px.call(-3, 10 + bob, 6, 1, STEEL_LIGHT)
	px.call(-3, 6 + bob, 6, 1, STEEL_DARK) # belt
	# Helmet with visor slit and plume.
	px.call(-3, 11 + bob, 6, 5, STEEL)
	px.call(-1, 13 + bob, 4, 1, VISOR)
	px.call(-2, 16 + bob, 3, 1, CAPE)
	# Sword arm and blade, held forward.
	px.call(3, 7 + bob, 2, 2, STEEL_DARK)
	px.call(5, 7 + bob, 1, 3, Color("5a3a22")) # grip
	px.call(4, 10 + bob, 3, 1, STEEL_DARK) # crossguard
	px.call(5, 11 + bob, 1, 8, STEEL_LIGHT) # blade
