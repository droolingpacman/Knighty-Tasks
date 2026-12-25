class_name EnemySprite
extends Sprite2D
## One enemy or boss as drawn: it walks, strikes and falls. Its sheet and measures come from
## assets/sprites/enemies/enemies.json (tools/art/characters.py). BattleView makes and moves it.
##
## The wind-up of a blow follows the enemy's own attack clock, so its strike frame shows
## just as the damage lands. One that flies keeps moving while it waits, and drops to the road when it dies.
## One that stands breathes: its head and shoulders sink a pixel, then its chest, and rise again.

const PIXEL := 3 ## Screen pixels per art pixel (BattleView.PIXEL_SCALE).
const WALK_FPS := 10.0
const WINDUP := 0.35 ## Seconds from the start of a blow to its strike frame.
const RAISE := 0.35 ## Seconds in which it raises itself for a special; it holds that, trembling...
const TREMBLE := 0.5 ## ...in the last moments, until the blow falls.
const FOLLOW := 0.3 ## Seconds from the strike frame back to standing.
const FALL := 0.45 ## Seconds to fall when killed...
const LIE := 0.35 ## ...to lie there...
const FADE := 0.3 ## ...and to fade away.
const SWOOP := 80.0 ## Art pixels over the road where one that swoops in starts.
const SHADER := preload("res://scripts/battle/enemy_sprite.gdshader")
const BREATH := 1.9 ## Seconds to breathe in and out.
const SHOULDERS := 0.4 ## How far down its body the first part to sink goes, from head to feet...
const CHEST := 0.68 ## ...and the second.
const SHADOW := Color(0.02, 0.02, 0.05, 0.5)
const FILE := "res://assets/sprites/enemies/enemies.json"
const SHEET := "res://assets/sprites/enemies/%s.png"

static var _all := {}

var info: Dictionary
var kind := ""
var _since_blow := INF ## Seconds since its last blow landed.
var _blow := "attack" ## The animation of that blow.
var _height := 0.0 ## Art pixels it hovers over the road.
var _shadow: Node2D
var _above := 0.0 ## ...and how much higher it still is on its way in, or lower.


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
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("frame_height", float(texture.get_height()) / vframes)
	set_meta("base", modulate)
	if info.has("shadow"):
		_shadow = Node2D.new()
		_shadow.show_behind_parent = true
		_shadow.draw.connect(_draw_shadow)
		add_child(_shadow)


## A Trial monster comes in its own way (Promotion.MONSTERS). `near`: 0 at the edge of the road, 1 at the knight.
func enter(way: String, near: float) -> void:
	match way:
		"loom": # a black shape that gains its colors as it nears
			self_modulate = Color.BLACK.lerp(Color.WHITE, smoothstep(0.35, 1.0, near))
		"swoop": # down from the sky
			_above = SWOOP * (1.0 - smoothstep(0.1, 0.85, near))
		"rise": # up out of the road, which hides the rest of it
			var hidden: float = (info["feet"] - info["top"]) * (1.0 - smoothstep(0.2, 0.7, near))
			_above = -hidden
			material.set_shader_parameter("road", info["feet"] + info["shadow"][2] + 1 - hidden if hidden > 0.0 else 10000.0)


## The shadow a huge monster throws on the road, from its far feet to its near ones: solid in the middle, dithered at the rim.
func _draw_shadow() -> void:
	var from: float = info["shadow"][0]
	var to: float = info["shadow"][1]
	var middle := Vector2((from + to) / 2.0, info["feet"] + info["shadow"][2] / 2.0)
	var half := Vector2((to - from) / 2.0 + 4.0, info["shadow"][2] / 2.0 + 2.5)
	for y in range(floori(middle.y - half.y), ceili(middle.y + half.y) + 1):
		for x in range(floori(middle.x - half.x), ceili(middle.x + half.x) + 1):
			var out := ((Vector2(x, y) - middle) / half).length()
			if out < 0.8 or out < 1.0 and (x + y) % 2 == 0:
				_shadow.draw_rect(Rect2(x, y, 1, 1), SHADOW)


func has_anim(anim: String) -> bool:
	return info["rows"].has(anim)


## Shows the right frame for now. `until_blow`: seconds until its next blow lands, INF when none is coming.
func pose(delta: float, time: float, moving: bool, until_blow: float, special: bool) -> void:
	_since_blow += delta
	var last := hframes - 1
	var next := "special" if special and has_anim("special") else "attack"
	var sunk := 0.0
	if moving:
		_since_blow = INF
		_show("enter" if _above > 2.0 and has_anim("enter") else "walk", 1 + int(time * WALK_FPS) % last) # the first frame is the standing one
	elif special and until_blow <= Combat.SPECIAL_WINDUP: # a long wind-up, for all to see
		_show(next, mini(int((Combat.SPECIAL_WINDUP - until_blow) / RAISE * _strike(next)), _strike(next) - 1))
	elif until_blow < WINDUP:
		_show(next, int((1.0 - until_blow / WINDUP) * _strike(next)))
	elif _since_blow < FOLLOW:
		var from := _strike(_blow)
		_show(_blow, from + int(_since_blow / FOLLOW * (last - from + 1)))
	elif info["floats"]:
		_show("walk", 1 + int(time * WALK_FPS) % last)
	else:
		_show("walk", 0)
		sunk = breath(time)
	material.set_shader_parameter("sink", lerpf(info["top"], info["feet"], sunk) if sunk > 0.0 else 0.0)


## How far down its body is a pixel lower at `time`, 0 (none of it) to CHEST.
static func breath(time: float) -> float:
	var out := 0.5 - 0.5 * cos(time / BREATH * TAU)
	return 0.0 if out < 0.35 else SHOULDERS if out < 0.7 else CHEST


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
	if _shadow:
		_shadow.position.y = roundf(_height + _above) # it stays on the road under one in the air
		_shadow.visible = _above >= 0.0
	position = Vector2(snappedf(x - info["anchor"] * scale.x, PIXEL),
		ground - (info["feet"] + 1 + roundf(_height + _above)) * scale.y + 2 * PIXEL)


## The top of its head, and the middle of the part of its body in reach.
func head() -> Vector2:
	return position + Vector2(info["body"][0], info["top"]) * scale


func body() -> Vector2:
	return position + Vector2(info["body"][0], info["body"][1]) * scale


func _strike(anim: String) -> int:
	return int(info["strike"][anim])


func _show(anim: String, column: int) -> void:
	frame_coords = Vector2i(clampi(column, 0, hframes - 1), info["rows"].find(anim))
