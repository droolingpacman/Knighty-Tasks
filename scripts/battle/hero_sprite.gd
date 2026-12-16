class_name HeroSprite
extends Node2D
## The hero, drawn as a stack of indexed-color layers that share one palette.
## Call apply_look() when appearance or gear changes, play() to switch animation.
##
## Layer sheets come from tools/art/hero.py: 8 columns x 3 rows of 64x64 frames.

signal attack_hit_frame ## Emitted on the attack frame where the blade connects.

const FRAME := 64
const COLS := 8
const ANIMS := {
	"idle": {"row": 0, "frames": 4, "fps": 6.0, "loop": true},
	"run": {"row": 1, "frames": 6, "fps": 10.0, "loop": true},
	"attack": {"row": 2, "frames": 6, "fps": 14.0, "loop": false},
}
const ATTACK_HIT_FRAME := 2
const HAIR_FILES := ["spiky", "swept", "long", "hood"] ## Matches HeroLook.HAIR_STYLES.
const SHADER := preload("res://scripts/battle/palette_swap.gdshader")

var anim := "idle"
var speed_scale := 1.0 ## Multiplies the animation fps (attack speed).
var _time := 0.0
var _frame := 0
var _layers: Array[Sprite2D] = []
var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = SHADER


## Rebuilds the layer stack for a look and the equipped gear grades (-1 = none).
func apply_look(look: Dictionary, weapon_grade: int, armor_grade: int) -> void:
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	var hair: String = HAIR_FILES[look["hair_style"]]
	var outfit := Outfits.find(str(look.get("outfit", "")))
	var names := []
	if outfit.get("cape", false):
		names.append("outfit_back_cape")
	names.append_array(["legs_back", "coat_back"])
	var hides_hair: bool = outfit.get("hides_hair", false)
	if not hides_hair:
		names.append("hair_back_" + hair)
	names.append_array(["legs_front", "torso", "head"])
	if not hides_hair:
		names.append("hair_" + hair)
	for piece in outfit.get("front", []):
		names.append("outfit_" + piece)
	if look.get("show_armor", true) and armor_grade >= 0:
		names.append("armor_" + armor_shape(armor_grade))
	if HeroLook.SCARVES[look["scarf"]][1] != "":
		names.append("scarf")
	names.append("arm")
	if weapon_grade >= 0:
		names.append("weapon_%d" % weapon_grade)
	names.append("fist")
	for n in names:
		var sprite := Sprite2D.new()
		sprite.texture = load("res://assets/sprites/hero/%s.png" % n)
		sprite.centered = false
		sprite.hframes = COLS
		sprite.vframes = 3
		sprite.material = _material
		add_child(sprite)
		_layers.append(sprite)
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
			play("idle")
			return
	if f != _frame:
		_frame = f
		if anim == "attack" and _frame == ATTACK_HIT_FRAME:
			attack_hit_frame.emit()
		_apply_frame()


func _apply_frame() -> void:
	var a: Dictionary = ANIMS[anim]
	for layer in _layers:
		layer.frame = a["row"] * COLS + _frame
