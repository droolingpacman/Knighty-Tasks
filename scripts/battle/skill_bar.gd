class_name SkillBar
extends Control
## The equipped skills, two ways. In the battle (BattleView keeps it at the bottom right while a
## menu is open) a small row of the equipped icons. On the home pane (`slots`) all six skill
## slots as large tiles across the width: empty open slots show a plus (a tap opens Skills),
## locked ones the rank that opens them. Each icon shows its cooldown as a dark sweep with the
## seconds left, glows in its grade color when a tap would cast it, and has a bar under it
## while its buff runs. Tapping a ready icon casts the skill at once (Combat.request_cast),
## skipping the rules that hold it for a tough enemy; a tap that can't cast plays the deny
## sound. Passives show their icon (and Riposte its cooldown) but don't take taps.

signal empty_slot_pressed ## slots mode: an open slot with no skill was tapped.

const ICON := 60.0
const GAP := 8.0
const BAR := 6.0 ## The buff bar under an icon.
const SWEEP := Color(0.02, 0.02, 0.04, 0.72)
const SLOT_COUNT := 6
const SLOT_MAX := 112.0 ## Largest a home-pane tile gets on a wide screen.

var slots := false ## Draw all six slots as large tiles (the home pane).
var icon := ICON ## Icon size: ICON in the battle, fitted to the width in slots mode.
var _ids: Array[String] = [] ## The skill in each place shown ("" for an empty or locked slot).
var _open := 0 ## slots mode: how many slots the rank has opened.
var _icons := {} ## id -> Texture2D
var _press := {} ## id -> 0..1, a little pop when tapped
var _font: Font


func _init(slot_mode := false) -> void:
	slots = slot_mode
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = UITheme.font()
	if slots:
		custom_minimum_size = Vector2(SLOT_COUNT * 40.0, SLOT_MAX + BAR + 8)


## Width the row needs for `count` icons.
static func width_for(count: int) -> float:
	return maxf(count * (ICON + GAP) - GAP, 0.0)


## slots mode: the tile size that fits six across `width`.
static func slot_size(width: float) -> float:
	return floorf(clampf((width - (SLOT_COUNT - 1) * GAP * 1.5) / SLOT_COUNT, 40.0, SLOT_MAX))


func _process(delta: float) -> void:
	var ids: Array[String] = []
	if slots:
		_open = Promotion.skill_slots(Game.state.rank)
		var fighting := {}
		for sk in Game.combat.skills:
			fighting[sk["id"]] = true
		for i in SLOT_COUNT:
			var id := str(Game.state.skill_slots[i]) if i < Game.state.skill_slots.size() else ""
			ids.append(id if i < _open and fighting.has(id) else "")
		icon = slot_size(size.x)
		custom_minimum_size.y = icon + BAR + 8
	else:
		for sk in Game.combat.skills:
			ids.append(sk["id"])
		icon = ICON
	if ids != _ids:
		_ids = ids
		for id in _ids:
			if id != "" and not _icons.has(id):
				_icons[id] = load("res://assets/sprites/icons/skills/%s.png" % id)
	if not slots:
		custom_minimum_size = Vector2(width_for(_ids.size()), ICON + BAR + 4)
		size = custom_minimum_size
	for id in _press.keys():
		_press[id] = maxf(_press[id] - delta * 6.0, 0.0)
	queue_redraw()


func _gap() -> float:
	return GAP * 1.5 if slots else GAP


## The square of place `i` (local).
func rect_of(i: int) -> Rect2:
	var g := _gap()
	var x0 := 0.0
	if slots: # centered in the width
		x0 = floorf((size.x - (SLOT_COUNT * icon + (SLOT_COUNT - 1) * g)) / 2.0)
	return Rect2(x0 + i * (icon + g), 4.0 if slots else 0.0, icon, icon)


## The place under `at` (local), or -1.
func index_at(at: Vector2) -> int:
	for i in _ids.size():
		if rect_of(i).grow(_gap() / 2.0).has_point(at):
			return i
	return -1


## The icon under `at` (local), or "".
func id_at(at: Vector2) -> String:
	var i := index_at(at)
	return _ids[i] if i >= 0 else ""


func _gui_input(event: InputEvent) -> void:
	# Mouse only: a finger's tap also arrives as a mouse click (emulate_mouse_from_touch).
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tap:
		return
	var i := index_at(event.position)
	if i < 0:
		return
	accept_event()
	if _ids[i] != "":
		tap_skill(_ids[i])
	elif slots and i < _open:
		Sound.play("click")
		empty_slot_pressed.emit()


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
	for i in _ids.size():
		if _ids[i] != "":
			_draw_skill(_ids[i], rect_of(i))
		elif slots:
			_draw_empty(i, rect_of(i))


## An open slot with nothing in it (a plus), or a locked one (the rank that opens it).
func _draw_empty(i: int, r: Rect2) -> void:
	draw_rect(r.grow(3), UITheme.INK)
	draw_rect(r, UITheme.BG)
	draw_rect(r.grow(1), UITheme.BORDER, false, 2.0)
	var locked := i >= _open
	_centered(Vector2(r.get_center().x, r.position.y + r.size.y * (0.45 if locked else 0.62)), "+",
		roundi(icon * 0.45), Color(UITheme.DIM, 0.35 if locked else 0.8))
	if locked:
		var rank := Promotion.name_of(Promotion.SLOT_RANKS[i])
		var fs := mini(22, int(icon * 0.2))
		if _font.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 4:
			rank = rank.split("-")[0] # Knight-Errant -> Knight
		_centered(Vector2(r.get_center().x, r.end.y - 8), rank, fs, UITheme.DIM)


## `text` centered on x, its baseline at y, with an ink outline.
func _centered(at: Vector2, text: String, fs: int, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - w / 2.0, at.y)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, fs / 4), UITheme.INK)
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _draw_skill(id: String, rect: Rect2) -> void:
	var c := Game.combat
	var t := Time.get_ticks_msec() / 1000.0
	var sk := _skill(id)
	if sk.is_empty():
		return
	var color := SkillDB.grade_color(id)
	var pop: float = _press.get(id, 0.0)
	var r := rect.grow(-3.0 * pop * icon / ICON)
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
		var fs := roundi(24.0 * maxf(icon / ICON * 0.8, 1.0))
		_centered(Vector2(r.get_center().x, r.get_center().y + fs * 0.35), text, fs, UITheme.TEXT)
	if slots and SkillDB.info(id)["kind"] == "passive":
		_centered(Vector2(r.get_center().x, r.end.y - 8), "PASSIVE", mini(22, int(icon * 0.2)), UITheme.GOLD)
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
			var bar := Rect2(rect.position.x, rect.end.y + 4, rect.size.x, BAR)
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
