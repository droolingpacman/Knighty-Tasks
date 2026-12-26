class_name SkillsPanel
extends VBoxContainer
## Skills › Skills: the two sets of slots, Farming and Bosses, picked with the tabs above them (a live SkillBar: a tap
## casts), and the whole collection. Skills auto-cast in battle from the set that fights.
##
## Tap a skill in the collection to open its details in a pop-up.
## "Equip" puts it in a free slot, or closes the pop-up and asks you to tap the
## slot to replace when all are full. Spare copies of a maxed skill fuse into a
## random skill one grade up.

const TILE := Vector2(96, 96) ## The 32 px icons at 3x; each brings its own grade frame.

var _selected := ""
var _choosing_slot := false
var _boss := false ## The set on show is Bosses; everything on the page is about that one.
var _sets: Array[Button] = [] ## The Farming and Bosses tabs.
var _slots: SkillBar
var _grid_tiles := {} ## id -> CollectionTile
var _dialog: DetailDialog
var _detail_stats: Label
var _detail_numbers: Label
var _detail_effect: Label
var _detail_rule: Label
var _detail_next: Label
var _detail_news: Label
var _equip: Button
var _level_up: Button
var _fuse: Button
var _fuse_all: Button
var _best: Button
var _hint: Label
var _news := "" ## Last fusion result, shown in the hint until the next action.


func _ready() -> void:
	add_theme_constant_override("separation", 14)

	var sets := HBoxContainer.new()
	sets.alignment = BoxContainer.ALIGNMENT_CENTER
	sets.add_theme_constant_override("separation", 12)
	add_child(sets)
	for title in ["Farming", "Bosses"]:
		var b := UITheme.button(title, 22)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(190, 56)
		b.pressed.connect(show_set.bind(title == "Bosses"))
		sets.add_child(b)
		_sets.append(b)

	_slots = SkillBar.new()
	_slots.follows = false
	_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots.slot_chosen.connect(_on_slot)
	_slots.empty_slot_pressed.connect(func():
		_news = "Tap a skill below to equip it."
		refresh())
	add_child(_slots)

	_hint = UITheme.label("", 22, UITheme.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	var level_all := UITheme.button("Level all", 22)
	level_all.custom_minimum_size = Vector2(190, 56)
	level_all.pressed.connect(_on_level_all)
	actions.add_child(level_all)
	var best := UITheme.button("Equip best", 22)
	_best = best
	best.custom_minimum_size = Vector2(190, 56)
	best.pressed.connect(_on_equip_best)
	actions.add_child(best)
	_fuse_all = UITheme.button("Fuse spares", 22)
	_fuse_all.custom_minimum_size = Vector2(190, 56)
	_fuse_all.pressed.connect(_on_fuse_all)
	actions.add_child(_fuse_all)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inset := MarginContainer.new() # room for the first row's red dots
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_top", 12)
	inset.add_child(center)
	scroll.add_child(inset)
	var grid := ReflowGrid.new(0.0) # 4 columns on a phone, more on a wide screen
	grid.add_theme_constant_override("h_separation", 72)
	grid.add_theme_constant_override("v_separation", 22)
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
	_detail_numbers = _dialog.add_text(24, UITheme.TEXT, true)
	_detail_effect = _dialog.add_text(22, UITheme.CYAN)
	_detail_rule = _dialog.add_text()
	_detail_stats = _dialog.add_text()
	_dialog.add_bar()
	_detail_next = _dialog.add_text(22, UITheme.GOOD)
	_detail_news = _dialog.add_text(22, UITheme.GOLD)
	_equip = _dialog.add_action("Equip", _on_equip)
	_level_up = _dialog.add_action("Level up", _on_level_up, true, true)
	_fuse = _dialog.add_action("Fuse", _on_fuse, true)


func guide_target(_what: String) -> Control:
	return _best


## Shows the Farming set or the Bosses set.
func show_set(boss: bool) -> void:
	_boss = boss
	_choosing_slot = false
	_selected = ""
	_news = ""
	refresh()


static func _icon_of(id: String) -> Texture2D:
	return load("res://assets/sprites/icons/skills/%s.png" % id)


func _grid_tile(id: String) -> Control:
	var t := CollectionTile.new(TILE, true)
	t.icon_rect.position = Vector2.ZERO
	t.icon_rect.size = TILE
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


## A slot picked for the chosen skill (SkillBar only asks while `choosing`, and only for open slots).
func _on_slot(i: int) -> void:
	if not _choosing_slot or _selected == "" or i >= SkillBook.open_slots(Game.state):
		return
	SkillBook.equip(Game.state, i, _selected, _boss)
	_choosing_slot = false
	_selected = ""
	Game.stats_changed()


func _on_equip() -> void:
	var s := Game.state
	var at := SkillBook.slots(s, _boss).find(_selected)
	if at >= 0 and at < SkillBook.open_slots(s):
		SkillBook.unequip(s, at, _boss)
		_dialog.hide()
		Game.stats_changed()
		return
	var free := SkillBook.slots(s, _boss).find("")
	if free >= 0 and free < SkillBook.open_slots(s):
		SkillBook.equip(s, free, _selected, _boss)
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
	SkillBook.equip_best(Game.state, _boss)
	_choosing_slot = false
	_selected = ""
	Game.stats_changed()


func refresh() -> void:
	if _dialog == null:
		return
	var s := Game.state
	_fuse_all.visible = SkillBook.can_fuse_any(s)
	_slots.choosing = _choosing_slot
	_slots.boss = _boss
	for i in _sets.size():
		_sets[i].set_pressed_no_signal(_boss == (i == 1))
	var open := SkillBook.open_slots(s)
	for id in _grid_tiles:
		var t: CollectionTile = _grid_tiles[id]
		var owned: bool = s.skills.has(id)
		var color := SkillDB.grade_color(id)
		t.selected = id == _selected
		t.icon_rect.modulate = Color.WHITE if owned else Color(0.25, 0.25, 0.28)
		t.name_label.add_theme_color_override("font_color", UITheme.TEXT if owned else UITheme.DIM.darkened(0.3))
		if owned:
			t.set_frame(color.darkened(0.8), color, 0)
			var sk: Dictionary = s.skills[id]
			if sk["level"] >= SkillDB.MAX_LEVEL:
				t.corner.text = "MAX"
				var spare := SkillBook.spare(s, id)
				t.set_bar(float(spare) / SkillBook.FUSE_COST, "%d/%d" % [spare, SkillBook.FUSE_COST], UITheme.GOLD)
			else:
				t.corner.text = "Lv %d" % sk["level"]
				var need := SkillDB.level_cost(sk["level"])
				t.set_bar(float(sk["count"]) / need, "%d/%d" % [sk["count"], need])
			t.badge.text = "E" if SkillBook.slots(s, _boss).find(id) in range(open) else ""
			t.dot.visible = SkillBook.can_level(s, id) or SkillBook.can_fuse(s, id)
		else:
			t.set_frame(Color("101216"), UITheme.BORDER, 0)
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
	if not s.skills.has(_selected):
		_refresh_unowned(info)
		return
	var sk: Dictionary = s.skills[_selected]
	var lvl: int = sk["level"]
	var open := SkillBook.open_slots(s)
	var at := SkillBook.slots(s, _boss).find(_selected)
	var equipped := at >= 0 and at < open
	_dialog.set_head(_icon_of(_selected), info["name"], SkillDB.grade_color(_selected),
		"%s  ·  Lv %d%s" % [Balance.GRADES[info["grade"]], lvl, _where(_selected)])
	_detail_numbers.text = SkillDB.numbers(_selected, lvl)
	_detail_effect.text = SkillDB.effect_text(_selected)
	_detail_effect.visible = _detail_effect.text != ""
	_detail_rule.text = _rule(_selected) + (
		" Tap it in your skill slots to cast it now." if SkillDB.casts(_selected) else "")
	var cd: float = info["cooldown"] * (1.0 - Stats.compute(s)["cdr"])
	var cd_text := ("Cooldown %.1fs" % cd) if cd > 0.0 else "No cooldown"
	_detail_stats.text = "%s%s  ·  Owned: +%s%% ATK" % [_reach_note(_selected), cd_text, _num(SkillDB.owned_atk_pct(_selected, lvl))]

	var maxed := lvl >= SkillDB.MAX_LEVEL
	var can_fuse_up: bool = maxed and info["grade"] < SkillDB.MAX_GRADE
	if not maxed:
		var need := SkillDB.level_cost(lvl)
		_dialog.set_bar(sk["count"], need, "Copies %d/%d to level up" % [sk["count"], need])
		_detail_next.text = "Next level: " + SkillDB.numbers(_selected, lvl + 1)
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


## "  ·  In Farming and Bosses": the sets that have the skill equipped, or "".
static func _where(id: String) -> String:
	var sets: Array[String] = []
	for boss in [false, true]:
		if SkillBook.active(Game.state, boss).has(id):
			sets.append("Bosses" if boss else "Farming")
	return "  ·  In " + " and ".join(sets) if not sets.is_empty() else ""


## "Reach: 3 steps  ·  " for a skill that hits enemies, "" for the rest.
static func _rule(id: String) -> String:
	return (SkillDB.cast_rule(id) + " " + SkillDB.break_text(id)).strip_edges()


func _reach_note(id: String) -> String:
	return "Reach: %s  ·  " % SkillDB.reach_text(id) if SkillDB.hits(id) else ""


## The pop-up of a skill not owned yet: what it does at Lv 1 and where to get it, no actions.
func _refresh_unowned(info: Dictionary) -> void:
	_dialog.set_head(_icon_of(_selected), info["name"], SkillDB.grade_color(_selected),
		"%s  ·  Not owned yet" % Balance.GRADES[info["grade"]])
	_detail_numbers.text = SkillDB.numbers(_selected, 1)
	_detail_effect.text = SkillDB.effect_text(_selected)
	_detail_effect.visible = _detail_effect.text != ""
	_detail_rule.text = _rule(_selected)
	var cd: float = info["cooldown"] * (1.0 - Stats.compute(Game.state)["cdr"])
	_detail_stats.text = _reach_note(_selected) + (("Cooldown %.1fs" % cd) if cd > 0.0 else "No cooldown")
	_dialog.set_bar(0, 0, "")
	_detail_next.text = "Summon it with Scrolls in the Shop."
	_detail_next.visible = true
	_detail_news.visible = false
	_equip.visible = false
	_level_up.visible = false
	_fuse.visible = false


## The line under the slots: only there when it has something to say.
func _refresh_hint() -> void:
	_hint.visible = true
	if _news != "" and not _dialog.visible:
		_hint.text = _news
		_hint.add_theme_color_override("font_color", UITheme.GOLD)
	elif _choosing_slot:
		_hint.text = "All slots are full: tap the slot to replace."
		_hint.add_theme_color_override("font_color", UITheme.CYAN)
	elif Game.state.skills.is_empty():
		_hint.text = "No skills yet: summon them with Scrolls in the Shop."
		_hint.add_theme_color_override("font_color", UITheme.DIM)
	else:
		_hint.visible = false


## "7.0s cooldown" (cut by cooldown reduction `cdr`), or "passive" / "no cooldown" for skills without one.
static func cooldown_text(id: String, cdr: float) -> String:
	var cd: float = SkillDB.info(id)["cooldown"] * (1.0 - cdr)
	if cd <= 0.0:
		return "passive" if SkillDB.info(id)["kind"] == "passive" else "no cooldown"
	return "%.1fs" % cd


static func _num(v: float) -> String:
	return ("%.1f" % v) if fmod(v, 1.0) != 0.0 else "%d" % roundi(v)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
