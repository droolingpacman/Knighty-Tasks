class_name Shopkeeper
extends Control
## The top of the Shop: Vesper behind her counter, breathing and blinking by lantern light in front of
## the shelves, with a speech bubble for what she has to say. Art from tools/art/shop.py.

const SCALE := 3 ## Screen pixels per art pixel, as in the battle.
const FRAME := 96 ## Side of a frame, in art pixels.
const HEIGHT := FRAME * SCALE
const SHEET := preload("res://assets/sprites/shop/vesper.png")
const SHELVES := preload("res://assets/sprites/shop/shelves.png")
const COUNTER := preload("res://assets/sprites/shop/counter.png")
## Animation -> [row in the sheet, frames, frames a second].
const ANIMS := {"idle": [0, 16, 5.0], "happy": [1, 8, 9.0]}
const COUNTER_ROOM := 80.0 ## Height of the controls standing on the counter.
const HAPPY_SECONDS := 3.5
const LETTERS := 45.0 ## Characters a second as she speaks.
const BUBBLE := Color("14161a")

## What she says, by occasion; one is picked at random, never the same twice running.
const LINES := {
	"welcome": ["Mind the candles. And the skulls.", "Still alive? Good. That's good for business.",
		"Quiet night. Take your time.", "Everything here had an owner once."],
	"free": ["The day's first pull is free. Pick a shelf.", "One for free today. It's an old custom of the house."],
	"nothing": ["Nothing for you today. Finish a task or two, then come back.",
		"Your purse is light. The shelves will wait."],
	"pull": ["It's yours now. No refunds.", "Here. Still a little warm.", "Good steel. Mostly.", "Wrapped, or as it is?"],
	"big_pull": ["Thirty at once? I'll fetch a bigger sack.", "You've emptied a whole shelf. I like you."],
	"rare": ["Oh... I was fond of that one.", "That one hums at night. Look after it.", "Now that is a find."],
	"no_stars": ["You're %d Stars short. Go and do something for yourself.", "%d more Stars, and it's yours."],
	"no_scrolls": ["You're %d Scrolls short. Back to work, knight.", "%d more Scrolls, and I'll read it to you."],
}

var speech: Label
var counter: HBoxContainer ## Room on the counter beside her, under the bubble: section picks or result buttons.
var _bubble: PanelContainer
var _anim := "idle"
var _time := 0.0
var _last := ""
var _typing: Tween


func _init() -> void:
	name = "Shopkeeper"
	custom_minimum_size = Vector2(0, HEIGHT)
	clip_contents = true
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", UITheme.box(BUBBLE, UITheme.GOLD.darkened(0.4), 1, 6, 14))
	add_child(_bubble)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(box)
	var who := UITheme.label("Vesper", 24, UITheme.GOLD)
	box.add_child(who)
	speech = UITheme.label("", 24)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size = Vector2(0, 96) # three lines, so the bubble keeps its size
	box.add_child(speech)
	counter = HBoxContainer.new()
	counter.add_theme_constant_override("separation", 8)
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(counter)
	resized.connect(_place)


func _place() -> void:
	var left := float(FRAME * SCALE) + 12.0
	var width := minf(size.x - left - 8.0, 440.0)
	_bubble.position = Vector2(left, 14)
	_bubble.size = Vector2(width, 0)
	counter.position = Vector2(left, HEIGHT - COUNTER.get_height() * SCALE - COUNTER_ROOM)
	counter.size = Vector2(width, COUNTER_ROOM)


## Says a line for the occasion (a LINES key); `number` fills its %d. She smiles for a rare pull.
func say(occasion: String, number := 0) -> void:
	var lines: Array = LINES[occasion].filter(func(l): return l != _last)
	_last = lines[randi() % lines.size()]
	speech.text = _last % number if _last.contains("%d") else _last
	_play("happy" if occasion == "rare" else "idle")
	if _typing:
		_typing.kill()
	if is_inside_tree():
		speech.visible_ratio = 0.0
		_typing = create_tween()
		_typing.tween_property(speech, "visible_ratio", 1.0, speech.text.length() / LETTERS)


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
	_tile(COUNTER, float(HEIGHT - COUNTER.get_height() * SCALE))


## Repeats a texture across the width at `y`.
func _tile(tex: Texture2D, y: float) -> void:
	var step := tex.get_size() * SCALE
	var x := 0.0
	while x < size.x:
		draw_texture_rect(tex, Rect2(Vector2(x, y), step), false)
		x += step.x
