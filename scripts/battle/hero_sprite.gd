class_name HeroSprite
extends Node2D
## The hero, drawn from one indexed-color sheet that a palette shader recolors.
## Call apply_look() when appearance or gear changes, play() to switch animation.
##
## The sheet comes from tools/art/characters.py: 9 columns x 3 rows of 64x64 frames.

const FRAME := 64
const COLS := 9
const ANIMS := {
	"idle": {"row": 0, "frames": 4, "fps": 6.0, "loop": true},
	"run": {"row": 1, "frames": 8, "fps": 12.0, "loop": true},
	"attack": {"row": 2, "frames": 5, "fps": 20.0, "loop": false}, ## Wind-up 2, slash, follow-through 2.
}
const ATTACK_HIT_FRAME := 2 ## The frame with the full slash arc, where the blow lands.
const SHEET := preload("res://assets/sprites/hero/hero.png")
const SHADER := preload("res://scripts/battle/palette_swap.gdshader")

var anim := "idle"
var speed_scale := 1.0 ## Multiplies the animation fps.
var then_anim := "idle" ## What a one-shot animation (the attack) turns into when it ends.
var _time := 0.0
var _frame := 0
var _sprite := Sprite2D.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = SHADER
	_sprite.texture = SHEET
	_sprite.centered = false
	_sprite.hframes = COLS
	_sprite.vframes = 3
	_sprite.material = _material
	add_child(_sprite)


## Recolors the hero for a look and the equipped gear grades (-1 = none).
func apply_look(look: Dictionary, weapon_grade: int, armor_grade: int) -> void:
	_material.set_shader_parameter("palette", HeroLook.palette_texture(look, weapon_grade, armor_grade))
	_apply_frame()


## Shoulder armor shape by armor grade (tools/art/hero.py ARMOR_SHAPES).
static func armor_shape(armor_grade: int) -> String:
	if armor_grade >= 6:
		return "aegis"
	return "spiked" if armor_grade >= 3 else "plate"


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
	_material.set_shader_parameter("flash_color", Color(color, amount))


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
	_sprite.frame = ANIMS[anim]["row"] * COLS + _frame
