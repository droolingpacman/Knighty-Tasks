class_name GearPanel
extends VBoxContainer
## "Gear" tab: pick a slot, see what's equipped and browse the slot's 36-item
## collection (one row per grade). Tapping an item opens its pop-up with
## Equip / Enhance / Merge / Awaken.

var _slot := "weapon"
var _rank := 0 ## The item shown in the pop-up.
var _slot_buttons := {}
var _cells: Array[ItemCell] = []

var _summary: Button
var _summary_icon: TextureRect
var _summary_text: Label
var _dialog: DetailDialog
var _d_effect: Label
var _d_owned: Label
var _d_awaken: Label
var _equip: Button
var _enhance: Button
var _merge: Button
var _awaken: Button


func _ready() -> void:
	name = "Gear"
	add_theme_constant_override("separation", 8)

	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	add_child(slots)
	for slot in GearDB.SLOTS:
		var b := UITheme.button(GearDB.SLOT_NAMES[slot], 20)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 40)
		b.pressed.connect(_select_slot.bind(slot))
		slots.add_child(b)
		_slot_buttons[slot] = b

	add_child(_build_summary())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = Balance.TIERS_PER_GRADE + 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)
	for grade in Balance.GRADES.size():
		var gl := UITheme.outlined_label(Balance.GRADES[grade], 20, Color(Balance.GRADE_COLORS[grade]))
		gl.add_theme_constant_override("outline_size", 6)
		gl.custom_minimum_size = Vector2(112, 0)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(gl)
		for tier in Balance.TIERS_PER_GRADE:
			var cell := ItemCell.new()
			cell.pressed.connect(_select_rank.bind(grade * Balance.TIERS_PER_GRADE + tier))
			grid.add_child(cell)
			_cells.append(cell)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	add_child(footer)
	var merge_all := UITheme.button("Merge All", 22)
	merge_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merge_all.custom_minimum_size = Vector2(0, 64)
	merge_all.pressed.connect(_merge_all)
	footer.add_child(merge_all)
	var best := UITheme.accent(UITheme.button("Equip Best", 22))
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best.pressed.connect(_equip_best)
	footer.add_child(best)

	_build_dialog()
	Game.changed.connect(refresh)
	Game.look_changed.connect(refresh)
	_select_slot("weapon")


## One row with the slot's equipped item; tap it for the item's pop-up.
func _build_summary() -> Control:
	_summary = Button.new()
	_summary.custom_minimum_size = Vector2(0, 76)
	_summary.pressed.connect(func(): _select_rank(maxi(Game.state.equipped[_slot], 0)))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary.add_child(row)
	_summary_icon = TextureRect.new()
	_summary_icon.custom_minimum_size = Vector2(56, 56)
	_summary_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_summary_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_summary_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_summary_icon)
	_summary_text = UITheme.label("", 22)
	_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_summary_text.clip_text = true
	row.add_child(_summary_text)
	return _summary


## The item pop-up: its effects, copies toward a merge, and the four actions.
func _build_dialog() -> void:
	_dialog = DetailDialog.new()
	_dialog.visibility_changed.connect(refresh)
	add_child(_dialog)
	_d_effect = _dialog.add_text(24, UITheme.TEXT)
	_d_owned = _dialog.add_text()
	_dialog.add_bar()
	_d_awaken = _dialog.add_text()
	_equip = _dialog.add_action("Equip", _do_equip)
	_enhance = _dialog.add_action("Enhance", _do_enhance, true, true)
	_enhance.icon = load("res://assets/sprites/icons/ingot.png") # paid with Ingots
	_enhance.add_theme_constant_override("icon_max_width", 28)
	_merge = _dialog.add_action("Merge 5→1", _do_merge)
	_awaken = _dialog.add_action("Awaken", _do_awaken)


func _select_slot(slot: String) -> void:
	_slot = slot
	refresh()


## Opens the pop-up for an item of the current slot.
func _select_rank(rank: int) -> void:
	_rank = rank
	refresh()
	_dialog.show_for()


func _do_equip() -> void:
	if Armory.equip(Game.state, _slot, _rank):
		Sound.play("equip")
		_dialog.hide()
		Game.gear_changed()


func _do_enhance() -> void:
	if Armory.enhance(Game.state, _slot, _rank):
		Sound.play("upgrade")
		Game.stats_changed()


func _do_merge() -> void:
	if Armory.merge(Game.state, _slot, _rank):
		Sound.play("merge")
		Game.gear_changed()


func _do_awaken() -> void:
	if Armory.awaken(Game.state, _slot, _rank):
		Sound.play("awaken")
		Game.stats_changed()


func _merge_all() -> void:
	var total := 0
	for slot in GearDB.SLOTS:
		total += Armory.merge_all(Game.state, slot)
	if total > 0:
		Sound.play("merge")
		Game.gear_changed()


func _equip_best() -> void:
	Armory.equip_best(Game.state)
	Sound.play("equip")
	Game.gear_changed()


func refresh() -> void:
	if _dialog == null:
		return
	var s := Game.state
	for slot in GearDB.SLOTS:
		var b: Button = _slot_buttons[slot]
		b.set_pressed_no_signal(slot == _slot)
		var eq: int = s.equipped[slot]
		b.icon = _icon_of(slot, eq) if eq >= 0 else null
	for i in _cells.size():
		_cells[i].show_item(s, _slot, i)
		_cells[i].selected = _dialog.visible and i == _rank
	_refresh_summary()
	_refresh_dialog()


func _icon_of(slot: String, rank: int) -> Texture2D:
	return load("res://assets/sprites/icons/gear/%s_%d.png" % [slot, Balance.grade_of(maxi(rank, 0))])


func _stat_label() -> String:
	return GearDB.STAT_LABELS[GearDB.SLOT_STAT[_slot]]


func _refresh_summary() -> void:
	var s := Game.state
	var eq: int = s.equipped[_slot]
	if eq < 0:
		_summary_icon.texture = null
		_summary_text.text = "Nothing equipped: tap an item below."
		_summary_text.add_theme_color_override("font_color", UITheme.DIM)
		return
	_summary_icon.texture = _icon_of(_slot, eq)
	var it: Dictionary = s.items[GearDB.item_id(_slot, eq)]
	_summary_text.text = "%s  Lv %d  ·  +%s%% %s" % [GearDB.item_name(_slot, eq), it["level"],
		_pct(Armory.effect_of(s, _slot, eq)), _stat_label()]
	_summary_text.add_theme_color_override("font_color", GearDB.grade_color(eq).lightened(0.2))


func _refresh_dialog() -> void:
	var s := Game.state
	var it = s.items.get(GearDB.item_id(_slot, _rank))
	var grade := "%s %s" % [GearDB.grade_name(_rank), GearDB.stars(_rank)]
	if it == null:
		_dialog.set_head(_icon_of(_slot, _rank), GearDB.item_name(_slot, _rank), GearDB.grade_color(_rank),
			grade + "  ·  Not found yet")
		_dialog.icon.modulate = Color(0, 0, 0, 0.7)
		_d_effect.text = "Equipped: +%s%% %s" % [_pct(Balance.item_effect(_rank, 0)), _stat_label()]
		_d_owned.text = "Summon or merge copies of the tier below to unlock it."
		_dialog.set_bar(0, 0, "")
		_d_awaken.visible = false
		for b in [_equip, _enhance, _merge, _awaken]:
			b.visible = false
		return
	_dialog.icon.modulate = Color.WHITE
	for b in [_equip, _enhance, _merge, _awaken]:
		b.visible = true
	var lvl: int = it["level"]
	var aw: int = it.get("awaken", 0)
	var max_lvl := Balance.item_max_level(_rank, aw)
	var equipped: bool = s.equipped[_slot] == _rank
	_dialog.set_head(_icon_of(_slot, _rank), GearDB.item_name(_slot, _rank), GearDB.grade_color(_rank),
		"%s%s  ·  Lv %d/%d%s" % [grade, ("  ✦%d" % aw) if aw > 0 else "", lvl, max_lvl,
		"  ·  Equipped" if equipped else ""])
	var effect := Armory.effect_of(s, _slot, _rank)
	_d_effect.text = "Equipped: +%s%% %s" % [_pct(effect), _stat_label()]
	_d_owned.text = "Owned: +%s%% %s (always on)" % [_pct(effect * Balance.OWNED_EFFECT_RATIO), _stat_label()]
	var count: int = it["count"]
	var last := _rank >= Balance.RANKS - 1
	_dialog.set_bar(mini(count, Balance.MERGE_COST), Balance.MERGE_COST,
		("Copies %d" % count) if last else ("Copies %d/%d to merge into the next tier" % [count, Balance.MERGE_COST]))
	_d_awaken.visible = true
	if aw >= Balance.AWAKEN_MAX:
		_d_awaken.text = "Fully awakened"
	else:
		var cost := Balance.awaken_cost(aw)
		_d_awaken.text = "Awakening ✦%d costs %d %s and raises the level cap" % [aw + 1, cost,
			"copy" if cost == 1 else "copies"]

	_equip.text = "Equipped" if equipped else "Equip"
	_equip.disabled = equipped
	if lvl >= max_lvl:
		_enhance.text = "Max level"
	else:
		_enhance.text = "Enhance %d" % Balance.enhance_cost(_rank, lvl)
	_enhance.disabled = not Armory.can_enhance(s, _slot, _rank)
	_merge.disabled = not Armory.can_merge(s, _slot, _rank)
	_merge.visible = not last
	if aw >= Balance.AWAKEN_MAX:
		_awaken.text = "Fully awakened"
	else:
		_awaken.text = "Awaken ✦%d" % (aw + 1)
	_awaken.disabled = not Armory.can_awaken(s, _slot, _rank)


static func _pct(v: float) -> String:
	return Stats.short(v) if v >= 1000.0 else ("%.1f" % v if v < 100.0 else "%d" % roundi(v))
