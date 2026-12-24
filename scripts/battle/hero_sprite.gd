class_name HeroSprite
extends Node2D
## The hero, drawn as a stack of indexed-color sheets with the same frames (his cape, clothes, head, headgear,
## slash arc and gloves: HeroLook.sheets) that a palette shader recolors, with the equipped weapon's own sheet
## (in full color, tools/art/weapons.py) under the gloves that grip it.
## A weapon he thrusts with swaps the slash for frames put together from his other poses, and a four star one gives
## off particles (WeaponMotes); moves.json beside the weapon sheets describes both.
## Call apply_look() when appearance or gear changes, play() to switch animation.
##
## Sheets are 9 columns x 3 rows of 64x64 frames; the weapon's are 96x96.

const FRAME := 64
const COLS := 9
const ANIMS := {
	"idle": {"row": 0, "frames": 4, "fps": 6.0, "loop": true},
	"run": {"row": 1, "frames": 8, "fps": 12.0, "loop": true},
	"attack": {"row": 2, "frames": 5, "fps": 20.0, "loop": false}, ## Wind-up 2, slash, follow-through 2.
}
const ATTACK_HIT_FRAME := 2 ## The frame with the full slash arc, where the blow lands.
const SLASH_TIME := 0.12 ## How slowly a raised blow follows through, as a swing's wind-up.
const RAISED_FRAME := 0 ## Weapon held upright, before a slow blow (raise()).
const RAM_FRAME := 2 ## The run's stride he rams with (ram()).
const SHADER := preload("res://scripts/battle/palette_swap.gdshader")
const WEAPON_SHEET := "res://assets/sprites/hero/held/weapon_%d.png"
const MOVES := "res://assets/sprites/hero/held/moves.json"
const NO_ARC := 0 ## A frame of the arc's sheet with nothing in it.
const WEAPON_MARGIN := 16 ## How far a weapon's frame reaches past his on every side, so long blades fit.
const WEAPON_SHADER := preload("res://scripts/battle/flash.gdshader")

var anim := "idle"
var speed_scale := 1.0 ## Multiplies the animation fps.
var then_anim := "idle" ## What a one-shot animation (the attack) turns into when it ends.
var _time := 0.0
var _frame := 0
var _layers := {} ## HeroLook.LAYERS name -> Sprite2D
var _weapon := Sprite2D.new()
var _held := 0.0 ## Seconds left of a pose held still (hold()): swings and steps wait for it.
var _lunging := false ## This attack is a thrust whatever he holds (thrust()).
var _thrusts := false ## He thrusts with the weapon he holds.
var _motes := WeaponMotes.new()

static var _moves := {}


func _init() -> void:
	for layer: String in HeroLook.LAYERS:
		_layers[layer] = Sprite2D.new()
		if layer == "hand":
			_add(_weapon, WEAPON_SHADER)
		_add(_layers[layer], SHADER)
	add_child(_motes)
	apply_look(HeroLook.default_look(), 0, -1)


func _add(sprite: Sprite2D, shader: Shader) -> void:
	var material := ShaderMaterial.new()
	material.shader = shader
	sprite.material = material
	sprite.centered = false
	sprite.hframes = COLS
	sprite.vframes = 3
	add_child(sprite)


## The sheet of the weapon he holds, by its rank. With none equipped (-1) he keeps the first one.
static func weapon_sheet(rank: int) -> Texture2D:
	return load(WEAPON_SHEET % clampi(rank, 0, Balance.RANKS - 1))


## The weapon sheets' moves.json: where the weapon is in each frame, the thrust, and where particles come off.
static func moves() -> Dictionary:
	if _moves.is_empty():
		_moves = JSON.parse_string(FileAccess.get_file_as_string(MOVES))
	return _moves


static func thrusts(rank: int) -> bool:
	return moves()["thrust"]["grips"].has(str(rank))


## Dresses the hero for a look, the equipped weapon's rank and the armor's grade (-1 = none), and hands him the weapon.
func apply_look(look: Dictionary, weapon_rank: int, armor_grade: int) -> void:
	var sheets := HeroLook.sheets(look, armor_grade)
	var to := HeroLook.targets(look, Balance.grade_of(maxi(weapon_rank, 0)), armor_grade)
	for layer: String in _layers:
		var sprite: Sprite2D = _layers[layer]
		sprite.visible = sheets[layer] != ""
		if sprite.visible:
			sprite.texture = load(HeroLook.LAYER % sheets[layer])
			sprite.material.set_shader_parameter("palette", HeroLook.palette_texture(sheets[layer], to))
	_weapon.texture = weapon_sheet(weapon_rank)
	_thrusts = thrusts(weapon_rank)
	_motes.set_weapon(weapon_rank)
	_apply_frame()


## For the portrait: a big weapon would stick into his face.
func hide_weapon() -> void:
	_weapon.visible = false
	_motes.visible = false


func play(new_anim: String, restart := false) -> void:
	if _held > 0.0 or (new_anim == anim and not restart):
		return
	anim = new_anim
	_time = 0.0
	_frame = 0
	_apply_frame()


## Plays the attack so that the frame its blow lands on shows `windup` seconds from now.
func swing(windup: float) -> void:
	if _held > 0.0:
		return
	speed_scale = ATTACK_HIT_FRAME / (ANIMS["attack"]["fps"] * maxf(windup, 0.01))
	_lunging = false
	play("attack", true)


## A thrust in place of the slash, with any weapon (the Lunge skill).
func thrust(windup: float) -> void:
	swing(windup)
	_lunging = true
	_apply_frame()


## Holds the full thrust, weapon straight out, for `seconds` (a spin).
func hold(seconds: float) -> void:
	_held = 0.0
	thrust(0.01)
	_frame = ATTACK_HIT_FRAME
	_time = _frame
	speed_scale = 1.0
	_held = seconds
	_apply_frame()


## Raises his weapon and holds it there for `seconds`, until bring_down().
func raise(seconds: float) -> void:
	_held = 0.0
	swing(1.0)
	_frame = RAISED_FRAME
	_time = _frame
	speed_scale = 1.0
	_held = seconds + 0.1 # the blow, which ends it, comes a little after a slow frame
	_apply_frame()


## The raised weapon comes down: straight to the slash, as the blow lands now.
func bring_down() -> void:
	_held = 0.0
	swing(SLASH_TIME)
	_frame = ATTACK_HIT_FRAME
	_time = _frame
	_apply_frame()


## Holds a long stride, weapon low and shoulder first, for `seconds`.
func ram(seconds: float) -> void:
	_held = 0.0
	_lunging = false
	anim = "run"
	_frame = RAM_FRAME
	_time = _frame
	speed_scale = 1.0
	_held = seconds
	_apply_frame()


## How far through the current animation it is, 0 to 1.
func progress() -> float:
	return _time / float(ANIMS[anim]["frames"])


func flash(color: Color, amount: float) -> void:
	for sprite in _layers.values() + [_weapon]:
		sprite.material.set_shader_parameter("flash_color", Color(color, amount))


## How hot his weapon glows, 0 to 1 (the Cinderbrand skill).
func heat(amount: float) -> void:
	_weapon.material.set_shader_parameter("heat", amount)


## The color of the light on him (his weapon keeps its own).
func light(color: Color) -> void:
	for sprite: Sprite2D in _layers.values():
		sprite.material.set_shader_parameter("light", color)


func _process(delta: float) -> void:
	if _held > 0.0:
		_held -= delta
		return
	var a: Dictionary = ANIMS[anim]
	_time += delta * a["fps"] * speed_scale
	var f := int(_time)
	if f >= a["frames"]:
		if a["loop"]:
			_time = fmod(_time, a["frames"])
			f = int(_time)
		else:
			speed_scale = 1.0
			play(then_anim)
			return
	if f != _frame:
		_frame = f
		_apply_frame()


func _apply_frame() -> void:
	var body: int = ANIMS[anim]["row"] * COLS + _frame
	var held := body
	var arc := body
	var move := 0.0
	if (_thrusts or _lunging) and anim == "attack":
		var way: Dictionary = moves()["thrust"]
		body = int(way["body"][_frame])
		held = int(way["column"]) + _frame if _thrusts else body # a sword keeps the pose's own grip
		move = way["move"][_frame]
		arc = NO_ARC
	for layer: String in _layers:
		_layers[layer].frame = arc if layer == "arc" else body
		_layers[layer].position.x = move
	_weapon.frame = held
	_weapon.position = Vector2(move - WEAPON_MARGIN, -WEAPON_MARGIN)
	_motes.follow(held, move, anim)
