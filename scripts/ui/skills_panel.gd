class_name SkillsPanel
extends VBoxContainer
## Skills › Skills: the equipped slots and the whole collection. Skills
## auto-cast in battle from the equipped slots.
##
## Tap a skill (in the collection or a slot) to open its details in a pop-up.
## "Equip" puts it in a free slot, or closes the pop-up and asks you to tap the
## slot to replace when all are full. Spare copies of a maxed skill fuse into a
## random skill one grade up.

const TILE := 100

var _selected := ""
var _choosing_slot := false
var _slot_tiles: Array[Dictionary] = []
var _grid_tiles := {} ## id -> CollectionTile
var _dialog: DetailDialog
var _detail_text: Label
var _detail_stats: Label
var _detail_next: Label
var _detail_news: Label
var _equip: Button
var _level_up: Button
var _fuse: Button
var _fuse_all: Button
var _hint: Label
var _news := "" ## Last fusion result, shown in the hint until the next action.


func _ready() -> void:
	add_theme_constant_override("separation", 8)

	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(slots)
	for i in Promotion.SLOT_RANKS.size():
		slots.add_child(_slot_tile(i))

	_hint = UITheme.label("", 22, UITheme.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	add_child(actions)
	var level_all := UITheme.button("Level all", 21)
	level_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_all.custom_minimum_size = Vector2(0, 64)
	level_all.pressed.connect(_on_level_all)
	actions.add_child(level_all)
	var best := UITheme.button("Equip best", 21)
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best.custom_minimum_size = Vector2(0, 64)
	best.pressed.connect(_on_equip_best)
	actions.add_child(best)
	_fuse_all = UITheme.button("Fuse spares", 21)
	_fuse_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fuse_all.custom_minimum_size = Vector2(0, 64)
	_fuse_all.pressed.connect(_on_fuse_all)
	actions.add_child(_fuse_all)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 56)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)
	for id in SkillDB.ids_by_grade():
		grid.add_child(_grid_tile(id))

	_build_dialog()
	Game.changed.connect(refresh)
	refresh()


## The skill pop-up: what it does, copies toward the next level, and the
## Equip / Level up / Fuse buttons.
func _build_dialog() -> void:
	_dialog = DetailDialog.new()
	_dialog.visibility_changed.connect(_on_dialog_visibility)
	add_child(_dialog)
	_detail_text = _dialog.add_text(24, UITheme.TEXT)
	_detail_stats = _dialog.add_text()
	_dialog.add_bar()
	_detail_next = _dialog.add_text(22, UITheme.GOOD)
	_detail_news = _dialog.add_text(22, UITheme.GOLD)
	_equip = _dialog.add_action("Equip", _on_equip)
	_level_up = _dialog.add_action("Level up", _on_level_up, true, true)
	_fuse = _dialog.add_action("Fuse", _on_fuse, true)


static func _icon_rect(px: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(px, px)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


static func _icon_of(id: String) -> Texture2D:
	return load("res://assets/sprites/icons/skills/%s.png" % id)


func _slot_tile(i: int) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(TILE, TILE)
	b.pressed.connect(_on_slot.bind(i))
	var icon := _icon_rect(64)
	icon.position = Vector2(18, 8)
	icon.size = Vector2(64, 64)
	b.add_child(icon)
	var label := UITheme.outlined_label("", 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0, 70)
	label.size = Vector2(TILE, 24)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	_slot_tiles.append({"button": b, "icon": icon, "label": label})
	return b


func _grid_tile(id: String) -> Control:
	var t := CollectionTile.new(Vector2(112, 104), true)
	t.icon_rect.texture = _icon_of(id)
	t.name_label.text = SkillDB.info(id)["name"]
	t.pressed.connect(_select.bind(id))
	_grid_tiles[id] = t
	return t


## Opens the pop-up for a skill.
func _select(id: String) -> void:
	_selected = id
	_choosing_slot = false
	_news = ""
	refresh()
	_dialog.show_for()


func _on_dialog_visibility() -> void:
	if not _dialog.visible and not _choosing_slot:
		_selected = ""
		_news = ""
		refresh()


func _on_slot(i: int) -> void:
	var s := Game.state
	if i >= Promotion.skill_slots(s.rank):
		return
	if _choosing_slot and _selected != "":
		SkillBook.equip(s, i, _selected)
		_choosing_slot = false
		_selected = ""
		Game.stats_changed()
		return
	if s.skill_slots[i] != "":
		_select(s.skill_slots[i])


func _on_equip() -> void:
	var s := Game.state
	var at := s.skill_slots.find(_selected)
	if at >= 0 and at < Promotion.skill_slots(s.rank):
		SkillBook.unequip(s, at)
		_dialog.hide()
		Game.stats_changed()
		return
	var free := s.skill_slots.find("")
	if free >= 0 and free < Promotion.skill_slots(s.rank):
		SkillBook.equip(s, free, _selected)
		_dialog.hide()
		Game.stats_changed()
	else:
		# All slots full: close the pop-up so the slots can be tapped.
		_choosing_slot = true
		_dialog.hide()
		refresh()


func _on_level_up() -> void:
	if SkillBook.level_up(Game.state, _selected):
		Sound.play("upgrade")
		Game.stats_changed()


func _on_level_all() -> void:
	if SkillBook.level_all(Game.state) > 0:
		Sound.play("upgrade")
		Game.stats_changed()


func _on_fuse() -> void:
	var r := SkillBook.fuse(Game.state, _selected, Game.rng)
	if not r.is_empty():
		Sound.play("merge")
		_news = "Fused into " + _result_text([r])
		Game.stats_changed()


func _on_fuse_all() -> void:
	var results := SkillBook.fuse_all(Game.state, Game.rng)
	if not results.is_empty():
		Sound.play("merge")
		_news = "Fused %d: %s" % [results.size(), _result_text(results)]
		Game.stats_changed()


## "Iron Rampart (new!), Lunge ×3" from fusion results.
static func _result_text(results: Array) -> String:
	var counts := {}
	var fresh := {}
	for r in results:
		counts[r["id"]] = counts.get(r["id"], 0) + 1
		if r["new"]:
			fresh[r["id"]] = true
	var parts := []
	for id in counts:
		var t: String = SkillDB.SKILLS[id]["name"]
		if counts[id] > 1:
			t += " ×%d" % counts[id]
		if fresh.has(id):
			t += " (new!)"
		parts.append(t)
	return ", ".join(parts)


func _on_equip_best() -> void:
	SkillBook.equip_best(Game.state)
	_choosing_slot = false
	_selected = ""
	Game.stats_changed()


func refresh() -> void:
	if _dialog == null:
		return
	var s := Game.state
	_fuse_all.disabled = not SkillBook.can_fuse_any(s)
	if _selected != "" and not s.skills.has(_selected):
		_selected = ""
		_choosing_slot = false
		_dialog.hide()
	var open := Promotion.skill_slots(s.rank)

	for i in _slot_tiles.size():
		var t: Dictionary = _slot_tiles[i]
		var b: Button = t["button"]
		var id: String = s.skill_slots[i]
		if i >= open:
			# Locked: the lock and the rank that opens it, filling the tile.
			t["icon"].texture = null
			t["label"].text = "🔒\n" + Promotion.name_of(Promotion.SLOT_RANKS[i])
			t["label"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t["label"].position = Vector2(2, 4)
			t["label"].add_theme_constant_override("line_spacing", -6)
			t["label"].size = Vector2(TILE - 4, TILE - 12)
			t["label"].add_theme_font_size_override("font_size", 20)
			b.add_theme_stylebox_override("normal", UITheme.box(Color("101216"), UITheme.BORDER, 1, 6, 0))
			continue
		t["label"].autowrap_mode = TextServer.AUTOWRAP_OFF
		t["label"].position = Vector2(0, 68)
		t["label"].size = Vector2(TILE, 28)
		t["label"].add_theme_font_size_override("font_size", UITheme.MIN_FONT)
		var border := UITheme.CYAN if _choosing_slot else (SkillDB.grade_color(id) if id != "" else UITheme.BORDER)
		b.add_theme_stylebox_override("normal", UITheme.box(UITheme.PANEL_LIGHT, border, 2, 6, 0))
		t["icon"].texture = _icon_of(id) if id != "" else null
		t["label"].text = ("Lv %d" % s.skills[id]["level"]) if id != "" else "empty"

	for id in _grid_tiles:
		var t: CollectionTile = _grid_tiles[id]
		var owned: bool = s.skills.has(id)
		var color := SkillDB.grade_color(id)
		t.selected = id == _selected
		t.icon_rect.modulate = Color.WHITE if owned else Color(0.25, 0.25, 0.28)
		t.name_label.add_theme_color_override("font_color", UITheme.TEXT if owned else UITheme.DIM.darkened(0.3))
		if owned:
			t.set_frame(color.darkened(0.8), color, 3)
			var sk: Dictionary = s.skills[id]
			if sk["level"] >= SkillDB.MAX_LEVEL:
				t.corner.text = "MAX"
				var spare := SkillBook.spare(s, id)
				t.set_bar(float(spare) / SkillBook.FUSE_COST, "%d/%d" % [spare, SkillBook.FUSE_COST], UITheme.GOLD)
			else:
				t.corner.text = "Lv %d" % sk["level"]
				var need := SkillDB.level_cost(sk["level"])
				t.set_bar(float(sk["count"]) / need, "%d/%d" % [sk["count"], need])
			t.badge.text = "E" if s.skill_slots.find(id) in range(open) else ""
			t.dot.visible = SkillBook.can_level(s, id) or SkillBook.can_fuse(s, id)
		else:
			t.set_frame(Color("101216"), UITheme.BORDER, 1)
			t.corner.text = ""
			t.badge.text = ""
			t.set_bar(-1.0)
			t.dot.visible = false

	_refresh_detail()


func _refresh_detail() -> void:
	var s := Game.state
	_refresh_hint()
	if _selected == "":
		return
	var info := SkillDB.info(_selected)
	var sk: Dictionary = s.skills[_selected]
	var lvl: int = sk["level"]
	var open := Promotion.skill_slots(s.rank)
	var at := s.skill_slots.find(_selected)
	var equipped := at >= 0 and at < open
	_dialog.set_head(_icon_of(_selected), info["name"], SkillDB.grade_color(_selected),
		"%s  ·  Lv %d%s" % [Balance.GRADES[info["grade"]], lvl, "  ·  Equipped" if equipped else ""])
	_detail_text.text = SkillDB.description(_selected, lvl)
	var cd: float = info["cooldown"] * (1.0 - Stats.compute(s)["cdr"])
	var cd_text := ("Cooldown %.1fs" % cd) if cd > 0.0 else "No cooldown"
	_detail_stats.text = "%s  ·  Owned: +%s%% ATK" % [cd_text, _num(SkillDB.owned_atk_pct(_selected, lvl))]

	var maxed := lvl >= SkillDB.MAX_LEVEL
	var can_fuse_up: bool = maxed and info["grade"] < SkillDB.MAX_GRADE
	if not maxed:
		var need := SkillDB.level_cost(lvl)
		_dialog.set_bar(sk["count"], need, "Copies %d/%d to level up" % [sk["count"], need])
		_detail_next.text = "Next level: " + SkillDB.description(_selected, lvl + 1)
	elif can_fuse_up:
		_dialog.set_bar(sk["count"], SkillBook.FUSE_COST, "Spare copies %d/%d to fuse into 1 random %s skill" % [
			sk["count"], SkillBook.FUSE_COST, Balance.GRADES[info["grade"] + 1]], UITheme.GOLD)
		_detail_next.text = ""
	else:
		_dialog.set_bar(1, 1, "Max level", UITheme.GOLD)
		_detail_next.text = ""
	_detail_next.visible = _detail_next.text != ""
	_detail_news.text = _news
	_detail_news.visible = _news != ""

	_equip.text = "Unequip" if equipped else "Equip"
	_equip.visible = SkillDB.slotted(_selected) # innate skills work without a slot
	_level_up.disabled = not SkillBook.can_level(s, _selected)
	_level_up.visible = not can_fuse_up
	_fuse.visible = can_fuse_up
	_fuse.text = ("Fuse %d → %s" % [SkillBook.FUSE_COST, Balance.GRADES[info["grade"] + 1]]) if can_fuse_up else "Fuse"
	_fuse.disabled = not SkillBook.can_fuse(s, _selected)


func _refresh_hint() -> void:
	var s := Game.state
	var open := Promotion.skill_slots(s.rank)
	if _news != "" and not _dialog.visible:
		_hint.text = _news
		_hint.add_theme_color_override("font_color", UITheme.GOLD)
	elif _choosing_slot:
		_hint.text = "All slots are full: tap the slot to replace."
		_hint.add_theme_color_override("font_color", UITheme.CYAN)
	elif s.skills.is_empty():
		_hint.text = "No skills yet: summon them with Scrolls on the Summon tab."
		_hint.add_theme_color_override("font_color", UITheme.DIM)
	else:
		var auto := "Tap a skill for details. Equipped skills cast on their own."
		_hint.text = "%d/%d slots open · %s" % [open, Promotion.SLOT_RANKS.size(), auto] if open < 3 else auto
		_hint.add_theme_color_override("font_color", UITheme.DIM)


static func _num(v: float) -> String:
	return ("%.1f" % v) if fmod(v, 1.0) != 0.0 else "%d" % roundi(v)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
