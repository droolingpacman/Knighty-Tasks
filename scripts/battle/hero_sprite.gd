class_name HeroSprite
extends Node2D
## The hero, drawn as a stack of indexed-color sheets with the same frames (his cape, clothes, hair, headgear,
## slash arc and gloves: HeroLook.sheets) that a palette shader recolors, with the equipped weapon's own sheet
## (in full color) under the hand that grips it.
## HeroRig says which slots there are, which cells each animation shows and where the weapon goes.
## Call apply_look() when appearance or gear changes, play() to switch animation.

const SLASH_TIME := 0.12 ## How slowly a raised blow follows through, as a swing's wind-up.
const SHADER := preload("res://scripts/battle/palette_swap.gdshader")
const WEAPON_SHEET := "held/weapon_%d"
const WEAPON_SHADER := preload("res://scripts/battle/flash.gdshader")

var rig := HeroLook.rig()
var anim := "idle" ## What he's doing: "idle", "run", "attack", or a rarer one, such as "death".
var speed_scale := 1.0 ## Multiplies the animation fps.
var then_anim := "idle" ## What a one-shot animation (the attack) turns into when it ends.
var _time := 0.0
var _frame := 0
var _layers := {} ## Slot -> Sprite2D, all but the weapon's
var _past := {} ## Slot -> how far its sheet's cells reach past his on every side (a wide slash)
var _weapon: Sprite2D
var _held := 0.0 ## Seconds left of a pose held still (hold()): swings and steps wait for it.
var _lunging := false ## This attack is a thrust whatever he holds (thrust()).
var _blow := 0 ## Which blow of his combo this attack is (HeroRig.blow).
var _next := 0 ## Which one the next swing will be.
var _thrusts := false ## He thrusts with the weapon he holds.
var _empty := false ## Nothing in his hands (hide_weapon()).
var _stance := "" ## How he holds his weapon (HeroRig.stance).
var _posed := "" ## The animation of a held pose ("raise", "ram"), or "".
var _motes := WeaponMotes.new()
var _order := [] ## The slots bottom to top, as they lie now (HeroRig.order).


func _init() -> void:
	for slot: String in rig.slots:
		if slot == "weapon":
			_weapon = _add(WEAPON_SHADER, int(rig.weapon["cols"]), int(rig.weapon["rows"]))
		else:
			_layers[slot] = _add(SHADER, rig.cols, rig.rows)
			_past[slot] = Vector2.ZERO
	add_child(_motes)
	_order = rig.slots
	apply_look(HeroLook.default_look(), 0, -1)


func _add(shader: Shader, across: int, down: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	sprite.material = material
	sprite.centered = false
	sprite.hframes = across
	sprite.vframes = down
	add_child(sprite)
	return sprite


## The sheet of the weapon he holds, by its rank. With none equipped (-1) he keeps the first one.
func weapon_sheet(rank: int) -> Texture2D:
	return load(rig.sheet(WEAPON_SHEET % clampi(rank, 0, Balance.RANKS - 1)))


## Dresses the hero for a look, the equipped weapon's rank and the armor's grade (-1 = none), and hands him the weapon.
func apply_look(look: Dictionary, weapon_rank: int, armor_grade: int) -> void:
	var sheets := HeroLook.sheets(look, armor_grade)
	var to := HeroLook.targets(look, Balance.grade_of(maxi(weapon_rank, 0)), armor_grade)
	for slot: String in _layers:
		var sprite: Sprite2D = _layers[slot]
		sprite.visible = sheets[slot] != ""
		if sprite.visible:
			sprite.texture = load(rig.sheet(sheets[slot]))
			sprite.material.set_shader_parameter("palette", HeroLook.palette_texture(sheets[slot], to))
			_past[slot] = Vector2.ONE * (sprite.texture.get_width() / rig.cols - rig.frame) / 2
	_weapon.texture = weapon_sheet(weapon_rank)
	_thrusts = rig.stab_grips.has(str(weapon_rank))
	_stance = HeroRig.EMPTY_HANDS if _empty else rig.stance(weapon_rank)
	_frame = mini(_frame, rig.frames(_shown()) - 1) # The new stance may do this in fewer.
	_motes.set_weapon(weapon_rank)
	_apply_frame()


## Empties his hands: for the portrait, where a big weapon would stick into his face, and where he's put it down.
func hide_weapon() -> void:
	_empty = true
	_weapon.visible = false
	_motes.visible = false
	_stance = HeroRig.EMPTY_HANDS
	_apply_frame()


func play(new_anim: String, restart := false) -> void:
	if _held > 0.0 or (new_anim == anim and _posed == "" and not restart):
		return
	anim = new_anim
	_posed = ""
	_time = 0.0
	_frame = 0
	_apply_frame()


## Plays the next blow of his combo so that the frame it lands on shows `windup` seconds from now.
func swing(windup: float) -> void:
	if _held > 0.0:
		return
	_strike(windup, false, _next)
	_next += 1


## A thrust in place of the slash, with any weapon (the Lunge skill).
func thrust(windup: float) -> void:
	if _held <= 0.0:
		_strike(windup, true, 0)


func _strike(windup: float, lunging: bool, blow: int) -> void:
	_lunging = lunging
	_blow = blow
	play("attack", true)
	var shown := _shown()
	speed_scale = rig.hit_frame(shown) / (rig.fps(shown) * maxf(windup, 0.01))


## A short reaction, "hit" or "cast", unless he's in the middle of a blow. True if he shows it.
func react(what: String) -> bool:
	if _held > 0.0 or anim == "attack":
		return false
	speed_scale = 1.0
	play(what, true)
	return true


## Whether he's in the middle of something that plays to its end before he runs or stands again.
func busy() -> bool:
	return anim != "idle" and anim != "run" and not rig.anims.get(anim, {}).get("stay", false)


## Holds the full thrust, weapon straight out, for `seconds` (a spin).
func hold(seconds: float) -> void:
	_held = 0.0
	thrust(0.01)
	_frame = rig.hit_frame(_shown())
	_freeze("", seconds)


## Raises his weapon and holds it there for `seconds`, until bring_down().
func raise(seconds: float) -> void:
	_held = 0.0
	_strike(1.0, false, 0)
	_freeze("raise", seconds + 0.1) # the blow, which ends it, comes a little after a slow frame


## The raised weapon comes down: straight to the first blow of his combo, the one from above, as it lands now.
func bring_down() -> void:
	_held = 0.0
	_strike(SLASH_TIME, false, 0)
	_next = 1
	_frame = rig.hit_frame(_shown())
	_time = _frame
	_apply_frame()


## Holds a long stride, weapon low and shoulder first, for `seconds`.
func ram(seconds: float) -> void:
	_held = 0.0
	_lunging = false
	anim = "run"
	_freeze("ram", seconds)


## Stays in one pose for `seconds`: the animation `pose`, played once to its end, or "" for the frame he's in.
func _freeze(pose: String, seconds: float) -> void:
	_posed = pose
	if pose != "":
		_frame = 0
	_time = _frame
	speed_scale = 1.0
	_held = seconds
	_apply_frame()


## The rig's animation for what he's doing: an attack is a slash, a thrust or, with a pointed weapon, a stab. Each as he
## does it with what's in his hands.
func _shown() -> String:
	var what := _posed if _posed != "" else anim
	if what == "attack":
		what = rig.blow("stab" if _thrusts else "thrust" if _lunging else "attack", _blow)
	return rig.in_stance(what, _stance)


## Whether he fights with a big axe or hammer: its blows land hard.
func is_heavy() -> bool:
	return _stance == HeroRig.HEAVY


## How far through the current animation it is, 0 to 1.
func progress() -> float:
	return _time / float(rig.frames(_shown()))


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
	var shown := _shown()
	if _held > 0.0:
		_held -= delta
		if _posed != "":
			_time = minf(_time + delta * rig.fps(shown), rig.frames(shown) - 1)
			_show(int(_time))
		return
	_time += delta * rig.fps(shown) * speed_scale
	var count := rig.frames(shown)
	if int(_time) >= count:
		if rig.anims[shown].get("stay", false):
			_time = count - 1
		elif rig.anims[shown]["loop"]:
			_time = fmod(_time, count)
		else:
			speed_scale = 1.0
			play(then_anim)
			return
	_show(int(_time))


func _show(frame: int) -> void:
	if frame != _frame:
		_frame = frame
		_apply_frame()


func _apply_frame() -> void:
	var shown := _shown()
	var now := rig.shown(shown, _frame)
	_stack(rig.order(shown))
	for slot: String in _layers:
		_layers[slot].frame = now["arc"] if slot == "arc" else now["cell"]
		_layers[slot].position = Vector2(now["move"], 0.0) - _past[slot]
	_weapon.frame = now["held"]
	_weapon.position = Vector2(now["move"] - rig.margin(), -rig.margin()) + now["at"]
	_motes.follow(now, anim)


## Puts his layers in this order: a weapon over his shoulder lies behind his head.
func _stack(order: Array) -> void:
	if order == _order:
		return
	_order = order
	for i in order.size():
		move_child(_weapon if order[i] == "weapon" else _layers[order[i]], i)
