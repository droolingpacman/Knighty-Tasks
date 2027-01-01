class_name PromotionScreen
extends Control
## A promotion's own screen, over everything: the old crest goes, the new one makes its entrance, then the rank's name and
## what it gives. Everything on it follows from one clock (`_time`), so a tap can skip to the end. The next tap closes it.
##
## shortcut: only Cinderborn has one so far, a phoenix out of its own ash. The other ranks keep the line over the battle;
## a second kind of entrance should split what's drawn here by rank.

const RANK := 13 ## Cinderborn
const SHEET := preload("res://assets/sprites/icons/crests/rising/cinderborn.png") ## Its wings opening (tools/art/crests.py).
const LIGHT := Color("ff7a24")

const PX := 6 ## Canvas pixels per art pixel, for all of it.
const CREST := 56.0 ## Art pixels across.
const CENTER := 0.4 ## Where the crest stands, down the screen.

## The clock, in seconds. It starts below 0: the monster falls first.
const WAIT := 0.9
const BURN := 0.8 ## The old crest catches fire...
const BURNT := 1.7 ## ...and is gone.
const GATHER := 1.3 ## Embers draw together into a coal...
const IGNITE := 2.4 ## ...which goes up in a pillar of fire.
const RISE := 2.75 ## He comes up in it, a black shape with his wings folded...
const OPEN := 3.25 ## ...and throws them open...
const OPENED := 3.5 ## ...white with heat...
const COOLED := 4.1 ## ...and takes on his colors.
const TITLE := 3.8
const GAINS := 4.3
const DONE := 5.0
const FADE := 0.25

const EMBER: Array[Color] = [Color("fff6c8"), Color("ffd050"), Color("ff9a28"), Color("d8401a"), Color("5a2420")]
const ASH: Array[Color] = [Color("ff9a28"), Color("8a4a3a"), Color("5c4c50"), Color("3a3238")]
const MAX := 320

var _time := INF
var _rank := 0
var _stage := Control.new() ## What shakes.
var _dark := ColorRect.new()
var _light := ColorRect.new()
var _pillar := ColorRect.new()
var _old := TextureRect.new()
var _crest := Sprite2D.new()
var _behind := Node2D.new()
var _front := Node2D.new()
var _flash := ColorRect.new()
var _title := VBoxContainer.new()
var _gains := VBoxContainer.new()
var _tap: Label
var _motes := [] ## [position, velocity, pull, age, life, colors, star, behind, flame]. In art pixels from the crest's middle.
var _edge := PackedVector2Array() ## The crest's upper edges, where it burns.
var _due := 0.0
var _closing: Tween


static func has(rank: int) -> bool:
	return rank == RANK


func _init() -> void:
	name = "PromotionScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)
	_dark.color = Color("07050a")
	_flash.color = Color("ffe6b0")
	for c: Control in [_dark, _stage, _flash]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	add_child(_stage)
	_light.material = _shader("light")
	_light.material.set_shader_parameter("light", LIGHT)
	_pillar.material = _shader("pillar")
	_old.material = _shader("burn")
	_old.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_old.size = Vector2.ONE * CREST
	_old.scale = Vector2.ONE * PX
	_crest.texture = SHEET
	_crest.hframes = SHEET.get_width() / int(CREST)
	_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crest.scale = Vector2.ONE * PX
	_crest.material = ShaderMaterial.new()
	_crest.material.shader = preload("res://scripts/ui/promotion_heat.gdshader")
	for layer: Node2D in [_behind, _front]:
		layer.scale = Vector2.ONE * PX
		layer.draw.connect(_draw_motes.bind(layer))
	for n: CanvasItem in [_light, _old, _pillar, _behind, _crest, _front]:
		_stage.add_child(n)
	add_child(_title)
	add_child(_gains)
	_tap = UITheme.outlined_label("Tap to continue", 24, UITheme.DIM)
	_tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tap)
	add_child(_flash)
	for n in find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_find_edge()


static func _shader(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ui/promotion_%s.gdshader" % kind)
	return m


func _find_edge() -> void:
	var img := SHEET.get_image()
	var left := img.get_width() - int(CREST)
	for y in range(1, int(CREST)):
		for x in int(CREST):
			if img.get_pixel(left + x, y).a > 0.95 and img.get_pixel(left + x, y - 1).a < 0.95:
				_edge.append(Vector2(x, y) - Vector2.ONE * CREST / 2.0)


func play(rank: int) -> void:
	if _closing:
		_closing.kill()
	_rank = rank
	_time = -WAIT
	_motes.clear()
	_due = 0.0
	modulate.a = 1.0
	visible = false
	_old.texture = Promotion.crest(rank - 1)
	for box: VBoxContainer in [_title, _gains]:
		for c in box.get_children():
			c.free()
	_line(_title, "Congratulations!", 30, UITheme.GOLD)
	_line(_title, Promotion.name_of(rank), 64, Color("ffb04a"))
	_line(_gains, "×%s ATK and HP" % PromotionPanel._mult_text(Promotion.rank_multiplier(rank)), 34, UITheme.GOOD)
	_line(_gains, "×%s in all, for good" % PromotionPanel._mult_text(Promotion.multiplier(rank)), 24, UITheme.TEXT)
	if Promotion.RANKS[rank][2] != "":
		_line(_gains, Promotion.RANKS[rank][2], 28, UITheme.CYAN)
	set_process(true)


func _line(box: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var l := UITheme.outlined_label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)


## A tap or Android's back: first to the end, then away.
func next() -> void:
	if _time < DONE:
		_motes.clear()
		if _time < OPENED:
			Sound.play("promoted")
			_burst()
		_time = DONE
	elif not (_closing and _closing.is_running()):
		_closing = create_tween()
		_closing.tween_property(self, "modulate:a", 0.0, FADE)
		_closing.tween_callback(close)


func close() -> void:
	visible = false
	set_process(false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		next()


func _process(delta: float) -> void:
	var before := _time
	_time += delta
	visible = _time >= 0.0
	if not visible:
		return
	var passed := func(at: float) -> bool: return before < at and _time >= at
	if passed.call(BURN):
		Sound.play("skill_cinder_step")
	if passed.call(IGNITE):
		Sound.play("skill_ember_wave")
	if passed.call(OPENED):
		Sound.play("promoted")
		_burst()
	_spawn(delta)
	_move_motes(delta)
	_show()


## 0 to 1 as the clock goes from `from` to `to`.
func _part(from: float, to: float) -> float:
	return clampf((_time - from) / (to - from), 0.0, 1.0)


func _show() -> void:
	var middle := (Vector2(size.x / 2.0, size.y * CENTER) / PX).round() * PX
	_dark.modulate.a = ease(_part(0.0, 0.4), 0.5) * 0.94
	var shake := (1.0 - _part(IGNITE, IGNITE + 0.5)) * 1.9 if _time >= IGNITE else 0.0
	_stage.position = (Vector2(randf_range(-shake, shake), randf_range(-shake, shake))).round() * PX

	_old.visible = _time < BURNT
	_old.position = middle - _old.size * PX / 2.0
	_old.modulate.a = _part(0.1, 0.4)
	_old.material.set_shader_parameter("burnt", _part(BURN, BURNT))

	var side := minf(size.x, 720.0)
	_light.size = Vector2.ONE * side
	_light.position = middle - _light.size / 2.0
	var breath := 0.85 + 0.15 * sin(_time * 2.2)
	var coal := _part(GATHER, IGNITE) * 0.45 if _time < IGNITE else 0.0
	_light.material.set_shader_parameter("size", _light.size)
	_light.material.set_shader_parameter("power", coal + _part(IGNITE, OPENED) * breath)
	_light.material.set_shader_parameter("turn", _time * 0.14)

	_pillar.visible = _time >= IGNITE and _time < COOLED
	_pillar.size = Vector2(floorf(minf(size.x, 720.0) / PX) * PX, ceilf(size.y / PX) * PX)
	_pillar.position = Vector2(middle.x - _pillar.size.x / 2.0, 0)
	_pillar.material.set_shader_parameter("size", _pillar.size)
	_pillar.material.set_shader_parameter("clock", _time)
	_pillar.material.set_shader_parameter("height", ease(_part(IGNITE, IGNITE + 0.22), 0.5) * 1.5)
	_pillar.material.set_shader_parameter("width", lerpf(7.0, 30.0, ease(_part(IGNITE, IGNITE + 0.35), 0.4)) * (1.0 - ease(_part(OPEN, OPENED + 0.2), 2.0)))
	_flash.color.a = (1.0 - _part(IGNITE, IGNITE + 0.3)) * 0.55 if _time >= IGNITE else 0.0

	_crest.visible = _time >= RISE
	_crest.position = middle + Vector2(0, roundf((1.0 - ease(_part(RISE, OPEN), 0.4)) * 26.0) * PX)
	_crest.frame = _wings()
	_crest.material.set_shader_parameter("heat", 1.0 - _part(OPENED, COOLED))
	_crest.material.set_shader_parameter("dark", 1.0 - _part(OPEN, OPEN + 0.07))

	for layer: Node2D in [_behind, _front]:
		layer.position = middle
		layer.queue_redraw()

	_place(_title, 150.0 / 1280.0 * size.y, _part(TITLE, TITLE + 0.25))
	_place(_gains, middle.y + CREST * PX / 2.0 + 48.0, _part(GAINS, GAINS + 0.25))
	_place(_tap, size.y * 0.88, _part(DONE - 0.3, DONE) * (0.7 + 0.3 * sin(_time * 3.0)))


## A line of text across the screen, dropping the last of the way into place as it appears.
func _place(c: Control, y: float, shown: float) -> void:
	c.modulate.a = shown
	c.size.x = size.x
	c.position = Vector2(0, roundf(y - (1.0 - minf(shown * 2.0, 1.0)) * 18.0))


## The frame of his wings: opening, then a slow beat.
func _wings() -> int:
	var last := _crest.hframes - 1
	if _time < OPENED:
		return roundi(_part(OPEN, OPENED) * last)
	return last - roundi((0.5 - 0.5 * cos(maxf(_time - COOLED, 0.0) * 2.2)) * 2.0)


# --- Embers and ash -----------------------------------------------------------------------------------------------------


func _mote(at: Vector2, velocity: Vector2, pull: Vector2, life: float, colors: Array[Color], star := false, behind := false, flame := false) -> void:
	if _motes.size() < MAX:
		_motes.append([at, velocity, pull, 0.0, life, colors, star, behind, flame])


func _spawn(delta: float) -> void:
	_due = minf(_due + delta * 120.0, 20.0) # chances, 120 a second
	while _due >= 1.0:
		_due -= 1.0
		if _time > BURN and _time < BURNT: # ash off the line where the old crest burns
			var y := CREST * (0.5 - _part(BURN, BURNT) * 1.05)
			_mote(Vector2(randf_range(-18, 18), maxf(y, -24.0)), Vector2(randf_range(-5, 5), randf_range(-14, -2)), Vector2(0, 30), randf_range(0.6, 1.1), ASH)
		if _time > GATHER and _time < IGNITE - 0.35: # embers fall into the coal
			var from := Vector2.from_angle(randf() * TAU) * randf_range(36, 64)
			var life := randf_range(0.5, 0.75)
			_mote(from, from.orthogonal() * 0.9, from * -2.0 / (life * life) - from.orthogonal() * 1.8 / life, life, EMBER.slice(0, 4))
		if _time > IGNITE and _time < OPENED: # sparks out of the pillar
			_mote(Vector2(randf_range(-22, 22), randf_range(-40, 70)), Vector2(randf_range(-26, 26), randf_range(-90, -40)), Vector2.ZERO, randf_range(0.4, 0.8), EMBER, randf() < 0.2)
		if _time > OPENED:
			if randf() < 0.9: # his feathers burn
				_mote(_edge[randi() % _edge.size()] + Vector2(0, 1), Vector2(randf_range(-2, 2), randf_range(-13, -7)), Vector2(0, -8), randf_range(0.4, 0.85), EMBER, false, true, true)
			if randf() < 0.14: # embers leave him
				_mote(_edge[randi() % _edge.size()], Vector2(randf_range(-9, 9), randf_range(-16, -6)), Vector2(0, -5), randf_range(1.0, 2.0), EMBER, randf() < 0.3)
			if randf() < 0.07: # and more rise from below
				_mote(Vector2(randf_range(-56, 56), 110), Vector2(randf_range(-4, 4), randf_range(-34, -18)), Vector2.ZERO, randf_range(2.5, 4.5), EMBER.slice(1), false, true)


## His wings thrown open: a ring of embers.
func _burst() -> void:
	for i in 110:
		_mote(Vector2.from_angle(randf() * TAU) * 10.0, Vector2.from_angle(randf() * TAU) * randf_range(18, 95), Vector2(0, 22), randf_range(0.6, 1.5), EMBER, randf() < 0.35)


func _move_motes(delta: float) -> void:
	for m in _motes:
		m[3] += delta
		m[1] += m[2] * delta
		m[0] += m[1] * delta
	_motes = _motes.filter(func(m): return m[3] < m[4])


func _draw_motes(layer: Node2D) -> void:
	for m in _motes:
		if m[7] != (layer == _behind):
			continue
		var age: float = m[3] / m[4]
		var color: Color = m[5][mini(int(age * m[5].size()), m[5].size() - 1)]
		var at := (m[0] as Vector2).floor()
		layer.draw_rect(Rect2(at, Vector2.ONE * (2 if m[8] and age < 0.55 else 1)), color) # a flame thins to a spark
		if m[6] and age > 0.1 and age < 0.6: # a star opens and closes
			layer.draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), color)
			layer.draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), color)
	if layer == _front:
		_draw_coal()
		_draw_ring()


## The coal the embers feed: a diamond that grows, its heart hotter.
func _draw_coal() -> void:
	if _time < GATHER + 0.3 or _time >= RISE:
		return
	var r := 1.0 + _part(GATHER + 0.3, IGNITE) * 6.0 + (1.0 if fmod(_time, 0.16) < 0.08 else 0.0)
	for k in 4:
		var w := roundi(r - k * 1.7)
		for y in range(-w, w + 1):
			_front.draw_rect(Rect2(-(w - absi(y)), y, (w - absi(y)) * 2 + 1, 1), EMBER[3 - k])


## The blow of his wings, as a ring a pixel wide going out.
func _draw_ring() -> void:
	var part := _part(OPENED, OPENED + 0.45)
	if part <= 0.0 or part >= 1.0:
		return
	var r := 12.0 + ease(part, 0.5) * 62.0
	var color := EMBER[mini(int(part * 4.0), 3)]
	for i in int(r * 7.0):
		_front.draw_rect(Rect2((Vector2.from_angle(i / (r * 7.0) * TAU) * r).floor(), Vector2.ONE), color)
