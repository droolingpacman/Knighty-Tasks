class_name OwlCourier
extends Node2D
## Alistair bringing the night's loot, once a morning (Alistair.brings): it flaps in low under a sack nearly as big as itself, lets go
## of it over its place in the sky (SpoilsButton), says a line and flies off to bed. BattleView moves it on (step).

const HOLD := 75.0 ## The sack's middle hangs this far below its own.
const LIFT := 56.0 ## It lets go this far above the sack's place.
const FROM := Vector2(-200, 150) ## Where it comes from: left of the screen's edge, and this far below the place.
const CARRY := 2.0 ## Seconds on the way in...
const ASIDE := 0.6 ## ...to get out of the way...
const STAY := 2.8 ## ...beside the sack, talking...
const LEAVE := 1.2 ## ...and to fly off, the way it came.
const RISE := 110.0 ## How far up it goes as it leaves.
const BESIDE := Vector2(-196, 10) ## Its place as it talks, seen from the sack's.

var says := VesperSays.new("Alistair")
var _bird := Sprite2D.new()
var _sack: SpoilsButton
var _line := ""
var _state := "" ## "", "carrying", "talking" or "leaving".
var _t := 0.0 ## Seconds into the state.
var _time := 0.0
var _at := Vector2.ZERO ## Where it was as the state began.


func _init() -> void:
	name = "OwlCourier"
	_bird.hframes = Owl.COLUMNS
	_bird.vframes = Owl.ROWS.size()
	_bird.scale = Vector2.ONE * OwlEscort.SCALE
	_bird.visible = false
	add_child(_bird)
	add_child(says)


## Whether it's about, or its words are: Vesper lets it finish.
func is_busy() -> bool:
	return _state != "" or says.speaking()


func bring(sack: SpoilsButton, line: String) -> void:
	_sack = sack
	_line = line
	_bird.texture = Wardrobe.sheet(Wardrobe.ALISTAIR)
	_bird.flip_h = false
	_go("carrying")
	Sound.play("wings")


## `width`: the battle's. `fighting`: a boss or a Trial came, so it lets go and leaves without a word.
func step(delta: float, width: float, fighting: bool) -> void:
	if fighting:
		says.stop()
	says.visible = says.speaking()
	if says.visible:
		says.advance(delta)
		says.reset_size()
		says.position = Vector2(roundf((width - says.size.x) / 2.0), BattleView.BUTTON_Y - 4.0)
	if _state == "":
		return
	if fighting and _state != "leaving":
		if _state == "carrying":
			_sack.drop()
		_line = ""
		_go("leaving")
	_t += delta
	_time += delta * (1.7 if _state == "carrying" else 1.0) # it's hard work
	_bird.visible = true
	_bird.frame = Owl.ROWS.find("flap") * Owl.COLUMNS + Owl.frame_of("flap", _time)
	var rest := _sack.rest()
	match _state:
		"carrying":
			var k := minf(_t / CARRY, 1.0)
			var over := rest - Vector2(0, HOLD + LIFT)
			var at := Vector2(lerpf(FROM.x, over.x, 1.0 - pow(1.0 - k, 1.6)), lerpf(rest.y + FROM.y, over.y, smoothstep(0.0, 1.0, k)))
			_put(at + Vector2(sin(_t * 5.0) * 7.0, absf(sin(_t * 6.5)) * 16.0) * (1.0 - k * 0.7)) # it sinks between strokes
			_sack.carry(_bird.position + Vector2(sin(_t * 5.0 - 0.8) * 6.0, HOLD))
			if k >= 1.0:
				_sack.drop()
				Sound.play("hoot")
				_go("talking")
		"talking":
			var k := smoothstep(0.0, 1.0, minf(_t / ASIDE, 1.0))
			_put(_at.lerp(rest + BESIDE, k) + Vector2(sin(_time * 1.3) * 5.0, sin(_time * 2.6) * 8.0) * k)
			if _t >= ASIDE and _line != "":
				says.say(_line)
				_line = ""
			if _t >= ASIDE + STAY:
				_go("leaving")
		"leaving":
			var k := minf(_t / LEAVE, 1.0)
			_bird.flip_h = true
			_put(_at + Vector2((FROM.x - _at.x) * pow(k, 1.6), -RISE * k))
			if k >= 1.0:
				_state = ""
				_bird.visible = false


func _go(state: String) -> void:
	_state = state
	_t = 0.0
	_at = _bird.position


func _put(at: Vector2) -> void:
	_bird.position = (at / OwlEscort.SCALE).round() * OwlEscort.SCALE
