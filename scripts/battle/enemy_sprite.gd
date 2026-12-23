class_name EnemySprite
extends Sprite2D
## One enemy or boss as drawn: it walks, strikes and falls. Its sheet and measures come from
## assets/sprites/enemies/enemies.json (tools/art/characters.py). BattleView makes and moves it.
##
## The wind-up of a blow follows the enemy's own attack clock, so its strike frame shows
## just as the damage lands. One that flies keeps moving while it waits, and drops to the road when it dies.

const PIXEL := 3 ## Screen pixels per art pixel (BattleView.PIXEL_SCALE).
const WALK_FPS := 10.0
const WINDUP := 0.35 ## Seconds from the start of a blow to its strike frame.
const FOLLOW := 0.3 ## Seconds from the strike frame back to standing.
const FALL := 0.45 ## Seconds to fall when killed...
const LIE := 0.35 ## ...to lie there...
const FADE := 0.3 ## ...and to fade away.
const FILE := "res://assets/sprites/enemies/enemies.json"
const SHEET := "res://assets/sprites/enemies/%s.png"

static var _all := {}

var info: Dictionary
var kind := ""
var _since_blow := INF ## Seconds since its last blow landed.
var _blow := "attack" ## The animation of that blow.
var _height := 0.0 ## Art pixels it hovers over the road.


## Every enemy's measures, by kind.
static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


func setup(enemy_kind: String) -> void:
	kind = enemy_kind
	info = all()[kind]
	texture = load(SHEET % kind)
	hframes = int(info["cols"])
	vframes = info["rows"].size()
	centered = false
	_height = info["lift"]
	scale = Vector2(PIXEL, PIXEL)
	set_meta("base", modulate)


## A Trial monster comes in its own way (Promotion.MONSTERS). `near`: 0 at the edge of the road, 1 at the knight.
func enter(way: String, near: float) -> void:
	if way == "loom": # a black shape that gains its colors as it nears
		self_modulate = Color.BLACK.lerp(Color.WHITE, smoothstep(0.35, 1.0, near))


func has_anim(anim: String) -> bool:
	return info["rows"].has(anim)


## Shows the right frame for now. `until_blow`: seconds until its next blow lands, INF when none is coming.
func pose(delta: float, time: float, moving: bool, until_blow: float, special: bool) -> void:
	_since_blow += delta
	var last := hframes - 1
	var next := "special" if special and has_anim("special") else "attack"
	if moving:
		_since_blow = INF
		_show("walk", 1 + int(time * WALK_FPS) % last) # the first frame is the standing one
	elif until_blow < WINDUP:
		_show(next, int((1.0 - until_blow / WINDUP) * _strike(next)))
	elif _since_blow < FOLLOW:
		var from := _strike(_blow)
		_show(_blow, from + int(_since_blow / FOLLOW * (last - from + 1)))
	elif info["floats"]:
		_show("walk", 1 + int(time * WALK_FPS) % last)
	else:
		_show("walk", 0)


## Its blow has just landed.
func struck(special: bool) -> void:
	_blow = "special" if special and has_anim("special") else "attack"
	_since_blow = 0.0


## It falls, lies there and fades, then frees itself. The colors of a hit's flash settle first.
func fall() -> void:
	modulate = get_meta("base")
	var t := create_tween()
	t.tween_method(_fall_to, 0.0, 1.0, FALL)
	t.tween_interval(LIE)
	t.tween_property(self, "modulate:a", 0.0, FADE)


func _fall_to(share: float) -> void:
	_show("death", 1 + int(share * (hframes - 1.01)))
	_height = info["lift"] * (1.0 - share)


## Where its sheet goes so that it stands `x` screen pixels across on a road at `ground`.
func stand_at(x: float, ground: float) -> void:
	position = Vector2(snappedf(x - info["anchor"] * scale.x, PIXEL),
		ground - (info["feet"] + 1 + roundf(_height)) * scale.y + 2 * PIXEL)


## The top of its head, and the middle of the part of its body in reach.
func head() -> Vector2:
	return position + Vector2(info["body"][0], info["top"]) * scale


func body() -> Vector2:
	return position + Vector2(info["body"][0], info["body"][1]) * scale


func _strike(anim: String) -> int:
	return int(info["strike"][anim])


func _show(anim: String, column: int) -> void:
	frame_coords = Vector2i(clampi(column, 0, hframes - 1), info["rows"].find(anim))
