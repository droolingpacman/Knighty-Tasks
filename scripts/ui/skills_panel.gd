class_name SkillsPanel
extends VBoxContainer
## Skills › Skills: the equipped slots, details of the selected skill and the
## whole collection. Skills auto-cast in battle from the equipped slots.
##
## Tap a skill to select it. "Equip" puts it in a free slot, or asks you to
## tap the slot to replace when all are full. Spare copies of a maxed skill
## fuse into a random skill one grade up.

const TILE := 100

var _selected := ""
var _choosing_slot := false
var _slot_tiles: Array[Dictionary] = []
var _grid_tiles := {} ## id -> {"panel", "icon", "level", "bar", "mark"}
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_text: Label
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

	_hint = UITheme.label("", 18, UITheme.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)

	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 8))
	add_child(detail)
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	detail.add_child(drow)
	_detail_icon = _icon_rect(72)
	drow.add_child(_detail_icon)
	var dtext := VBoxContainer.new()
	dtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dtext.add_theme_constant_override("separation", 0)
	drow.add_child(dtext)
	_detail_name = UITheme.label("", 24)
	dtext.add_child(_detail_name)
	_detail_text = UITheme.label("", 18, UITheme.DIM)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dtext.add_child(_detail_text)
	var dbuttons := VBoxContainer.new()
	dbuttons.add_theme_constant_override("separation", 6)
	drow.add_child(dbuttons)
	_equip = UITheme.button("Equip", 21)
	_equip.custom_minimum_size = Vector2(150, 60)
	_equip.pressed.connect(_on_equip)
	dbuttons.add_child(_equip)
	_level_up = UITheme.button("Level up", 21)
	_level_up.custom_minimum_size = Vector2(150, 60)
	_level_up.pressed.connect(_on_level_up)
	dbuttons.add_child(_level_up)
	_fuse = UITheme.button("Fuse", 19)
	_fuse.custom_minimum_size = Vector2(150, 60)
	_fuse.pressed.connect(_on_fuse)
	dbuttons.add_child(_fuse)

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
	var grid := GridContainer.new()
	grid.columns = 6
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id in SkillDB.ids_by_grade():
		grid.add_child(_grid_tile(id))

	Game.changed.connect(refresh)
	refresh()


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
	var b := Button.new()
	b.custom_minimum_size = Vector2(TILE, TILE + 12)
	b.pressed.connect(_select.bind(id))
	var icon := _icon_rect(64)
	icon.texture = _icon_of(id)
	icon.position = Vector2(18, 6)
	icon.size = Vector2(64, 64)
	b.add_child(icon)
	var level := UITheme.outlined_label("", 16)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level.position = Vector2(0, 68)
	level.size = Vector2(TILE, 22)
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(level)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(10, 96)
	bar.size = Vector2(TILE - 20, 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOOD))
	b.add_child(bar)
	var mark := UITheme.outlined_label("", 15, UITheme.CYAN)
	mark.position = Vector2(6, 0)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(mark)
	_grid_tiles[id] = {"button": b, "icon": icon, "level": level, "bar": bar, "mark": mark}
	return b


func _select(id: String) -> void:
	_selected = id
	_choosing_slot = false
	_news = ""
	refresh()


func _on_slot(i: int) -> void:
	var s := Game.state
	if i >= Promotion.skill_slots(s.rank):
		return
	if _choosing_slot and _selected != "":
		SkillBook.equip(s, i, _selected)
		_choosing_slot = false
		Game.stats_changed()
		return
	if s.skill_slots[i] != "":
		_select(s.skill_slots[i])


func _on_equip() -> void:
	var s := Game.state
	var at := s.skill_slots.find(_selected)
	if at >= 0 and at < Promotion.skill_slots(s.rank):
		SkillBook.unequip(s, at)
		Game.stats_changed()
		return
	var free := s.skill_slots.find("")
	if free >= 0 and free < Promotion.skill_slots(s.rank):
		SkillBook.equip(s, free, _selected)
		Game.stats_changed()
	else:
		_choosing_slot = not _choosing_slot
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
	Game.stats_changed()


func refresh() -> void:
	if _detail_name == null:
		return
	var s := Game.state
	_fuse_all.disabled = not SkillBook.can_fuse_any(s)
	if _selected == "" or not s.skills.has(_selected):
		var first := SkillBook.active(s)
		_selected = first[0] if not first.is_empty() else (s.skills.keys()[0] if not s.skills.is_empty() else "")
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
		var t: Dictionary = _grid_tiles[id]
		var b: Button = t["button"]
		var owned: bool = s.skills.has(id)
		var color := SkillDB.grade_color(id)
		var border := UITheme.GOLD if id == _selected else (color if owned else UITheme.BORDER)
		b.add_theme_stylebox_override("normal", UITheme.box(color.darkened(0.8) if owned else Color("101216"), border, 3 if id == _selected else 1, 6, 0))
		t["icon"].modulate = Color.WHITE if owned else Color(0.25, 0.25, 0.28)
		var bar: ProgressBar = t["bar"]
		if owned:
			var sk: Dictionary = s.skills[id]
			var maxed: bool = sk["level"] >= SkillDB.MAX_LEVEL
			t["level"].text = "MAX" if maxed else "Lv %d" % sk["level"]
			bar.visible = not maxed
			bar.max_value = SkillDB.level_cost(sk["level"])
			bar.value = mini(sk["count"], bar.max_value)
			t["mark"].text = "E" if s.skill_slots.find(id) in range(open) else ""
			if SkillBook.can_level(s, id) or SkillBook.can_fuse(s, id):
				t["mark"].text += " ▲"
		else:
			t["level"].text = "?"
			bar.visible = false
			t["mark"].text = ""

	_refresh_detail()


func _refresh_detail() -> void:
	var s := Game.state
	if _selected == "":
		_detail_icon.texture = null
		_detail_name.text = "No skills yet"
		_detail_text.text = "Summon skills with Scrolls on the Summon tab."
		_equip.disabled = true
		_level_up.disabled = true
		_fuse.visible = false
		_hint.text = ""
		return
	var info := SkillDB.info(_selected)
	var sk: Dictionary = s.skills[_selected]
	var lvl: int = sk["level"]
	_detail_icon.texture = _icon_of(_selected)
	_detail_name.text = "%s  ·  %s  Lv %d" % [info["name"], Balance.GRADES[info["grade"]], lvl]
	_detail_name.add_theme_color_override("font_color", SkillDB.grade_color(_selected).lightened(0.15))
	var lines := [SkillDB.description(_selected, lvl)]
	var cd: float = info["cooldown"] * (1.0 - Stats.compute(s)["cdr"])
	lines.append("Cooldown %.1fs · Owned: +%s%% ATK" % [cd, _num(SkillDB.owned_atk_pct(_selected, lvl))])
	if lvl < SkillDB.MAX_LEVEL:
		lines.append("Copies %d/%d to level up · next: %s" % [sk["count"], SkillDB.level_cost(lvl),
			SkillDB.description(_selected, lvl + 1)])
	elif info["grade"] < SkillDB.MAX_GRADE:
		lines.append("Spare copies %d · fuse %d → 1 random %s skill" % [sk["count"], SkillBook.FUSE_COST,
			Balance.GRADES[info["grade"] + 1]])
	_detail_text.text = "\n".join(lines)
	var open := Promotion.skill_slots(s.rank)
	var at := s.skill_slots.find(_selected)
	var equipped := at >= 0 and at < open
	_equip.text = "Unequip" if equipped else ("Cancel" if _choosing_slot else "Equip")
	_equip.disabled = false
	_level_up.disabled = not SkillBook.can_level(s, _selected)
	var maxed: bool = lvl >= SkillDB.MAX_LEVEL and info["grade"] < SkillDB.MAX_GRADE
	_level_up.visible = not maxed
	_fuse.visible = maxed
	_fuse.text = ("Fuse %d → %s" % [SkillBook.FUSE_COST, Balance.GRADES[info["grade"] + 1]]) if maxed else "Fuse"
	_fuse.disabled = not SkillBook.can_fuse(s, _selected)
	if _news != "":
		_hint.text = _news
		_hint.add_theme_color_override("font_color", UITheme.GOLD)
	elif _choosing_slot:
		_hint.text = "All slots are full: tap the slot to replace."
		_hint.add_theme_color_override("font_color", UITheme.CYAN)
	else:
		var auto := "Equipped skills cast on their own when an enemy is in reach."
		_hint.text = "%d/%d slots open · %s" % [open, Promotion.SLOT_RANKS.size(), auto] if open < 3 else auto
		_hint.add_theme_color_override("font_color", UITheme.DIM)


static func _num(v: float) -> String:
	return ("%.1f" % v) if fmod(v, 1.0) != 0.0 else "%d" % roundi(v)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
