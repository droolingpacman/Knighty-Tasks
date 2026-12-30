class_name TechniquesPanel
extends VBoxContainer
## Skills › Techniques: the Forms he fights with on top, one slot for each row and a set of them for Farming and for Bosses, and
## the three paths below, bought with Scrolls. A phone shows one path at a time, picked with the tabs; a wide screen all three.

const SLOT := 64 ## The Forms' pictures, at 2x.
const NOTCHES := 5 ## Of five levels each.
const PATH_WIDTH := 380.0 ## All three paths show once each has this much room.

var _boss := false ## The Forms on show are the Bosses set's.
var _path := "steel" ## The path a phone shows.
var _wide := false
var _sets: Array[Button] = []
var _slab: BoxContainer
var _slots: Array[Dictionary] = [] ## Per row: {"button", "picture", "name", "dot"}.
var _tabs: HBoxContainer
var _tab_buttons := {} ## path -> Button
var _columns := {} ## path -> VBoxContainer
var _heads := {} ## path -> the Label of its levels, in its heading on a wide screen
var _rows := {} ## Technique id -> UpgradeRow
var _picker: FormPicker


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(_build_forms())
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var paths := ReflowGrid.new(PATH_WIDTH, 3)
	paths.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paths.add_theme_constant_override("h_separation", 16)
	paths.all_or_one = true
	paths.columns_changed.connect(func(n: int): _set_wide(n == Techniques.PATHS.size()))
	scroll.add_child(paths)
	for path in Techniques.PATHS:
		_tabs.add_child(_path_tab(path))
		paths.add_child(_path_column(path))
	_picker = FormPicker.new()
	_picker.picked.connect(_pick)
	add_child(_picker)
	Game.changed.connect(refresh)
	_set_wide(false)


func _build_forms() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.row(12, UITheme.GOLD, 0.06))
	_slab = BoxContainer.new()
	_slab.add_theme_constant_override("separation", 10)
	panel.add_child(_slab)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_slab.add_child(head)
	var title := UITheme.title("Forms", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size.x = 110
	head.add_child(title)
	for set_name in ["Farming", "Bosses"]:
		var b := UITheme.button(set_name, 22)
		UITheme.pick(b)
		b.custom_minimum_size = Vector2(150, 56)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(show_set.bind(set_name == "Bosses"))
		head.add_child(b)
		_sets.append(b)
	var slots := HBoxContainer.new()
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slab.add_child(slots)
	for row in Techniques.ROWS.size():
		slots.add_child(_slot(row))
	return panel


## A row's slot: the Form picked in it, and its name. A tap shows the row's three.
func _slot(row: int) -> Control:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sound.play("click")
		_picker.open(row, _boss))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(frame)
	var picture := UpgradeRow.pixel_picture(null, SLOT)
	frame.add_child(picture)
	var lock := TextureRect.new()
	lock.texture = UITheme.nav_icon("lock")
	lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(lock)
	var sign := UITheme.label("", 34, UITheme.DIM) # a plus
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(sign)
	var dot := TextureRect.new()
	dot.texture = UITheme.nav_icon("alert", 2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size_flags_horizontal = Control.SIZE_SHRINK_END
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_child(dot)
	var title := UITheme.label("", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	box.add_child(title)
	b.custom_minimum_size = box.get_combined_minimum_size()
	b.custom_minimum_size.y = 114
	_slots.append({"button": b, "frame": frame, "picture": picture, "sign": sign, "lock": lock, "name": title, "dot": dot})
	return b


func _path_tab(path: String) -> Button:
	var b := UITheme.button("", 24)
	UITheme.pick(b)
	b.icon = Techniques.icon(Techniques.EMBLEMS[path])
	b.add_theme_constant_override("icon_max_width", 32)
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(show_path.bind(path))
	_tab_buttons[path] = b
	return b


func _path_column(path: String) -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	var color: Color = Techniques.PATHS[path][2]
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	column.add_child(head)
	head.add_child(UpgradeRow.pixel_picture(Techniques.icon(Techniques.EMBLEMS[path]), 32))
	head.add_child(UITheme.title(Techniques.PATHS[path][0], 26, color))
	var levels := UITheme.label("", 22, UITheme.DIM)
	head.add_child(levels)
	_heads[path] = levels
	for id in Techniques.ids_in_path(path):
		var row := UpgradeRow.new(Techniques.icon(id), Techniques.LIST[id]["name"], color, NOTCHES, "scrolls", _buy.bind(id))
		_rows[id] = row
		column.add_child(row)
	_columns[path] = column
	return column


## One path at a time, or all of them side by side with the Forms in one line above.
func _set_wide(wide: bool) -> void:
	_wide = wide
	_slab.vertical = not wide
	_tabs.visible = not wide
	for path in _columns:
		_heads[path].get_parent().visible = wide
	show_path(_path)


func show_path(path: String) -> void:
	_path = path
	for p in _columns:
		_columns[p].visible = _wide or p == path
	refresh()


## Shows the Farming set's Forms or the Bosses set's.
func show_set(boss: bool) -> void:
	_boss = boss
	refresh()


## The first Technique he can buy, for Vesper's guide, or the tab of its path while another one shows.
func guide_target(_what: String) -> Control:
	var here := Techniques.ids_in_path(_path) + Techniques.LIST.keys()
	for id in here:
		if Techniques.can_buy(Game.state, id):
			var path: String = Techniques.LIST[id]["path"]
			return _rows[id].buy if _wide or path == _path else _tab_buttons[path]
	var first: UpgradeRow = _rows[here[0]]
	return first.buy if first.buy.visible else first


func _buy(id: String) -> void:
	if Techniques.buy(Game.state, id):
		Sound.play("upgrade")
		Game.stats_changed()


func _pick(id: String) -> void:
	if Forms.pick(Game.state, id, _boss):
		Sound.play("equip")
		Game.stats_changed()


func refresh() -> void:
	if _picker == null:
		return
	var s := Game.state
	for i in _sets.size():
		_sets[i].set_pressed_no_signal(_boss == (i == 1))
	for row in _slots.size():
		_refresh_slot(row, s)
	for path in _tab_buttons:
		var levels := Techniques.path_levels(s, path)
		_heads[path].text = "Lv %d" % levels
		var b: Button = _tab_buttons[path]
		b.text = "%s %d" % [Techniques.PATHS[path][0], levels]
		b.set_pressed_no_signal(path == _path)
		for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, Techniques.PATHS[path][2] if path == _path else UITheme.DIM)
	for id in _rows:
		var row: UpgradeRow = _rows[id]
		var info: Dictionary = Techniques.LIST[id]
		var lvl := Techniques.level(s, id)
		var open := Techniques.row_open(s, info["row"])
		row.set_open(open)
		if not open:
			row.effect.text = Techniques.row_needs(s, info["row"])
			continue
		var maxed := Techniques.is_maxed(s, id)
		row.level.text = "%d/%d" % [lvl, info["max"]]
		row.effect.text = Techniques.effect_text(id, lvl) if maxed else \
			info["does"] % ("%s → %s" % [Techniques.amount_text(id, lvl).trim_suffix("%"), Techniques.amount_text(id, lvl + 1)])
		row.bar.filled = float(lvl) / info["max"] * NOTCHES
		row.set_price("" if maxed else str(Techniques.cost(s, id)), Techniques.can_buy(s, id))


func _refresh_slot(row: int, s: PlayerState) -> void:
	var slot := _slots[row]
	var open := Techniques.row_open(s, row)
	var id := Forms.picked(s, row, _boss) if open else ""
	slot["picture"].texture = Techniques.icon(id) if id != "" else null
	slot["frame"].add_theme_stylebox_override("panel", UpgradeRow.framed(UITheme.GOLD, id != ""))
	slot["sign"].text = "+" if open and id == "" else ""
	slot["lock"].visible = not open
	slot["name"].text = Forms.LIST[id]["name"] if id != "" else "Pick one" if open else \
		"At %s" % (Promotion.name_of(Techniques.ROWS[row]["rank"]) if s.rank < Techniques.ROWS[row]["rank"] else "%d levels" % Techniques.ROWS[row]["levels"])
	slot["name"].add_theme_color_override("font_color", UITheme.GOLD if id != "" else UITheme.TEXT if open else UITheme.DIM)
	slot["dot"].visible = open and id == ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
