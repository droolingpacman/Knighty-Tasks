class_name SeatedHero
extends Node2D
## The knight sitting by the camp's fire, in whatever he wears: his animation "sit". His head rises and falls as he breathes.

const BREATHING := ["face", "hair", "gear"]
const BREATH := 3.2 ## Seconds.

var _layers := {}
var _time := 0.0


func _init() -> void:
	for slot: String in HeroLook.rig().slots:
		if slot == "weapon" or slot == "arc":
			continue
		var sprite := Sprite2D.new()
		var material := ShaderMaterial.new()
		material.shader = HeroSprite.SHADER
		sprite.material = material
		sprite.centered = false
		sprite.hframes = HeroLook.rig().cols
		sprite.vframes = HeroLook.rig().rows
		sprite.frame = HeroLook.rig().shown("sit", 0)["cell"]
		add_child(sprite)
		_layers[slot] = sprite


func apply_look(look: Dictionary, weapon_rank: int, armor_grade: int) -> void:
	var worn := HeroLook.sheets(look, armor_grade)
	var to := HeroLook.targets(look, Balance.grade_of(maxi(weapon_rank, 0)), armor_grade)
	for slot: String in _layers:
		var sprite: Sprite2D = _layers[slot]
		sprite.visible = worn[slot] != ""
		if sprite.visible:
			sprite.texture = load(HeroLook.rig().sheet(worn[slot]))
			sprite.material.set_shader_parameter("palette", HeroLook.palette_texture(worn[slot], to))


## The color of the light on him.
func light(color: Color) -> void:
	for sprite: Sprite2D in _layers.values():
		sprite.material.set_shader_parameter("light", color)


func _process(delta: float) -> void:
	_time += delta
	var out := 1.0 if fmod(_time, BREATH) > BREATH * 0.55 else 0.0
	for slot: String in BREATHING:
		_layers[slot].position.y = out
