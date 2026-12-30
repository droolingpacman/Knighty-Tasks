class_name SkillBar
extends Control
## The six skill slots, as sockets in the wall: a row across the top of the Skills page, or
## `large` on the home pane, where they fill the space (two rows of three on a phone, one row on
## a wide screen) with each skill's name beneath. Each skill shows its cooldown as a dark sweep
## with the seconds left, glows in its grade color when a tap would cast it, and has a bar under
## it while its buff runs. An empty open slot shows a plus, a locked one a padlock (and, large,
## the rank that opens it). Tapping a ready skill casts it at once (Combat.request_cast),
## skipping the rules that hold it for a tough enemy; a tap that can't cast plays the deny sound.
## Passives show their icon (and Riposte its cooldown) but don't take taps. While `choosing`, a
## tap picks a slot instead (the Skills page, to replace a skill).
##
## It shows the set that fights now, Farming or Bosses, or the one in `boss` once `follows` is off (the Skills page,
## which edits either). Skills of the set at rest show their cooldowns but can't be cast.

signal empty_slot_pressed ## An open slot with no skill was tapped.
signal locked_slot_pressed(index: int) ## A slot no rank has opened yet was tapped.
signal slot_chosen(index: int) ## `choosing`: an open slot was tapped.

const SLOT_COUNT := 6
const SLOT_MAX := 96.0 ## 3 screen px per icon px; on a wide screen the row stays this size and centers.
const GAP := 20.0
const BAR := 6.0 ## The buff bar under an icon.
const SWEEP := Color(0.02, 0.02, 0.04, 0.72)

const RING := 9.0 ## The socket's rim around an icon.
const LARGE_TILE := 96.0 ## 3 screen px per icon px, as in the row.
const LARGE_TILE_WIDE := 128.0 ## 4, where all six stand in one row.
const LARGE_GAP := Vector2(64, 22) ## The least between rows; a taller pane spreads them out.
const LARGE_GAP_MAX := 48.0
const LARGE_WIDE := 1200.0 ## From this width the large slots stand in one row.
const NAME_H := 32.0 ## The name under a large slot.

var large := false
var choosing := false
var follows := true
var boss := false ## Shows the Bosses set.
var icon := SLOT_MAX ## Tile size, fitted to the width.
var _ids: Array[String] = [] ## The skill in each slot ("" for an empty or locked one).
var _open := 0 ## How many slots the rank has opened.
var _icons := {} ## id -> Texture2D
var _press := {} ## id -> 0..1, a little pop when tapped
var _font: Font
var _socket := UITheme.piece("socket", 0)


func _init(is_large := false) -> void:
	large = is_large
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = UITheme.font()
	custom_minimum_size = Vector2(SLOT_COUNT * 40.0, 0 if large else SLOT_MAX + BAR + 2 * RING)


## The tile size that fits six across `width`.
static func slot_size(width: float) -> float:
	return floorf(clampf((width - (SLOT_COUNT - 1) * GAP) / SLOT_COUNT, 40.0, SLOT_MAX))


## How many large slots stand side by side in `width`.
static func large_columns(width: float) -> int:
	return SLOT_COUNT if width >= LARGE_WIDE else 3


## The space between large rows of `tile` in a pane `height` tall.
static func large_gap(height: float, tile: float, rows: int) -> float:
	return floorf(clampf((height - _block(tile, rows, 0.0)) / (rows + 1), LARGE_GAP.y, LARGE_GAP_MAX))


## The height of `rows` rows of large tiles with their bars and names, `gap` apart.
static func _block(tile: float, rows: int, gap: float) -> float:
	return rows * (tile + 2 * RING + BAR + NAME_H) + (rows - 1) * gap


func _process(delta: float) -> void:
	_open = SkillBook.open_slots(Game.state)
	if follows:
		boss = Game.combat.boss_set
	var fighting := {}
	for sk in Game.combat.skills + Game.combat.resting:
		fighting[sk["id"]] = true
	var slots := SkillBook.slots(Game.state, boss)
	var ids: Array[String] = []
	for i in SLOT_COUNT:
		var id := str(slots[i]) if i < slots.size() else ""
		ids.append(id if i < _open and fighting.has(id) else "")
	if large:
		icon = LARGE_TILE_WIDE if large_columns(size.x) == SLOT_COUNT else LARGE_TILE
	else:
		icon = slot_size(size.x)
		custom_minimum_size.y = icon + BAR + 2 * RING
	if ids != _ids:
		_ids = ids
		for id in _ids:
			if id != "" and not _icons.has(id):
				_icons[id] = load("res://assets/sprites/icons/skills/%s.png" % id)
	for id in _press.keys():
		_press[id] = maxf(_press[id] - delta * 6.0, 0.0)
	queue_redraw()


## The square of slot `i` (local).
func rect_of(i: int) -> Rect2:
	if large:
		var cols := large_columns(size.x)
		var rows := ceili(float(SLOT_COUNT) / cols)
		var gap := large_gap(size.y, icon, rows)
		var step := Vector2(icon + 2 * RING, icon + 2 * RING + BAR + NAME_H) + Vector2(LARGE_GAP.x, gap)
		var start := Vector2((size.x - cols * step.x + LARGE_GAP.x) / 2.0, maxf((size.y - _block(icon, rows, gap)) / 2.0, 0.0))
		return Rect2((start + step * Vector2(i % cols, i / cols)).floor() + Vector2(RING, RING), Vector2(icon, icon))
	var x0 := floorf((size.x - (SLOT_COUNT * icon + (SLOT_COUNT - 1) * GAP)) / 2.0)
	return Rect2(x0 + i * (icon + GAP), RING, icon, icon)


## The slot under `at` (local), or -1.
func index_at(at: Vector2) -> int:
	for i in _ids.size():
		if rect_of(i).grow(LARGE_GAP.y / 2.0 + RING if large else GAP / 2.0).has_point(at):
			return i
	return -1


## The skill under `at` (local), or "".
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
	if i >= _open:
		Sound.play("deny")
		locked_slot_pressed.emit(i)
	elif choosing:
		slot_chosen.emit(i)
	elif _ids[i] != "":
		tap_skill(_ids[i])
	else:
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
	for sk in Game.combat.skills + Game.combat.resting:
		if sk["id"] == id:
			return sk
	return {}


func _draw() -> void:
	for i in _ids.size():
		var r := rect_of(i)
		if large:
			draw_style_box(_socket, r.grow(RING))
		elif _ids[i] == "":
			draw_style_box(_socket, r) # in the row a skill's own frame fills its slot
		if _ids[i] != "":
			_draw_skill(_ids[i], r)
		else:
			_draw_empty(i, r)
		if large:
			_draw_name(i, r)
		if choosing and i < _open:
			draw_rect(r.grow(4), UITheme.CYAN, false, 3.0)


## An open slot with nothing in it (a plus), or a locked one (a padlock).
func _draw_empty(i: int, r: Rect2) -> void:
	var locked := i >= _open
	var c := r.get_center().round()
	var ink := Color(UITheme.DIM, 0.35 if locked else 0.7)
	if locked: # drawn on the art's 3 px grid
		draw_rect(Rect2(c + Vector2(-9, -15), Vector2(18, 3)), ink)
		draw_rect(Rect2(c + Vector2(-12, -12), Vector2(3, 12)), ink)
		draw_rect(Rect2(c + Vector2(9, -12), Vector2(3, 12)), ink)
		draw_rect(Rect2(c + Vector2(-15, 0), Vector2(30, 18)), ink)
	else:
		draw_rect(Rect2(c + Vector2(-15, -3), Vector2(30, 6)), ink)
		draw_rect(Rect2(c + Vector2(-3, -15), Vector2(6, 30)), ink)


## Under a large slot: the skill's name in its grade's color, or what the slot is waiting for.
func _draw_name(i: int, r: Rect2) -> void:
	var text := "Empty"
	var color := UITheme.DIM
	if _ids[i] != "":
		text = SkillDB.info(_ids[i])["name"]
		color = SkillDB.grade_color(_ids[i]).lightened(0.35)
	elif i >= _open:
		text = Promotion.name_of(rank_for_slot(i))
		color = UITheme.DIM.darkened(0.3)
	_centered(Vector2(r.get_center().x, r.end.y + RING + BAR + 24), text, UITheme.MIN_FONT, color)


## The rank that opens slot `i`.
static func rank_for_slot(i: int) -> int:
	var rank := 0
	while Promotion.skill_slots(rank) <= i and not Promotion.is_max(rank):
		rank += 1
	return rank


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
	var r := rect.grow(-5.0 * pop)
	var full: float = c._cooldown(id)
	var left := maxf(sk["cd"], 0.0)
	var castable := SkillDB.casts(id)
	var ready := castable and c.can_cast_now(id)
	# The icon brings its own grade frame.
	draw_texture_rect(_icons[id], r, false, Color.WHITE if castable else Color(0.8, 0.8, 0.85))
	# The cooldown: a sweep that uncovers the icon clockwise from the top, and the seconds left.
	if full > 0.0 and left > 0.0:
		_sweep(r, clampf(left / full, 0.0, 1.0))
		var text := "%d" % ceili(left) if left >= 1.0 else "%.1f" % left
		var fs := 30
		_centered(Vector2(r.get_center().x, r.get_center().y + fs * 0.35), text, fs, UITheme.TEXT)
	# A passive's stacks: how many it has built.
	if c.stacks.has(id):
		_centered(Vector2(r.get_center().x, r.get_center().y + 10), "FULL" if SkillDB.info(id)["trigger"] == "moon" and c.full_moon(id) else "x%d" % c.stacks[id], 30, UITheme.TEXT)
	if SkillDB.info(id)["kind"] == "passive":
		_centered(Vector2(r.get_center().x, r.end.y - 9), "PASSIVE", UITheme.MIN_FONT, UITheme.GOLD)
	# A pulsing glow when a tap would cast it.
	if ready:
		var glow := 0.55 + 0.45 * sin(t * 6.0)
		draw_rect(r.grow(RING + 2 if large else 5.0), Color(color, 0.4 * glow), false, 4.0)
		draw_rect(r.grow(1), color.lightened(0.3 * glow), false, 3.0)
	# A running buff: a bar under the icon that drains with its time.
	for b in c.buffs:
		if b["id"] == id:
			var frac: float = clampf(b["time"] / c.buff_time(id), 0.0, 1.0)
			var bar := Rect2(rect.position.x, rect.end.y + (RING if large else 3.0) + 1, rect.size.x, BAR - 1)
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
