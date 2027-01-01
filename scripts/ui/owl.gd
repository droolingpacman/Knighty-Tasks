class_name Owl
extends Sprite2D
## Alistair on the camp's perch: flying down to it, sitting there and flying off again. Its frames are tools/art/owl.py's.
## Positions are its feet, in the parent's art pixels. The one following the knight in battle is OwlEscort.

signal set_off ## On its way down.
signal landed

const SIDE := 64
const FEET := Vector2(32, 55) ## In a frame.
const ROWS := ["idle", "tilt", "happy", "wings", "flap"] ## The sheet's rows (ROWS in owl.py).
const COLUMNS := 16
## Anim -> [frames in order, frames a second, whether it goes on]. The others end in idle.
const ANIMS := {
	"idle": [[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], 5.0, true],
	"tilt": [[0, 1, 2, 3, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 7, 8], 9.0, false],
	"happy": [[1, 2, 3, 4, 5, 6, 7, 6, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 3, 2, 1], 9.0, false],
	"flap": [[0, 1, 2, 3, 4, 5, 6, 7], 12.0, true],
}
const OPENING := 9 ## Frames of its wings opening; backwards, they fold.
const WING_FPS := 14.0
const FLIGHT := 1.5 ## Seconds on the wing, coming or going...
const LANDING := OPENING / WING_FPS ## ...and between that and sitting.
const FROM := Vector2(-250, -116) ## Where it comes from, seen from the perch: the oak over the shop...
const OVER := Vector2(-90, -100) ## ...by way of here...
const HOVER := Vector2(-3, -9) ## ...to just above the branch.
const AWAY := Vector2(90, -190) ## And where it goes.

var perch := Vector2.ZERO: set = _set_perch
var _state := "away" ## "away", "coming", "landing", "sitting", "rising" or "leaving".
var _anim := "idle"
var _t := 0.0 ## Seconds into the state, or into the anim as it sits.
var _rests := 0 ## Times round the idle since it last looked about.


func _init() -> void:
	dress()
	hframes = COLUMNS
	vframes = ROWS.size()
	centered = false
	visible = false


func _set_perch(at: Vector2) -> void:
	perch = at
	_stand(at)


## Puts on what it wears today.
func dress() -> void:
	texture = Wardrobe.sheet(Wardrobe.ALISTAIR)


func is_away() -> bool:
	return _state == "away"


func is_coming() -> bool:
	return _state == "coming"


func is_sitting() -> bool:
	return _state == "sitting"


## Flies down to the perch.
func come() -> void:
	dress()
	_enter("coming")
	Sound.play("wings")
	set_off.emit()


## It's on the perch at once.
func sit() -> void:
	dress()
	_enter("sitting")
	_play("idle")
	landed.emit()


func leave() -> void:
	_enter("rising")
	Sound.play("wings")


## It isn't here, without a flight.
func vanish() -> void:
	_enter("away")


## Moves as it speaks: "idle", "tilt" or "happy".
func play(anim: String) -> void:
	if is_sitting():
		_play(anim)


func _play(anim: String) -> void:
	_anim = anim
	_t = 0.0
	_rests = 0
	step(0.0)


func _enter(state: String) -> void:
	_state = state
	_t = 0.0
	visible = state != "away"
	step(0.0)


## Moves it on by `delta` seconds. The scene calls this while it's on screen.
func step(delta: float) -> void:
	_t += delta
	match _state:
		"coming":
			var k := 1.0 - pow(1.0 - minf(_t / FLIGHT, 1.0), 1.6) # slows as it nears
			_stand(perch + FROM * (1.0 - k) * (1.0 - k) + OVER * 2.0 * k * (1.0 - k) + HOVER * k * k)
			_show("flap", frame_of("flap", _t))
			modulate.a = minf(_t / 0.25, 1.0) # out of the leaves
			if _t >= FLIGHT:
				_enter("landing")
		"landing":
			_stand(perch + HOVER * (1.0 - minf(_t / LANDING * 1.6, 1.0)))
			_show("wings", OPENING - 1 - mini(int(_t * WING_FPS), OPENING - 1))
			if _t >= LANDING:
				sit()
		"sitting":
			_stand(perch)
			modulate.a = 1.0
			var anim: Array = ANIMS[_anim]
			if _t * anim[1] >= anim[0].size():
				_t = 0.0
				_rests += 1
				if _anim != "idle":
					_anim = "idle"
				elif _rests >= 4: # it's a curious owl
					_anim = "tilt"
					_rests = 0
			_show(_anim, frame_of(_anim, _t))
		"rising":
			_show("wings", mini(int(_t * WING_FPS), OPENING - 1))
			if _t >= LANDING:
				_enter("leaving")
		"leaving":
			var k := pow(minf(_t / FLIGHT, 1.0), 1.5)
			_stand(perch + HOVER + AWAY * k)
			_show("flap", frame_of("flap", _t))
			modulate.a = minf((FLIGHT - _t) / 0.25, 1.0)
			if _t >= FLIGHT:
				_enter("away")


static func frame_of(anim: String, seconds: float) -> int:
	var frames: Array = ANIMS[anim][0]
	return frames[int(seconds * ANIMS[anim][1]) % frames.size()]


func _show(row: String, column: int) -> void:
	frame = ROWS.find(row) * COLUMNS + column


func _stand(feet: Vector2) -> void:
	position = (feet - FEET).round()
