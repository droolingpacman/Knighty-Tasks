class_name HeroSprite
extends Node2D
## The hero, drawn as a stack of indexed-color sheets with the same frames (his cape, clothes, head, headgear,
## slash arc and gloves: HeroLook.sheets) that a palette shader recolors, with the equipped weapon's own sheet
## (in full color, tools/art/weapons.py) under the gloves that grip it.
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
const SHADER := preload("res://scripts/battle/palette_swap.gdshader")
const WEAPON_SHEET := "res://assets/sprites/hero/held/weapon_%d.png"
const WEAPON_MARGIN := 16 ## How far a weapon's frame reaches past his on every side, so long blades fit.
const WEAPON_SHADER := preload("res://scripts/battle/flash.gdshader")

var anim := "idle"
var speed_scale := 1.0 ## Multiplies the animation fps.
var then_anim := "idle" ## What a one-shot animation (the attack) turns into when it ends.
var _time := 0.0
var _frame := 0
var _layers := {} ## HeroLook.LAYERS name -> Sprite2D
var _weapon := Sprite2D.new()


func _init() -> void:
	for layer: String in HeroLook.LAYERS:
		_layers[layer] = Sprite2D.new()
		if layer == "hand":
			_add(_weapon, WEAPON_SHADER)
		_add(_layers[layer], SHADER)
	_weapon.position = -Vector2(WEAPON_MARGIN, WEAPON_MARGIN)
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
	_apply_frame()


## For the portrait: a big weapon would stick into his face.
func hide_weapon() -> void:
	_weapon.visible = false


func play(new_anim: String, restart := false) -> void:
	if new_anim == anim and not restart:
		return
	anim = new_anim
	_time = 0.0
	_frame = 0
	_apply_frame()


## Plays the attack so that its slash frame shows `windup` seconds from now.
func swing(windup: float) -> void:
	speed_scale = ATTACK_HIT_FRAME / (ANIMS["attack"]["fps"] * maxf(windup, 0.01))
	play("attack", true)


## How far through the current animation it is, 0 to 1.
func progress() -> float:
	return _time / float(ANIMS[anim]["frames"])


func flash(color: Color, amount: float) -> void:
	for sprite in _layers.values() + [_weapon]:
		sprite.material.set_shader_parameter("flash_color", Color(color, amount))


func _process(delta: float) -> void:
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
	var frame: int = ANIMS[anim]["row"] * COLS + _frame
	for sprite in _layers.values() + [_weapon]:
		sprite.frame = frame
