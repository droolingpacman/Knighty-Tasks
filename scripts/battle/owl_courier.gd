class_name OwlCourier
extends Node2D
## Alistair bringing the sack of what the knight earned while away, every time there's one (SpoilsButton): it flaps in low under a sack
## nearly as big as itself, lets go of it over its place in the sky, says something and flies home. If it was flying along behind him
## (OwlEscort) it goes off to fetch the sack first, and back to him after. There's only ever one owl: the other waits while this one's out.
## What it says is up to the hour and the sack (Alistair.hand_over). BattleView moves it on (step).

const HOLD := [75.0, 58.0] ## The sack's middle hangs this far below its own: with room in the sky and without...
const LIFT := [56.0, 20.0] ## ...and it lets go this far above the sack's place.
const FROM := Vector2(-200, 150) ## Where it comes from: left of the screen's edge, and this far below the place.
const FETCH := 0.8 ## Seconds to fly off for the sack...
const CARRY := 2.0 ## ...to bring it...
const ASIDE := 0.6 ## ...to get out of the way...
const STAY := 2.8 ## ...beside the sack, talking...
const LEAVE := 1.2 ## ...and to fly home, or back to the knight.
const RISE := 110.0 ## How far up it goes as it flies home.
const BESIDE := Vector2(-196, 10) ## Its place as it talks, seen from the sack's.
const CALL := Vector2(110, -20) ## Where it calls out, seen from the sack's place.

var says := VesperSays.new("Alistair")
var say: Callable ## (text, at, color, size): floating text, from BattleView.
var escort: OwlEscort
var _bird := Sprite2D.new()
var _sack: SpoilsButton
var _line := ""
var _state := "" ## "", "fetching", "carrying", "talking", "joining" or "leaving".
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


func is_out() -> bool:
	return _state != ""


## Whether it's out, or its words are still up: Vesper lets it finish.
func is_busy() -> bool:
	return is_out() or says.speaking()


func bring(sack: SpoilsButton) -> void:
	_sack = sack
	_line = ""
	says.stop()
	_bird.texture = Wardrobe.sheet(Wardrobe.ALISTAIR)
	_bird.flip_h = false
	var there := escort.visible
	_bird.position = escort.take_off()
	_go("fetching" if there else "carrying")
	Sound.play("wings")


## The battle went out of sight, and it may be seen at the camp next: it's done here at once. A sack it still had is brought once the battle is back.
func call_off() -> void:
	says.stop()
	says.visible = false
	if not is_out():
		return
	if _state == "carrying":
		_sack.take_back()
	_line = ""
	_end()
	escort.away = false


## `width`: the battle's. `knight`: his feet. `fighting`: a boss or a Trial came, so it lets go and leaves without a word.
func step(delta: float, width: float, knight: Vector2, fighting: bool) -> void:
	if fighting or _sack != null and not _sack.roomy: # with a menu open its words would cover the sack
		_line = ""
		says.stop()
	says.visible = says.speaking()
	if says.visible:
		says.advance(delta)
		says.reset_size()
		says.position = Vector2(roundf((width - says.size.x) / 2.0), BattleView.BUTTON_Y - 4.0)
	if not is_out():
		return
	if fighting and _state in ["fetching", "carrying", "talking"]:
		if _state == "carrying":
			_sack.drop()
		_part()
	_t += delta
	_time += delta * (1.7 if _state == "carrying" else 1.0) # it's hard work
	_bird.visible = true
	_bird.frame = Owl.ROWS.find("flap") * Owl.COLUMNS + Owl.frame_of("flap", _time)
	var rest := _sack.rest()
	var low := 0 if _sack.roomy else 1
	match _state:
		"fetching":
			var k := minf(_t / FETCH, 1.0)
			_bird.flip_h = true
			_put(_at + Vector2((FROM.x - _at.x) * pow(k, 1.6), -40.0 * k))
			if k >= 1.0:
				_bird.flip_h = false
				_go("carrying")
		"carrying":
			var k := minf(_t / CARRY, 1.0)
			var over := rest - Vector2(0, HOLD[low] + LIFT[low])
			var at := Vector2(lerpf(FROM.x, over.x, 1.0 - pow(1.0 - k, 1.6)), lerpf(rest.y + FROM.y, over.y, smoothstep(0.0, 1.0, k)))
			_put(at + Vector2(sin(_t * 5.0) * 7.0, absf(sin(_t * 6.5)) * 16.0) * (1.0 - k * 0.7)) # it sinks between strokes
			_sack.carry(_bird.position + Vector2(sin(_t * 5.0 - 0.8) * 6.0, HOLD[low]))
			if k >= 1.0:
				_sack.drop()
				Sound.play("hoot")
				_hand_over(rest)
		"talking":
			var k := smoothstep(0.0, 1.0, minf(_t / ASIDE, 1.0))
			_put(_at.lerp(rest + BESIDE, k) + Vector2(sin(_time * 1.3) * 5.0, sin(_time * 2.6) * 8.0) * k)
			if _t >= ASIDE and _line != "":
				says.say(_line)
				_line = ""
			if _t >= ASIDE + STAY:
				_part()
		"joining":
			var k := smoothstep(0.0, 1.0, minf(_t / LEAVE, 1.0))
			var place := escort.place(knight)
			_bird.flip_h = k < 0.8 and place.x < _at.x
			_put(_at.lerp(place, k))
			if k >= 1.0:
				_end()
				escort.come_back(knight, width)
		"leaving":
			var k := minf(_t / LEAVE, 1.0)
			_bird.flip_h = true
			_put(_at + Vector2((FROM.x - _at.x) * pow(k, 1.6), -RISE * k))
			if k >= 1.0:
				_end()
				escort.away = false


## A line beside the sack, or only a word on its way past. The words' bubble would cover the sack in a low sky.
func _hand_over(at: Vector2) -> void:
	var words := Alistair.hand_over(Game.state, Vesper.now(), _sack.roomy, Game.rng)
	if words["line"]:
		_line = words["text"]
		_go("talking")
		return
	if words["text"] != "" and say.is_valid():
		say.call(words["text"], at + CALL, UITheme.GOLD, 24)
	_part()


func _part() -> void:
	_line = ""
	_go("joining" if escort.is_wanted() else "leaving")


func _end() -> void:
	_state = ""
	_bird.visible = false


func _go(state: String) -> void:
	_state = state
	_t = 0.0
	_at = _bird.position


func _put(at: Vector2) -> void:
	_bird.position = (at / OwlEscort.SCALE).round() * OwlEscort.SCALE
