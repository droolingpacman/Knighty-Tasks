class_name Shopkeeper
extends Control
## The top of the Shop: Vesper behind her counter, breathing and blinking by lantern light in front of
## the shelves, with a speech bubble. What she says is picked by Vesper (scripts/systems/vesper.gd).
## Art from tools/art/shop.py.

const SCALE := 3 ## Screen pixels per art pixel, as in the battle.
const FRAME := 96 ## Side of a frame, in art pixels.
const HEIGHT := FRAME * SCALE
const LEAST := 196 ## On a short screen: room for her face and the bubble, the rest hidden by the counter.
const SHEET := preload("res://assets/sprites/shop/vesper.png")
const SHELVES := preload("res://assets/sprites/shop/shelves.png")
const COUNTER := preload("res://assets/sprites/shop/counter.png")
## Animation -> [row in the sheet, frames, frames a second].
const ANIMS := {"idle": [0, 16, 5.0], "happy": [1, 8, 9.0]}
const COUNTER_ROOM := 80.0 ## Height of the controls standing on the counter.
const HAPPY_SECONDS := 3.5
const LETTERS := 45.0 ## Characters a second as she speaks.
const BUBBLE := Color("14161a")

const TEXT_SIZE := 24
const ROWS := 3 ## Rows of text her bubble holds.
const PADDING := 14 ## Between the bubble's edge and its text.

var speech: Label
var counter: HBoxContainer ## Room on the counter beside her, under the bubble: a pull's result buttons.
var _bubble: PanelContainer
var _anim := "idle"
var _time := 0.0
var _typing: Tween


func _init() -> void:
	name = "Shopkeeper"
	Vesper.fits = fits
	custom_minimum_size = Vector2(0, HEIGHT)
	clip_contents = true
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", UITheme.box(BUBBLE, UITheme.GOLD.darkened(0.4), 1, 6, PADDING))
	add_child(_bubble)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(box)
	var who := UITheme.label("Vesper", 24, UITheme.GOLD)
	box.add_child(who)
	speech = UITheme.label("", TEXT_SIZE)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size = Vector2(0, ROWS * UITheme.font("body").get_height(TEXT_SIZE) + (ROWS - 1) * 3) # full, so the bubble keeps its size
	box.add_child(speech)
	counter = HBoxContainer.new()
	counter.add_theme_constant_override("separation", 8)
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(counter)
	resized.connect(_place)


func _place() -> void:
	var left := float(FRAME * SCALE) + 12.0
	var width := minf(size.x - left - 8.0, 440.0)
	_bubble.position = Vector2(left, 6)
	_bubble.size = Vector2(width, 0)
	counter.position = Vector2(left, HEIGHT - COUNTER.get_height() * SCALE - COUNTER_ROOM)
	counter.size = Vector2(width, COUNTER_ROOM)


## Takes the height given, between LEAST and HEIGHT; the counter rises to hide what doesn't fit.
func fit_height(height: float) -> void:
	custom_minimum_size.y = clampf(floorf(height), LEAST, HEIGHT)
	queue_redraw()


## Speaks a line from Vesper ({"text", "happy", ...}), smiling if it's a happy one.
func speak(line: Dictionary) -> void:
	speech.text = line["text"]
	_play("happy" if line["happy"] else "idle")
	if _typing:
		_typing.kill()
	if is_inside_tree():
		speech.visible_ratio = 0.0
		_typing = create_tween()
		_typing.tween_property(speech, "visible_ratio", 1.0, speech.text.length() / LETTERS)


## Whether a line fits the bubble at its narrowest, on a phone's 720 px canvas.
static func fits(text: String) -> bool:
	var p := TextParagraph.new()
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.width = ScreenFit.BASE.x - 2.0 * UITheme.PAGE_SIDE - FRAME * SCALE - 20.0 - 2.0 * PADDING
	p.add_string(text, UITheme.font("body"), TEXT_SIZE)
	return p.get_line_count() <= ROWS


func _play(anim: String) -> void:
	if anim != _anim or anim == "happy":
		_anim = anim
		_time = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var before := frame_at(_anim, _time)
	_time += delta
	if _anim == "happy" and _time > HAPPY_SECONDS:
		_play("idle")
	if frame_at(_anim, _time) != before or _time == 0.0:
		queue_redraw()


## The frame shown `time` seconds into an animation: idle loops, happy stops on its last frame.
static func frame_at(anim: String, time: float) -> int:
	var count: int = ANIMS[anim][1]
	var i := floori(time * ANIMS[anim][2])
	return mini(i, count - 1) if anim == "happy" else i % count


func _draw() -> void:
	_tile(SHELVES, 0.0)
	var cell := Rect2(frame_at(_anim, _time) * FRAME, ANIMS[_anim][0] * FRAME, FRAME, FRAME)
	draw_texture_rect_region(SHEET, Rect2(0, 0, HEIGHT, HEIGHT), cell)
	_tile(COUNTER, float(custom_minimum_size.y - COUNTER.get_height() * SCALE))


## Repeats a texture across the width at `y`.
func _tile(tex: Texture2D, y: float) -> void:
	var step := tex.get_size() * SCALE
	var x := 0.0
	while x < size.x:
		draw_texture_rect(tex, Rect2(Vector2(x, y), step), false)
		x += step.x
