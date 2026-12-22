class_name SeatedHero
extends Node2D
## The knight sitting by the camp's fire, in whatever he wears: one still frame of clothes and cape drawn for this
## (tools/art/sit.py) under the first frame of his usual head and headgear, which rise and fall as he breathes.

const HEAD := Vector2(-1, -2) ## From the head's place in its own sheet to where it is as he sits (sit.py).
const SHEET := "res://assets/sprites/hero/sit/%s.png"
const LAYERS := ["cape", "body", "head", "gear"]
const DRAWN := ["cape", "body"] ## Layers with a sheet for sitting; the others are his usual ones...
const BREATH := 3.2 ## Seconds.

var _layers := {}
var _time := 0.0


func _init() -> void:
	for layer: String in LAYERS:
		var sprite := Sprite2D.new()
		var material := ShaderMaterial.new()
		material.shader = HeroSprite.SHADER
		sprite.material = material
		sprite.centered = false
		add_child(sprite)
		_layers[layer] = sprite


## The sheets he wears as he sits: layer -> [HeroLook's name of it, whether it was drawn for sitting]. "" for none.
static func sheets(look: Dictionary, armor_grade: int) -> Dictionary:
	var usual := HeroLook.sheets(look, armor_grade)
	var out := {}
	for layer: String in LAYERS:
		var sheet: String = usual[layer]
		var seated := sheet != "" and (layer in DRAWN or ResourceLoader.exists(SHEET % sheet)) # ...but a mantle's front
		out[layer] = ("sit/" if seated else "") + sheet
	return out


func apply_look(look: Dictionary, weapon_rank: int, armor_grade: int) -> void:
	var worn := sheets(look, armor_grade)
	var to := HeroLook.targets(look, Balance.grade_of(maxi(weapon_rank, 0)), armor_grade)
	for layer: String in LAYERS:
		var sprite: Sprite2D = _layers[layer]
		sprite.visible = worn[layer] != ""
		if not sprite.visible:
			continue
		var seated: bool = worn[layer].begins_with("sit/")
		sprite.texture = load(HeroLook.LAYER % worn[layer])
		sprite.hframes = 1 if seated else HeroSprite.COLS
		sprite.vframes = 1 if seated else 3
		sprite.position = Vector2.ZERO if seated else HEAD
		sprite.material.set_shader_parameter("palette", HeroLook.palette_texture(worn[layer], to))


## The color of the light on him.
func light(color: Color) -> void:
	for sprite: Sprite2D in _layers.values():
		sprite.material.set_shader_parameter("light", color)


func _process(delta: float) -> void:
	_time += delta
	var out := 1.0 if fmod(_time, BREATH) > BREATH * 0.55 else 0.0
	for layer in ["head", "gear"]:
		_layers[layer].position.y = (HEAD.y if not _seated(layer) else 0.0) + out


func _seated(layer: String) -> bool:
	return _layers[layer].hframes == 1
