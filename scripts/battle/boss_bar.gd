class_name BossBar
extends Control
## The bar over a boss or Trial fight: its name, its health in layers and the time left. Each layer has a color of its own,
## with the next one showing under it as it empties, and a count of those left. BattleView shows it while the fight lasts.

const BAR := Vector2(360, 18)
const TIMER := Vector2(360, 6)
const BAR_Y := 30.0
const TIMER_Y := 56.0
const HEIGHT := 64.0
const FRAME := "res://assets/sprites/ui/boss_bars/%s.png" ## A Trial monster's own (tools/art/boss_bars.py)...
const HOLE := Vector2(24, 12) ## ...with the bar showing through here, in art pixels.
const FRAMED := 14.0 ## A framed bar sits this much lower, for its rail to clear the name...
const FRAMED_TIMER := 26.0 ## ...and the timer this much, to clear the other rail.
const FRAME_END := 76.0 ## Room for the ornament at its end.
const EDGE := Color("0b0c10")
const EMPTY := Color("221a20")
const LAYERS: Array[Color] = [Color("b5342c"), Color("c8702a"), Color("c49a38"), Color("5f8c4a"), Color("3d7c9c"), Color("7650a8")] ## From the last to go upward, and round again.
const LOST := Color("f0e4c8") ## Health just taken, for a moment.
const TIME := Color("c8ccd4")
const HURRY := Color("ff6a50") ## The timer's last seconds.
const WARD := Color("fff0b0", 0.75) ## The Fallen Seraph's ward, over the health.
const HURRY_TIME := 8.0
const DRAIN := 0.9 ## Layers a second the health just taken drains away at.
const FLASH := 0.35 ## Seconds the bar lights up as a layer goes.

var layers := 1
var left := 1.0 ## Health left, in layers.
var _lost := 1.0 ## ...as it was a moment ago.
var _time := 1.0 ## Share of the time left.
var _seconds := 0.0
var _flash := 0.0
var _ward := 0.0 ## Share of a layer.
var _frame: Texture2D
var _bar_y := BAR_Y
var _timer_y := TIMER_Y
var _enemy := -1
var _name := UITheme.outlined_label("", 22, UITheme.TEXT)
var _count := UITheme.outlined_label("", 24, UITheme.GOLD)
var _clock := UITheme.outlined_label("", 20, TIME)


var _note := UITheme.outlined_label("", 20, HURRY) ## What a furious monster's twist does.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(BAR.x, HEIGHT)
	for l in [_name, _count, _clock, _note]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(l)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(0, -2)
	_name.size.x = BAR.x
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place("")


## Lays the bar out, in the frame of a Trial monster of `kind` or plain for "".
func _place(kind: String) -> void:
	_frame = load(FRAME % kind) if kind != "" else null
	_bar_y = BAR_Y + (FRAMED if _frame else 0.0)
	_timer_y = TIMER_Y + (FRAMED_TIMER if _frame else 0.0)
	var right := BAR.x + (FRAME_END if _frame else 10.0)
	_count.position = Vector2(right, _bar_y - 12)
	_clock.position = Vector2(right, _bar_y + 14)
	_note.position = Vector2(-80, _timer_y + 6)
	_note.size.x = BAR.x + 160


## Layers an enemy has left, the one being emptied counted by its share.
static func layers_left(e: Dictionary) -> float:
	return clampf(e["hp"] / e["max_hp"], 0.0, 1.0) * e["layers"]


## Which color a layer has, counted from 1 for the last one to go.
static func color_of(layer: int) -> Color:
	return LAYERS[(layer - 1) % LAYERS.size()]


func show_fight(e: Dictionary, title: String, seconds: float, full: float, delta: float, note := "", lifted := false) -> void:
	var now := layers_left(e)
	if e["id"] != _enemy:
		_enemy = e["id"]
		_place(e["kind"] if e["trial"] else "")
		_lost = now
		_flash = 0.0
	elif ceilf(now) < ceilf(left):
		_flash = 1.0
	layers = e["layers"]
	left = now
	_lost = maxf(move_toward(_lost, now, maxf(DRAIN, (_lost - now) * 3.0) * delta), now)
	_flash = maxf(_flash - delta / FLASH, 0.0)
	_time = clampf(seconds / full, 0.0, 1.0)
	_seconds = seconds
	_ward = e["ward"] / e["max_hp"] * e["layers"]
	_note.text = note
	_note.modulate = Color(0.6, 0.6, 0.65, 0.6) if lifted else Color.WHITE # a broken special has taken the twist away
	_name.text = title
	_count.text = "×%d" % ceili(left) if left > 1.0 else ""
	_clock.text = "%ds" % ceili(seconds)
	_clock.modulate = HURRY if seconds <= HURRY_TIME else Color.WHITE
	queue_redraw()


func _draw() -> void:
	var layer := maxi(ceili(left), 1)
	var bar := Rect2(Vector2(0, _bar_y), BAR)
	draw_rect(bar.grow(3), EDGE)
	draw_rect(bar, color_of(layer - 1).darkened(0.35) if layer > 1 else EMPTY)
	_fill(bar, minf(_lost - (layer - 1), 1.0), LOST)
	_fill(bar, left - (layer - 1), color_of(layer).lerp(Color.WHITE, _flash * 0.7))
	_fill(bar, _ward, WARD)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x, 3)), Color(1, 1, 1, 0.16)) # a lighter edge along the top
	draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - 3), Vector2(bar.size.x, 3)), Color(0, 0, 0, 0.22))
	if _frame:
		draw_texture_rect(_frame, Rect2(bar.position - HOLE * BattleView.PIXEL_SCALE, _frame.get_size() * BattleView.PIXEL_SCALE), false)
	var timer := Rect2(Vector2(0, _timer_y), TIMER)
	draw_rect(timer.grow(2), EDGE)
	_fill(timer, _time, HURRY if _seconds <= HURRY_TIME else TIME)


func _fill(r: Rect2, share: float, color: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(snappedf(r.size.x * clampf(share, 0.0, 1.0), 3.0), r.size.y)), color)
