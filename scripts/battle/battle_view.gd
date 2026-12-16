class_name BattleView
extends Control
## Placeholder battle scene: the hero runs right through a dark, ruined world.
## The hero is a pixel-art sprite sheet (made by tools/art/hero.py); the world
## is still drawn with simple shapes. Enemies and combat arrive in Milestone 3.

const WALK_SPEED := 70.0 ## Ground scroll speed, in pixels per second.
const GROUND_HEIGHT := 110.0
const LAYER_SPAN := 1080.0 ## Each parallax layer repeats every this many pixels.
const HERO_SCALE := 3 ## Each sprite pixel becomes a 3x3 block on screen.
const HERO_FRAME := 64 ## Sprite frame size in pixels.
const HERO_FEET_ROW := 59 ## Row of the frame where the hero's feet touch the ground.
const HERO_RUN_FPS := 10.0

const SKY_TOP := Color("0d0f14")
const SKY_BOTTOM := Color("3a2a2e")
const MOON := Color("b9b2a0")
const FAR_RUINS := Color("1f1d24")
const NEAR_RUINS := Color("15141a")
const GROUND := Color("221e1c")
const GROUND_EDGE := Color("2f2925")

var _distance := 0.0
var _time := 0.0
var _far_ruins: Array[Vector2] = [] ## x = position in the layer, y = height
var _near_ruins: Array[Vector2] = []
var _hero: Sprite2D


func _ready() -> void:
	clip_contents = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 # Fixed seed: same skyline every launch.
	for i in 12:
		_far_ruins.append(Vector2(i * 90.0 + rng.randf_range(-25, 25), rng.randf_range(90, 240)))
	for i in 6:
		_near_ruins.append(Vector2(i * 180.0 + rng.randf_range(-40, 40), rng.randf_range(60, 150)))

	_hero = Sprite2D.new()
	_hero.texture = preload("res://assets/sprites/hero_run.png")
	_hero.hframes = 6
	_hero.centered = false
	_hero.scale = Vector2(HERO_SCALE, HERO_SCALE)
	add_child(_hero)

	var stage_label := Label.new()
	stage_label.text = "Stage 1-1"
	stage_label.position = Vector2(24, 20)
	stage_label.add_theme_font_size_override("font_size", 32)
	stage_label.add_theme_color_override("font_color", Color("d8d4c8"))
	add_child(stage_label)


func _process(delta: float) -> void:
	_time += delta
	_distance += WALK_SPEED * delta
	_hero.frame = int(_time * HERO_RUN_FPS) % _hero.hframes
	var ground_y := size.y - GROUND_HEIGHT
	_hero.position = Vector2(
		roundf(size.x * 0.3 - HERO_FRAME * HERO_SCALE / 2.0),
		roundf(ground_y - (HERO_FEET_ROW + 1) * HERO_SCALE) + 6
	)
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


## Draws one parallax layer of ruined towers. `speed` is relative to the ground.
func _draw_ruins(ruins: Array[Vector2], speed: float, width: float, ground_y: float, color: Color) -> void:
	for ruin in ruins:
		var x := fposmod(ruin.x - _distance * speed, LAYER_SPAN) - width * 2
		var top := ground_y - ruin.y
		draw_rect(Rect2(x, top, width, ruin.y), color)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 6, top), Vector2(x + width / 2, top - width * 0.8), Vector2(x + width + 6, top),
		]), color)
