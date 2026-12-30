class_name GearPanel
extends VBoxContainer
## "Gear" tab: pick a slot and browse its collection, one row of tiles per grade,
## locked items as dark silhouettes. Names and numbers live in the pop-up that opens when an item is tapped, with
## Equip / Enhance / Merge / Awaken.

var _slot := "weapon"
var _rank := 0 ## The item shown in the pop-up.
var _slot_buttons := {}
var _cells: Array[ItemCell] = []
const ROW_GAP := 48
const GRADE_ROW_WIDTH := Balance.TIERS_PER_GRADE * ItemCell.SIZE.x + (Balance.TIERS_PER_GRADE - 1) * ROW_GAP


var _dialog: DetailDialog
var _d_effect: Label
var _d_owned: Label
var _d_awaken: Label
var _merge_all_button: Button
var _best_button: Button
var _equip: Button
var _enhance: Button
var _merge: Button
var _awaken: Button


func _ready() -> void:
	name = "Gear"
	add_theme_constant_override("separation", 14)

	var slots := PageHeader.new()
	add_child(slots)
	for slot in GearDB.SLOTS:
		var b := slots.add_tab(GearDB.SLOT_NAMES[slot])
		b.pressed.connect(_select_slot.bind(slot))
		_slot_buttons[slot] = b


	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	# A grade per row on a phone; on a wide screen the grades sit side by side.
	var rows := ReflowGrid.new(GRADE_ROW_WIDTH)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("h_separation", ROW_GAP)
	rows.add_theme_constant_override("v_separation", 28)
	var inset := MarginContainer.new() # room for the first row's crests and red dots
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_top", 30)
	inset.add_child(rows)
	scroll.add_child(inset)
	var lines: Array[Control] = []
	rows.columns_changed.connect(func(n: int):
		for i in lines.size(): # a divider above each grade but those in the first row
			lines[i].visible = i + 1 >= n)
	for grade in Balance.GRADES.size():
		var group := VBoxContainer.new()
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group.add_theme_constant_override("separation", 28)
		rows.add_child(group)
		if grade > 0:
			var line := ColorRect.new()
			line.color = Color(UITheme.BORDER, 0.55)
			line.custom_minimum_size = Vector2(0, 2)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			group.add_child(line)
			lines.append(line)
		# A full-width strip, centered, so a part-filled row keeps its tiles in the columns.
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.custom_minimum_size.x = GRADE_ROW_WIDTH
		row.add_theme_constant_override("separation", ROW_GAP)
		group.add_child(row)
		for tier in Balance.TIERS_PER_GRADE:
			var cell := ItemCell.new()
			cell.pressed.connect(_select_rank.bind(grade * Balance.TIERS_PER_GRADE + tier))
			row.add_child(cell)
			_cells.append(cell)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	add_child(footer)
	var merge_all := UITheme.button("Merge All", 22)
	_merge_all_button = merge_all
	merge_all.custom_minimum_size = Vector2(220, 60)
	merge_all.pressed.connect(_merge_all)
	footer.add_child(merge_all)
	var best := UITheme.accent(UITheme.button("Equip Best", 24))
	_best_button = best
	best.custom_minimum_size = Vector2(240, 60)
	best.pressed.connect(_equip_best)
	footer.add_child(best)

	_build_dialog()
	Game.changed.connect(refresh)
	Game.look_changed.connect(refresh)
	_select_slot("weapon")


## The item pop-up: its effects, copies toward a merge, and the four actions.
func _build_dialog() -> void:
	_dialog = DetailDialog.new()
	_dialog.visibility_changed.connect(refresh)
	add_child(_dialog)
	_d_effect = _dialog.add_text(24, UITheme.TEXT, true)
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


## The tile of what's worn in the slot shown, for Vesper's guide; with nothing worn there, the way to the
## weapon, since a knight always has one.
func guide_target(_what: String) -> Control:
	var worn: int = Game.state.equipped[_slot]
	return _cells[worn] if worn >= 0 else _slot_buttons["weapon"]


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
	_merge_all_button.disabled = not GearDB.SLOTS.any(func(slot):
		return range(Balance.RANKS).any(func(rank): return Armory.can_merge(s, slot, rank)))
	_best_button.disabled = Armory.best_set(s) == s.equipped
	for i in _cells.size():
		_cells[i].show_item(s, _slot, i)
		_cells[i].selected = _dialog.visible and i == _rank
	_refresh_dialog()


func _icon_of(slot: String, rank: int) -> Texture2D:
	return GearDB.icon(slot, maxi(rank, 0))


func _stat_label() -> String:
	return GearDB.STAT_LABELS[GearDB.SLOT_STAT[_slot]]


func _refresh_dialog() -> void:
	var s := Game.state
	var it = s.items.get(GearDB.item_id(_slot, _rank))
	var grade := "%s %s" % [GearDB.grade_name(_rank), GearDB.stars(_rank)]
	if it == null:
		_dialog.set_head(_icon_of(_slot, _rank), GearDB.item_name(_slot, _rank), GearDB.grade_color(_rank),
			grade + " · Not found yet", UITheme.gear_border(_rank))
		_dialog.icon.modulate = Color(0, 0, 0, 0.7)
		_d_effect.text = "When equipped: +%s%% %s" % [_pct(Balance.item_effect(_rank, 0)), _stat_label()]
		_d_owned.text = "Summon it in the Shop, or merge copies of the tier below."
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
		"%s%s · Lv %d/%d%s" % [grade, (" ✦%d" % aw) if aw > 0 else "", lvl, max_lvl,
		" · Equipped" if equipped else ""], UITheme.gear_border(_rank))
	var effect := Armory.effect_of(s, _slot, _rank)
	_d_effect.text = "%s: +%s%% %s" % ["Equipped" if equipped else "When equipped", _pct(effect), _stat_label()]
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
		_enhance.text = "Enhance for %d" % Balance.enhance_cost(_rank, lvl)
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
