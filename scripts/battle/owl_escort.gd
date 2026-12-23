class_name OwlEscort
extends Button
## Alistair flying along behind the knight while Last Light waits (Fireside.is_open). A tap on it goes to the camp for that (main.gd).
## It's part of the battle's world, behind the fighters, and only itself takes taps.

const SCALE := 3.0
const BODY := Rect2(8, 10, 48, 46) ## The owl in its frame: what can be tapped.
const PLACE := Vector2(-84, -196) ## Its middle, seen from the knight's feet, in canvas pixels.
const OUT := 190.0 ## This far past the screen's edge it's out of sight.
const JOIN := 2.2 ## Seconds to catch up with him...
const PART := 1.4 ## ...and to fly off.

var say: Callable ## (text, at, color, size): floating text, from BattleView.
var _bird := Sprite2D.new()
var _time := 0.0
var _here := 0.0 ## 0 out of sight, 1 beside him.
var _wait := 0.0
var _wanted := false
var _called := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "OwlEscort"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Last Light"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = BODY.size * SCALE
	visible = false
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_bird.texture = Wardrobe.sheet(Wardrobe.ALISTAIR)
	_bird.hframes = Owl.COLUMNS
	_bird.vframes = Owl.ROWS.size()
	_bird.centered = false
	_bird.scale = Vector2(SCALE, SCALE)
	_bird.position = -BODY.position * SCALE
	add_child(_bird)
	_rng.randomize()


## Whether it should be flying along, and in what: looked up once a second, so the hour and the day come on their own.
func refresh() -> void:
	_wait = 1.0
	_bird.texture = Wardrobe.sheet(Wardrobe.ALISTAIR)
	var at := Vesper.now()
	_wanted = Fireside.is_open(Game.journal, at["day"], at["hour"])


## Moves it. `knight`: his feet; `width`: the battle's.
func step(delta: float, knight: Vector2, width: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		refresh()
	_time += delta
	_here = move_toward(_here, 1.0 if _wanted else 0.0, delta / (JOIN if _wanted else PART))
	visible = _here > 0.0
	disabled = not _wanted
	if not visible:
		_called = false
		return
	var place := knight + PLACE + Vector2(sin(_time * 0.7) * 15.0, sin(_time * 1.9) * 9.0)
	var out := 1.0 - _here
	if _wanted: # up from behind him
		place.x -= (place.x + OUT) * pow(out, 2.0)
		place.y -= 60.0 * out
	else: # and away ahead of him
		place += Vector2(width + OUT - place.x, -260.0) * pow(out, 1.5)
	position = ((place - size / 2.0) / SCALE).round() * SCALE
	_bird.frame = Owl.ROWS.find("flap") * Owl.COLUMNS + Owl.frame_of("flap", _time)
	if _wanted and _here >= 1.0 and not _called:
		_called = true
		Sound.play("hoot")
		if say.is_valid():
			say.call(Alistair.CALLS[_rng.randi() % Alistair.CALLS.size()], position + Vector2(size.x * 0.6, -6), UITheme.GOLD, 24)
