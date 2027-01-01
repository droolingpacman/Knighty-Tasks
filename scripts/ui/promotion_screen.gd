class_name PromotionScreen
extends Control
## A promotion's own screen, over everything: the old crest burns away, the new one makes its entrance, then the rank's name and
## what it gives. Everything on it follows from one clock (`_time`), so a tap can skip to the end. The next tap closes it.
## What each rank's entrance is made of is in PromotionEntrances; this plays it.

const PX := 6 ## Canvas pixels per art pixel, for all of it.
const CREST := 56.0 ## Art pixels across.
const CENTER := 0.4 ## Where the crest stands, down the screen.

## The clock, in seconds. It starts below 0: the monster falls first.
const WAIT := 0.9
const BURN := 0.8 ## The old crest catches fire...
const BURNT := 1.7 ## ...and is gone.
## After the entrance's `peak`:
const TITLE := 0.3
const GAINS := 0.8
const DONE := 1.5
const FADE := 0.25
const FIRST_TAP := 0.5 ## It opens by itself, so a tap sooner than this was meant for what's under it.
const MAX := 360 ## Particles at once.

## Particles, as frames of pixels: "#" in the color of its age, "+" in its brightest. Every other kind is a pixel.
const SHAPES := {
	"feather": [["...+", ".+#.", "##..", "#..."], ["+...", ".#+.", "..##", "...#"]],
	"leaf": [[".#+", "##."], ["#+.", ".##"]],
	"coin": [[".##.", "#++#", "#+##", ".##."], [".#.", "#+#", "#+#", ".#."], [".#.", ".+.", ".#.", ".#."], [".#.", "#+#", "#+#", ".#."]],
	"cloth": [["##.", ".##"], [".##", "##."]],
	"gust": [["+####"]],
	"rain": [["#", "#", "#", "#"]],
	"shard": [["+.", "##"], ["#+", ".#"]],
	"rune": [["#.#", ".#.", "#.."], ["##.", "..#", "##."], ["#..", "##.", "#.#"], [".#.", "#.#", ".#."]],
	"wisp": [[".#.", "+++", "+++", ".#.", "..#"], [".#.", "+++", "+++", ".#.", "#.."]],
	"eye": [["#######"], [".#####.", "#..+..#", ".#####."], ["..###..", ".#...#.", "#..+..#", ".#...#.", "..###.."], [".#####.", "#..+..#", ".#####."], ["#######"]],
}
const TURNS := ["feather", "leaf", "coin", "cloth", "shard", "wisp"] ## These go through their frames over and over.


class Mote:
	var at: Vector2 ## In art pixels from the crest's middle.
	var velocity: Vector2
	var pull: Vector2
	var age := 0.0
	var life: float
	var tones: Array[Color]
	var shape: String
	var star: bool
	var sway: float
	var phase := randf() * TAU
	var orbit := 0.0 ## Its distance, for one that goes round.
	var behind: bool


var _time := INF
var _show := {} ## One of PromotionEntrances.ALL.
var _peak := 0.0
var _tones: Array[Color] = []
var _parts := [] ## [sprite, its entry in _show["parts"], -1, 0 or 1: the half it is]; the halo's entry is empty.
var _columns := 1 ## Frames in the crest's sheet.
var _stage := Control.new() ## What shakes.
var _dark := ColorRect.new()
var _light := ColorRect.new()
var _shaft := ColorRect.new()
var _fire := ColorRect.new()
var _old := TextureRect.new()
var _crest := Node2D.new() ## Holds the parts.
var _behind := Node2D.new()
var _front := Node2D.new()
var _flash := ColorRect.new()
var _title := VBoxContainer.new()
var _gains := VBoxContainer.new()
var _tap: Label
var _motes: Array[Mote] = []
var _edge := PackedVector2Array() ## The crest's upper edges.
var _due := [] ## Particles owed, one for each of _show["motes"].
var _ash := 0.0
var _shake := 0.0
var _arc := [] ## The lightning playing over it now, as in "bolts".
var _closing: Tween


func _init() -> void:
	name = "PromotionScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_dark.color = Color("07050a")
	for c: Control in [_dark, _stage, _flash]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	add_child(_stage)
	_light.material = _shader("light")
	_shaft.material = _shader("shaft")
	_fire.material = _shader("pillar")
	_old.material = _shader("burn")
	_old.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_old.size = Vector2.ONE * CREST
	_old.scale = Vector2.ONE * PX
	_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n: Node2D in [_behind, _crest, _front]:
		n.scale = Vector2.ONE * PX
	_behind.draw.connect(_draw_behind)
	_front.draw.connect(_draw_front)
	for n: CanvasItem in [_light, _shaft, _old, _fire, _behind, _crest, _front]:
		_stage.add_child(n)
	add_child(_title)
	add_child(_gains)
	_tap = UITheme.outlined_label("Tap to continue", 24, UITheme.DIM)
	_tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tap)
	add_child(_flash)
	for n in find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(false) # not in _init: Godot turns it on as the node enters the tree


static func _shader(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ui/promotion_%s.gdshader" % kind)
	return m


static func _colors(hexes: Array) -> Array[Color]:
	var out: Array[Color] = []
	out.assign(hexes.map(func(h): return Color(h)))
	return out


func play(rank: int) -> void:
	if _closing:
		_closing.kill()
	_show = PromotionEntrances.ALL[rank]
	_peak = _show["peak"]
	_tones = _colors(_show["tones"])
	_time = -WAIT
	_motes.clear()
	_due = []
	for m in _show["motes"]:
		_due.append(0.0)
	_ash = 0.0
	_shake = 0.0
	_arc = []
	modulate.a = 1.0
	visible = false
	_build_crest(rank)
	_old.texture = Promotion.crest(rank - 1)
	_old.material.set_shader_parameter("way", _show.get("burn", 0))
	for m: ShaderMaterial in [_old.material, _fire.material]:
		m.set_shader_parameter("tones", PackedColorArray(_tones))
	for m: ShaderMaterial in [_light.material, _shaft.material]:
		m.set_shader_parameter("light", Color(_show["light"]))
	_light.material.set_shader_parameter("blades", _show["rays"])
	_flash.color = _tones[0]
	for box: VBoxContainer in [_title, _gains]:
		for c in box.get_children():
			c.free()
	_line(_title, "Congratulations!", 30, UITheme.GOLD)
	_line(_title, Promotion.name_of(rank), 64, Color(_show["title"]))
	_line(_gains, "×%s ATK and HP" % PromotionPanel._mult_text(Promotion.rank_multiplier(rank)), 34, UITheme.GOOD)
	_line(_gains, "×%s in all, for good" % PromotionPanel._mult_text(Promotion.multiplier(rank)), 24, UITheme.TEXT)
	if Promotion.RANKS[rank][2] != "":
		_line(_gains, Promotion.RANKS[rank][2], 28, UITheme.CYAN)
	set_process(true)


## The crest's parts, back to front, each a sprite (or two, for its halves).
func _build_crest(rank: int) -> void:
	for p in _parts:
		p[0].free()
	_parts = []
	var sheet: Texture2D = load("res://assets/sprites/icons/crests/parts/%s.png" % Promotion.name_of(rank).to_lower())
	_columns = sheet.get_width() / int(CREST)
	var entries: Array = [{"row": 0}] + _show["parts"]
	entries.sort_custom(func(a, b): return a["row"] < b["row"])
	for entry: Dictionary in entries:
		for side: int in ([-1, 1] if entry.get("split", false) else [0]):
			var s := Sprite2D.new()
			s.texture = sheet
			s.hframes = _columns
			s.vframes = sheet.get_height() / int(CREST)
			s.material = _shader("part")
			s.material.set_shader_parameter("tones", PackedColorArray(_tones))
			s.material.set_shader_parameter("grid", Vector2(s.hframes, s.vframes))
			s.material.set_shader_parameter("sweep", ["down", "round", "out"].find(entry.get("sweep", "down")))
			s.material.set_shader_parameter("side", side)
			_crest.add_child(s)
			_parts.append([s, entry, side])
	_edge.clear()
	var img := Promotion.crest(rank).get_image()
	for y in range(1, int(CREST)):
		for x in int(CREST):
			if img.get_pixel(x, y).a > 0.95 and img.get_pixel(x, y - 1).a < 0.95:
				_edge.append(Vector2(x, y) - Vector2.ONE * CREST / 2.0)


func _line(box: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var l := UITheme.outlined_label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)


## A tap or Android's back: first to the end, then away.
func next() -> void:
	if _time < FIRST_TAP:
		return
	if _time < _peak + DONE:
		if _time < _peak:
			_motes.clear()
			_land()
		_time = _peak + DONE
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
	if _time < 0.0 and not get_viewport().get_embedded_subwindows().is_empty():
		return # an open pop-up would cover it
	var before := _time
	_time += delta
	visible = _time >= 0.0
	if not visible:
		return
	var passed := func(at: float) -> bool: return before < at and _time >= at
	if passed.call(BURN):
		Sound.play("skill_cinder_step")
	_shake = maxf(_shake - delta * 3.8, 0.0)
	for h in _show["hits"]:
		if passed.call(h[0]):
			_shake = maxf(_shake, h[3])
			Sound.play(h[4])
			for i in h[2]:
				_sparks(h[1], 62.0)
	if passed.call(_peak):
		_land()
	_spawn(delta)
	_move_motes(delta)
	_lay_out()


## Everything is in place: the fanfare and a burst of its particles.
func _land() -> void:
	Sound.play("promoted")
	var shapes: Array = _show["burst"][1]
	for i in _show["burst"][0]:
		_sparks(Vector2.from_angle(randf() * TAU) * 10.0, 95.0, shapes[i % shapes.size()])


func _sparks(at: Vector2, speed: float, shape := "dot") -> void:
	var m := _mote(at, Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * speed, [0.5, 1.4], _tones)
	m.pull = Vector2(0, 22)
	m.shape = shape
	m.star = shape == "dot" and randf() < 0.35


## 0 to 1 as the clock goes from `from` to `to`.
func _part(from: float, to: float) -> float:
	return clampf((_time - from) / (to - from), 0.0, 1.0) if to > from else float(_time >= from)


func _lay_out() -> void:
	var middle := (Vector2(size.x / 2.0, size.y * CENTER) / PX).round() * PX
	_dark.modulate.a = ease(_part(0.0, 0.4), 0.5) * 0.94
	_stage.position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round() * PX

	_old.visible = _time < BURNT
	_old.position = middle - _old.size * PX / 2.0
	_old.modulate.a = _part(0.1, 0.4)
	_old.material.set_shader_parameter("burnt", _part(BURN, BURNT))

	for p in _parts:
		_lay_part(p[0], p[1], p[2])
	for layer: Node2D in [_behind, _crest, _front]:
		layer.position = middle
	_behind.queue_redraw()
	_front.queue_redraw()

	var breath := 0.85 + 0.15 * sin(_time * 2.2)
	_light.size = Vector2.ONE * minf(size.x, 720.0)
	_light.position = middle - _light.size / 2.0 + (_part_offset(_entry(_show["light_row"])) * PX if _show.has("light_row") else Vector2.ZERO)
	_light.material.set_shader_parameter("size", _light.size)
	_light.material.set_shader_parameter("power", _show["glow"] * (_part(BURNT, _peak) * 0.45 + _part(_peak - 0.25, _peak) * 0.55) * breath)
	_light.material.set_shader_parameter("turn", _time * 0.14)

	var tall := Vector2(floorf(minf(size.x, 720.0) / PX) * PX, ceilf(size.y / PX) * PX)
	_shaft.visible = _show.has("shaft")
	if _shaft.visible:
		var s: Array = _show["shaft"]
		_shaft.size = Vector2(tall.x, middle.y + CREST * PX * 0.6)
		_shaft.position = Vector2(middle.x - tall.x / 2.0, 0)
		_shaft.material.set_shader_parameter("size", _shaft.size)
		_shaft.material.set_shader_parameter("width", s[2] * ease(_part(s[0], s[0] + 0.35), 0.4))
		_shaft.material.set_shader_parameter("power", _part(s[0], s[0] + 0.2) * (1.0 - 0.7 * _part(s[1] - 0.8, s[1])))
	_fire.visible = _show.has("fire") and _time >= _show["fire"][0] and _time < _show["fire"][1]
	if _fire.visible:
		var f: Array = _show["fire"]
		_fire.size = tall
		_fire.position = Vector2(middle.x - tall.x / 2.0, 0)
		_fire.material.set_shader_parameter("size", tall)
		_fire.material.set_shader_parameter("clock", _time)
		_fire.material.set_shader_parameter("height", ease(_part(f[0], f[0] + 0.22), 0.5) * 1.5)
		_fire.material.set_shader_parameter("width", lerpf(7.0, f[2], ease(_part(f[0], f[0] + 0.35), 0.4)) * (1.0 - ease(_part(f[1] - 0.45, f[1]), 2.0)))
	_flash.color.a = 0.0
	for f in _show.get("flashes", []):
		if _time >= f[0]:
			_flash.color.a = maxf(_flash.color.a, (1.0 - _part(f[0], f[0] + 0.3)) * f[1])

	_place(_title, 150.0 / 1280.0 * size.y, _part(_peak + TITLE, _peak + TITLE + 0.25))
	_place(_gains, middle.y + CREST * PX / 2.0 + 48.0, _part(_peak + GAINS, _peak + GAINS + 0.25))
	_place(_tap, size.y * 0.88, _part(_peak + DONE - 0.3, _peak + DONE) * (0.7 + 0.3 * sin(_time * 3.0)))


func _entry(row: int) -> Dictionary:
	return _show["parts"].filter(func(p): return p["row"] == row)[0]


## The entrances are laid out for a screen of 720x1280: on a taller one, what starts near or past its top or bottom starts as much farther out.
func _from_afar(at: Vector2) -> Vector2:
	if absf(at.y) < 80.0:
		return at
	var reach := size.y * (CENTER if at.y < 0.0 else 1.0 - CENTER) / PX
	var usual := 1280.0 * (CENTER if at.y < 0.0 else 1.0 - CENTER) / PX
	return at * (1.0 + maxf(reach - usual, 0.0) / absf(at.y))


## Where a part is on its way, from its place.
func _part_offset(entry: Dictionary) -> Vector2:
	var k := _part(entry["at"], entry["at"] + entry["secs"])
	return _from_afar(entry.get("from", Vector2.ZERO)) * (1.0 - (k * k if entry.get("slam", false) else ease(k, 0.4)))


func _lay_part(sprite: Sprite2D, entry: Dictionary, side: int) -> void:
	sprite.frame_coords = Vector2i(_frame(), entry["row"])
	if entry["row"] == 0: # the halo
		sprite.modulate.a = _part(_show.get("halo", _peak), _show.get("halo", _peak) + 0.1)
		return
	sprite.visible = _time >= entry["at"]
	var at := _part_offset(entry)
	var landed: float = entry["at"] + entry["secs"]
	var idle: String = entry.get("idle", "")
	if idle == "out" and _time > _peak:
		at += (entry["from"] as Vector2).normalized() * (0.5 - 0.5 * cos((_time - _peak) * 2.4)) * 2.0 * (1.0 if entry.get("slam", false) else -1.0)
	sprite.position = (at * Vector2(-side if side > 0 else 1, 1)).round()
	var lit: float = entry.get("lit", _peak if entry.get("dark", false) else landed) # when it takes on its colors
	var glow: float = entry.get("glow", 0.35)
	var heat: float = 1.0 - _part(lit, lit + glow) if _time >= lit and glow > 0.0 else entry.get("hot", 0.0)
	if idle == "flicker":
		heat = maxf(heat, 0.25 + 0.2 * sin(_time * 7.0 + entry["row"]) * sin(_time * 3.1))
	var m: ShaderMaterial = sprite.material
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("dark", 1.0 - _part(lit, lit + 0.07) if entry.get("dark", false) else 0.0)
	m.set_shader_parameter("shown", _part(entry["at"], landed) if entry.has("sweep") else 1.0)


## The crest's frame: closed, opening, then the beat of its wings or what its eye does.
func _frame() -> int:
	var last := _columns - 1
	if last == 0:
		return 0
	var k := _part(_show["open"][0], _show["open"][1])
	if _show["beat"] == "wings":
		if k < 1.0:
			return roundi(k * last)
		return last - roundi((0.5 - 0.5 * cos(maxf(_time - _peak - 0.6, 0.0) * 2.2)) * 2.0)
	# The eye's frames: four as its lids open, a look to each side, wide open, and the crest's own.
	if k < 1.0:
		return mini(int(k * 4.0), 3)
	var since := _time - _peak
	if since < 0.35:
		return 6
	var beat := fmod(since, 4.6)
	for look in [[1.3, 1.9, 4], [1.95, 2.6, 5], [3.3, 3.36, 2], [3.36, 3.44, 0], [3.44, 3.5, 2]]: # left, right, a blink
		if beat >= look[0] and beat < look[1]:
			return look[2]
	return last


## A line of text across the screen, dropping the last of the way into place as it appears.
func _place(c: Control, y: float, shown: float) -> void:
	c.modulate.a = shown
	c.size.x = size.x
	c.position = Vector2(0, roundf(y - (1.0 - minf(shown * 2.0, 1.0)) * 18.0))


# --- Particles ----------------------------------------------------------------------------------------------------------


## A new particle. Past MAX it's made but never shown.
func _mote(at: Vector2, velocity: Vector2, life: Array, tones: Array[Color]) -> Mote:
	var m := Mote.new()
	m.at = at
	m.velocity = velocity
	m.life = randf_range(life[0], life[1])
	m.tones = tones
	if _motes.size() < MAX:
		_motes.append(m)
	return m


func _spawn(delta: float) -> void:
	if _time > BURN and _time < BURNT: # ash off the line where the old crest burns
		_ash += delta * 110.0
		while _ash >= 1.0:
			_ash -= 1.0
			_mote(_burning(), Vector2(randf_range(-5, 5), randf_range(-14, -2)), [0.6, 1.1], [_tones[2], _tones[3], Color("5c4c50"), Color("3a3238")]).pull = Vector2(0, 30)
	for i in _due.size():
		var e: Dictionary = _show["motes"][i]
		if _time < e["when"][0] or _time > e["when"][1]:
			continue
		_due[i] = minf(_due[i] + delta * e["rate"], 20.0)
		while _due[i] >= 1.0:
			_due[i] -= 1.0
			_emit(e)
	if _show.has("arcs") and _time > _peak + 0.3 and randf() < delta * _show["arcs"]:
		_arc = [_time, _edge[randi() % _edge.size()], _edge[randi() % _edge.size()], 0.16]


## A place on the line where the old crest burns.
func _burning() -> Vector2:
	var k := _part(BURN, BURNT) * 1.05
	match _show.get("burn", 0):
		1: return Vector2(randf_range(-18, 18), minf(CREST * (k - 0.5), 24.0))
		2: return Vector2.from_angle(randf() * TAU) * minf(k * 32.0, 24.0)
		3: return Vector2((1.0 - minf(k, 1.0)) * 24.0 * (1 if randf() < 0.5 else -1), randf_range(-22, 22))
	return Vector2(randf_range(-18, 18), maxf(CREST * (0.5 - k), -24.0))


func _emit(e: Dictionary) -> void:
	var box: Vector2 = e.get("box", Vector2.ZERO)
	var spread: Vector2 = e.get("spread", Vector2.ZERO)
	var at: Vector2 = e.get("at", Vector2.ZERO)
	var velocity: Vector2 = e.get("vel", Vector2.ZERO) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * spread
	var tones: Array[Color] = _colors(e["tones"]) if e.has("tones") else _tones
	match e["from"]:
		"box":
			at.y = _from_afar(at).y
			at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * box
		"edge":
			at = _edge[randi() % _edge.size()] + Vector2(0, 1)
		"part":
			at = _part_offset(_entry(e["row"])) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * box
		"round":
			at += Vector2.UP.rotated(_part(e["when"][0], e["when"][1]) * TAU) * box.x
	var m := _mote(at, velocity, e["life"], tones)
	if absf(at.y) > 80.0:
		m.life *= maxf(size.y / 1280.0, 1.0) # a longer way to go
	m.pull = e.get("pull", Vector2.ZERO)
	if e["from"] == "ring": # so that it's in the middle as its life ends
		var from := Vector2.from_angle(randf() * TAU) * randf_range(box.x, box.y)
		var turn: Vector2 = from.orthogonal() * e.get("swirl", 0.9)
		m.at = from
		m.velocity = turn
		m.pull = from * -2.0 / (m.life * m.life) - turn * 2.0 / m.life
	elif e["from"] == "orbit":
		m.orbit = randf_range(box.x, box.y)
	m.shape = e.get("shape", "dot")
	m.star = randf() < e.get("star", 0.0)
	m.sway = e.get("sway", 0.0)
	m.behind = e.get("behind", false)


func _move_motes(delta: float) -> void:
	for m in _motes:
		m.age += delta
		m.velocity += m.pull * delta
		m.at += m.velocity * delta
		if m.orbit > 0.0:
			m.at = Vector2.from_angle(m.phase + m.age * 1.4) * m.orbit
	_motes = _motes.filter(func(m: Mote): return m.age < m.life)


func _draw_behind() -> void:
	for c in _show.get("cracks", []):
		_draw_bolt(_behind, c, true)
	_draw_motes(_behind)


func _draw_front() -> void:
	_draw_motes(_front)
	for b in _show.get("bolts", []):
		_draw_bolt(_front, b, false)
	if not _arc.is_empty():
		_draw_bolt(_front, _arc, false)
	_draw_core()
	_draw_rings()


func _draw_motes(layer: Node2D) -> void:
	for m in _motes:
		if m.behind != (layer == _behind):
			continue
		var age := m.age / m.life
		var color := m.tones[mini(int(age * m.tones.size()), m.tones.size() - 1)]
		var at := (m.at + Vector2(sin(m.phase + m.age * 2.2) * m.sway, 0.0)).floor()
		if SHAPES.has(m.shape):
			var frames: Array = SHAPES[m.shape]
			var frame := int(m.phase * 2.0) # a rune stays the one it is
			if m.shape in TURNS:
				frame += int(m.age * 5.0)
			elif m.shape == "eye":
				frame = mini(int(age * frames.size()), frames.size() - 1)
			var rows: Array = frames[frame % frames.size()]
			for y in rows.size():
				for x in (rows[y] as String).length():
					if rows[y][x] != ".":
						layer.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), m.tones[0] if rows[y][x] == "+" and age < 0.7 else color)
			continue
		var large := m.shape == "flame" and age < 0.55 # it thins to a spark
		layer.draw_rect(Rect2(at, Vector2.ONE * (2 if large else 1)), color)
		if m.star and age > 0.1 and age < 0.6 or m.shape == "firefly" and sin(m.phase + m.age * 5.0) > 0.0: # a star opens and closes
			layer.draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), color)
			layer.draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), color)


## Lightning from one place to another, in a new shape every few frames. A crack (`still`) keeps its shape, and grows.
func _draw_bolt(layer: Node2D, bolt: Array, still: bool) -> void:
	var part := _part(bolt[0], bolt[0] + bolt[3])
	if _time < bolt[0] or part >= 1.0:
		return
	var from := _from_afar(bolt[1])
	var to := _from_afar(bolt[2])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([from, to, 0 if still else int(_time * 18.0)])
	var steps := maxi(int(from.distance_to(to) / 8.0), 2)
	var across := (to - from).orthogonal().normalized()
	var last := from
	var reach := minf((_time - bolt[0]) * 5.0, 1.0) if still else 1.0
	for i in range(1, steps + 1):
		if float(i) / steps > reach:
			break
		var at := from.lerp(to, float(i) / steps) + (across * rng.randf_range(-4.5, 4.5) if i < steps else Vector2.ZERO)
		_draw_line(layer, last, at, _tones[1 if still else 0], _tones[2])
		if rng.randf() < 0.3: # a fork
			_draw_line(layer, at, at + (at - last).rotated(rng.randf_range(-0.9, 0.9)) * 1.2, _tones[2], _tones[3])
		last = at


func _draw_line(layer: Node2D, a: Vector2, b: Vector2, color: Color, edge: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n:
		var at := a.lerp(b, float(i) / n).floor()
		layer.draw_rect(Rect2(at + Vector2(1, 0), Vector2.ONE), edge)
		layer.draw_rect(Rect2(at, Vector2.ONE), color)


## The light that grows in the middle: a diamond, hotter at its heart.
func _draw_core() -> void:
	if not _show.has("core") or _time < _show["core"][0] or _time >= _show["core"][1]:
		return
	var r: float = 1.0 + _part(_show["core"][0], _show["core"][1] - 0.35) * (_show["core"][2] - 1.0) + (1.0 if fmod(_time, 0.16) < 0.08 else 0.0)
	for k in 4:
		var w := roundi(r - k * 1.7)
		for y in range(-w, w + 1):
			_front.draw_rect(Rect2(-(w - absi(y)), y, (w - absi(y)) * 2 + 1, 1), _tones[3 - k])


## What goes out from it as it lands: rings a pixel wide, one after the other.
func _draw_rings() -> void:
	for i in _show["rings"]:
		var part := _part(_peak + i * 0.14, _peak + i * 0.14 + 0.45)
		if part <= 0.0 or part >= 1.0:
			continue
		var r := 12.0 + ease(part, 0.5) * 62.0
		var color := _tones[mini(int(part * 4.0), 3)]
		for k in int(r * 7.0):
			_front.draw_rect(Rect2((Vector2.from_angle(k / (r * 7.0) * TAU) * r).floor(), Vector2.ONE), color)
