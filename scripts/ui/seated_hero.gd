class_name SeatedHero
extends Node2D
## The knight sitting by the camp's fire, in whatever he wears; his head rises and falls as he breathes. A rig with an
## animation "sit" has every sheet drawn for it. The old one has one still frame of clothes and cape (tools/art/sit.py)
## under the first frame of his usual head and headgear.

const HEAD := Vector2(-1, -2) ## The old rig: from the head's place in its own sheet to where it is as he sits (sit.py).
const LAYERS := ["cape", "body", "head", "gear"] ## The slots the old rig shows...
const DRAWN := ["cape", "body"] ## ...and those with a sheet for sitting; the others are his usual ones...
const BREATHING := ["head", "face", "hair", "gear"]
const BREATH := 3.2 ## Seconds.

var _rig := ""
var _layers := {}
var _time := 0.0


static func slots() -> Array:
	var rig := HeroLook.rig()
	return rig.slots.filter(func(s): return s != "weapon" and s != "arc") if rig.has("sit") else LAYERS


## The sheets he wears as he sits. "" for none.
static func sheets(look: Dictionary, armor_grade: int) -> Dictionary:
	var usual := HeroLook.sheets(look, armor_grade)
	var out := {}
	for layer: String in slots():
		var sheet: String = usual[layer]
		var seated := sheet != "" and not HeroLook.rig().has("sit") \
			and (layer in DRAWN or HeroLook.rig().has_sheet("sit", sheet)) # ...but a mantle's front
		out[layer] = ("sit/" if seated else "") + sheet
	return out


func apply_look(look: Dictionary, weapon_rank: int, armor_grade: int) -> void:
	var rig := HeroLook.rig()
	if _rig != rig.name:
		_stack(rig)
	var worn := sheets(look, armor_grade)
	var to := HeroLook.targets(look, Balance.grade_of(maxi(weapon_rank, 0)), armor_grade)
	for layer: String in _layers:
		var sprite: Sprite2D = _layers[layer]
		sprite.visible = worn[layer] != ""
		if not sprite.visible:
			continue
		var still: bool = worn[layer].begins_with("sit/")
		sprite.texture = load(rig.sheet(worn[layer]))
		sprite.frame = 0
		sprite.hframes = 1 if still else rig.cols
		sprite.vframes = 1 if still else rig.rows
		sprite.frame = rig.shown("sit", 0)["cell"] if rig.has("sit") else 0
		sprite.set_meta("rest", HEAD if not still and not rig.has("sit") else Vector2.ZERO)
		sprite.position = sprite.get_meta("rest")
		sprite.material.set_shader_parameter("palette", HeroLook.palette_texture(worn[layer], to))


func _stack(rig: HeroRig) -> void:
	_rig = rig.name
	for sprite: Sprite2D in _layers.values():
		sprite.free()
	_layers = {}
	for layer: String in slots():
		var sprite := Sprite2D.new()
		var material := ShaderMaterial.new()
		material.shader = HeroSprite.SHADER
		sprite.material = material
		sprite.centered = false
		add_child(sprite)
		_layers[layer] = sprite


## The color of the light on him.
func light(color: Color) -> void:
	for sprite: Sprite2D in _layers.values():
		sprite.material.set_shader_parameter("light", color)


func _process(delta: float) -> void:
	_time += delta
	var out := 1.0 if fmod(_time, BREATH) > BREATH * 0.55 else 0.0
	for layer: String in _layers:
		if layer in BREATHING:
			_layers[layer].position.y = _layers[layer].get_meta("rest", Vector2.ZERO).y + out
