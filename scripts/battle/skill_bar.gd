class_name SkillBar
extends Control
## The row of equipped skills over the bottom of the battle (BattleView keeps it at the
## bottom right). Each icon shows its cooldown as a dark sweep with the seconds left,
## glows in its grade color when a tap would cast it, and has a bar under it while its
## buff runs. Tapping a ready icon casts the skill at once (Combat.request_cast),
## skipping the rules that hold it for a tough enemy; a tap that can't cast plays the
## deny sound. Passives show their icon (and Riposte its cooldown) but don't take taps.

const ICON := 60.0
const GAP := 8.0
const BAR := 6.0 ## The buff bar under an icon.
const SWEEP := Color(0.02, 0.02, 0.04, 0.72)

var _ids: Array[String] = [] ## The skills shown, in slot order.
var _icons := {} ## id -> Texture2D
var _press := {} ## id -> 0..1, a little pop when tapped
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = UITheme.font()


## Width the row needs for `count` icons.
static func width_for(count: int) -> float:
	return maxf(count * (ICON + GAP) - GAP, 0.0)


func _process(delta: float) -> void:
	var ids: Array[String] = []
	for sk in Game.combat.skills:
		ids.append(sk["id"])
	if ids != _ids:
		_ids = ids
		for id in _ids:
			if not _icons.has(id):
				_icons[id] = load("res://assets/sprites/icons/skills/%s.png" % id)
	custom_minimum_size = Vector2(width_for(_ids.size()), ICON + BAR + 4)
	size = custom_minimum_size
	for id in _press.keys():
		_press[id] = maxf(_press[id] - delta * 6.0, 0.0)
	queue_redraw()


## The icon under `at` (local), or "".
func id_at(at: Vector2) -> String:
	for i in _ids.size():
		if Rect2(i * (ICON + GAP), 0, ICON, ICON).grow(GAP / 2.0).has_point(at):
			return _ids[i]
	return ""


func _gui_input(event: InputEvent) -> void:
	# Mouse only: a finger's tap also arrives as a mouse click (emulate_mouse_from_touch).
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tap:
		return
	var id := id_at(event.position)
	if id == "":
		return
	accept_event()
	tap_skill(id)


## Casts `id` now if it can; returns whether it will.
func tap_skill(id: String) -> bool:
	if not SkillDB.casts(id):
		return false
	if Game.combat.request_cast(id):
		_press[id] = 1.0
		Sound.play("click")
		return true
	Sound.play("deny")
	return false


func _skill(id: String) -> Dictionary:
	for sk in Game.combat.skills:
		if sk["id"] == id:
			return sk
	return {}


func _draw() -> void:
	var c := Game.combat
	var t := Time.get_ticks_msec() / 1000.0
	for i in _ids.size():
		var id: String = _ids[i]
		var sk := _skill(id)
		if sk.is_empty():
			continue
		var color := SkillDB.grade_color(id)
		var pop: float = _press.get(id, 0.0)
		var r := Rect2(i * (ICON + GAP), 0, ICON, ICON).grow(-3.0 * pop)
		var full: float = c._cooldown(id)
		var left := maxf(sk["cd"], 0.0)
		var castable := SkillDB.casts(id)
		var ready := castable and c.can_cast_now(id)
		# The plate and the icon.
		draw_rect(r.grow(3), UITheme.INK)
		draw_rect(r, UITheme.PANEL)
		draw_texture_rect(_icons[id], r.grow(-2), false, Color.WHITE if castable else Color(0.8, 0.8, 0.85))
		# The cooldown: a sweep that uncovers the icon clockwise from the top, and the seconds left.
		if full > 0.0 and left > 0.0:
			_sweep(r, clampf(left / full, 0.0, 1.0))
			var text := "%d" % ceili(left) if left >= 1.0 else "%.1f" % left
			var fs := 24
			var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := Vector2(r.get_center().x - w / 2.0, r.get_center().y + fs * 0.35)
			draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, UITheme.INK)
			draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.TEXT)
		# The frame: glowing and pulsing when a tap would cast it; dim for passives.
		if ready:
			var glow := 0.55 + 0.45 * sin(t * 6.0)
			draw_rect(r.grow(5), Color(color, 0.35 * glow), false, 4.0)
			draw_rect(r.grow(1), color.lightened(0.3 * glow), false, 3.0)
		else:
			draw_rect(r.grow(1), color.darkened(0.45) if castable else UITheme.BORDER, false, 2.0)
		# A running buff: a bar under the icon that drains with its time.
		for b in c.buffs:
			if b["id"] == id:
				var frac: float = clampf(b["time"] / SkillDB.info(id)["duration"], 0.0, 1.0)
				var bar := Rect2(r.position.x, ICON + 4, ICON, BAR)
				draw_rect(bar.grow(1), UITheme.INK)
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), color.lightened(0.2))


## Darkens the part of `r` still on cooldown: `frac` of a turn, from the top, clockwise.
func _sweep(r: Rect2, frac: float) -> void:
	var c := r.get_center()
	var reach := r.size.length() # far enough to cover the corners; clipped to the square below
	var pts := PackedVector2Array([c])
	var start := -PI / 2.0 + TAU * (1.0 - frac) # what's uncovered runs from the top up to here
	var steps := maxi(int(frac * 32.0), 1)
	for k in steps + 1:
		var a := start + TAU * frac * k / steps
		pts.append(c + Vector2(cos(a), sin(a)) * reach)
	var clipped := Geometry2D.intersect_polygons(pts, PackedVector2Array([r.position,
		Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	for poly in clipped:
		draw_colored_polygon(poly, SWEEP)
