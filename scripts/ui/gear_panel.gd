class_name GearPanel
extends VBoxContainer
## "Gear" tab: pick a slot, browse its 36-item collection (one row per grade),
## and Equip / Enhance / Merge / Awaken the selected item.

var _slot := "weapon"
var _rank := 0
var _slot_buttons := {}
var _cells: Array[ItemCell] = []

var _d_icon: TextureRect
var _d_name: Label
var _d_info: Label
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

	add_child(_build_detail())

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

	Game.changed.connect(refresh)
	Game.look_changed.connect(_follow_equipped)
	_select_slot("weapon")


## After a summon or reset, jump to the equipped item if the selection isn't owned.
func _follow_equipped() -> void:
	if not Game.state.items.has(GearDB.item_id(_slot, _rank)):
		_rank = maxi(Game.state.equipped[_slot], 0)
	refresh()


func _build_detail() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.BORDER, 1, 6, 10))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_d_icon = TextureRect.new()
	_d_icon.custom_minimum_size = Vector2(96, 96)
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_d_icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	_d_name = UITheme.label("", 24)
	_d_info = UITheme.label("", 22, UITheme.DIM)
	text.add_child(_d_name)
	text.add_child(_d_info)
	# The four actions in one row under the text, so the card stays short and the
	# collection below keeps room on short screens.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	_equip = _detail_button("Equip", _do_equip)
	_enhance = _detail_button("Enhance", _do_enhance, true)
	_enhance.icon = load("res://assets/sprites/icons/ingot.png") # paid with Ingots
	_enhance.add_theme_constant_override("icon_max_width", 28)
	_merge = _detail_button("Merge 5→1", _do_merge)
	_awaken = _detail_button("Awaken", _do_awaken)
	for b in [_equip, _enhance, _merge, _awaken]:
		buttons.add_child(b)
	return panel


func _detail_button(text: String, action: Callable, repeat := false) -> Button:
	var b := UITheme.button(text, 22)
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if repeat:
		UITheme.hold_repeat(b, action)
	else:
		b.pressed.connect(action)
	return b


func _select_slot(slot: String) -> void:
	_slot = slot
	var eq: int = Game.state.equipped[slot]
	_rank = maxi(eq, 0)
	refresh()


func _select_rank(rank: int) -> void:
	_rank = rank
	refresh()


func _do_equip() -> void:
	if Armory.equip(Game.state, _slot, _rank):
		Sound.play("equip")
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
	var s := Game.state
	for slot in GearDB.SLOTS:
		var b: Button = _slot_buttons[slot]
		b.set_pressed_no_signal(slot == _slot)
		var eq: int = s.equipped[slot]
		b.icon = load("res://assets/sprites/icons/gear/%s_%d.png" % [slot, Balance.grade_of(maxi(eq, 0))]) if eq >= 0 else null
	for i in _cells.size():
		_cells[i].show_item(s, _slot, i)
		_cells[i].selected = i == _rank

	var id := GearDB.item_id(_slot, _rank)
	var it = s.items.get(id)
	var stat_label: String = GearDB.STAT_LABELS[GearDB.SLOT_STAT[_slot]]
	_d_icon.texture = load("res://assets/sprites/icons/gear/%s_%d.png" % [_slot, Balance.grade_of(_rank)])
	_d_name.text = GearDB.item_name(_slot, _rank)
	_d_name.add_theme_color_override("font_color", GearDB.grade_color(_rank))
	if it == null:
		_d_icon.modulate = Color(0, 0, 0, 0.7)
		_d_info.text = "%s %s\nNot found yet.\nSummon or merge to unlock.\nEquipped: +%s%% %s" % [
			GearDB.grade_name(_rank), GearDB.stars(_rank),
			_pct(Balance.item_effect(_rank, 0)), stat_label]
		for b in [_equip, _enhance, _merge, _awaken]:
			b.disabled = true
		_enhance.text = "Enhance"
		_awaken.text = "Awaken"
		return
	_d_icon.modulate = Color.WHITE
	var lvl: int = it["level"]
	var aw: int = it.get("awaken", 0)
	var max_lvl := Balance.item_max_level(_rank, aw)
	var effect := Armory.effect_of(s, _slot, _rank)
	_d_info.text = "%s %s%s · Lv %d/%d\nEquipped: +%s%% %s\nOwned: +%s%% %s (always on)\nCopies: %d (merge %d · awaken %s)" % [
		GearDB.grade_name(_rank), GearDB.stars(_rank), ("  ✦%d" % aw) if aw > 0 else "", lvl, max_lvl,
		_pct(effect), stat_label, _pct(effect * Balance.OWNED_EFFECT_RATIO), stat_label,
		it["count"], Balance.MERGE_COST, str(Balance.awaken_cost(aw)) if aw < Balance.AWAKEN_MAX else "max"]
	var equipped: bool = s.equipped[_slot] == _rank
	_equip.text = "Equipped" if equipped else "Equip"
	_equip.disabled = equipped
	if lvl >= max_lvl:
		_enhance.text = "Max level"
	else:
		_enhance.text = "Enhance %d" % Balance.enhance_cost(_rank, lvl)
	_enhance.disabled = not Armory.can_enhance(s, _slot, _rank)
	_merge.disabled = not Armory.can_merge(s, _slot, _rank)
	if aw >= Balance.AWAKEN_MAX:
		_awaken.text = "Fully awakened"
	else:
		_awaken.text = "Awaken ✦%d" % (aw + 1)
	_awaken.disabled = not Armory.can_awaken(s, _slot, _rank)


static func _pct(v: float) -> String:
	return Stats.short(v) if v >= 1000.0 else ("%.1f" % v if v < 100.0 else "%d" % roundi(v))
