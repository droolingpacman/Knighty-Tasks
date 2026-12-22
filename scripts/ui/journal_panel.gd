class_name JournalPanel
extends VBoxContainer
## "Past pages" (a dialog from the top bar), the journal: a month calendar where each day is shaded by how much you did.
## Tap a day to see its log, add tasks you forgot, or remove mistakes.

const CELL := Vector2(84, 64)

var _year := 0
var _month := 0
var _selected := ""
var _title: Label
var _grid: GridContainer
var _day_title: Label
var _day_list: VBoxContainer
var _add_pick: OptionButton
var _add: Button
var _add_ids: Array = []


func _ready() -> void:
	name = "Journal"
	add_theme_constant_override("separation", 12)
	var today := DayKey.today()
	_year = today.substr(0, 4).to_int()
	_month = today.substr(5, 2).to_int()
	_selected = today

	var head := HBoxContainer.new()
	add_child(head)
	var prev := UITheme.button("◀", 22)
	prev.custom_minimum_size = Vector2(76, 60)
	prev.theme_type_variation = "FlatIcon"
	prev.pressed.connect(_shift_month.bind(-1))
	head.add_child(prev)
	_title = UITheme.label("", 26)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_title)
	var next := UITheme.button("▶", 22)
	next.custom_minimum_size = Vector2(76, 60)
	next.theme_type_variation = "FlatIcon"
	next.pressed.connect(_shift_month.bind(1))
	head.add_child(next)

	var center := CenterContainer.new()
	add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	center.add_child(_grid)

	var detail := PanelContainer.new()
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_stylebox_override("panel", UITheme.row(14))
	add_child(detail)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 8)
	detail.add_child(dbox)
	_day_title = UITheme.label("", 21, UITheme.CYAN)
	dbox.add_child(_day_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dbox.add_child(scroll)
	_day_list = VBoxContainer.new()
	_day_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_day_list)
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 12)
	dbox.add_child(add_row)
	_add_pick = OptionButton.new()
	_add_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_pick.custom_minimum_size = Vector2(0, 64)
	_add_pick.fit_to_longest_item = false
	_add_pick.clip_text = true
	add_row.add_child(_add_pick)
	_add = UITheme.button("+ Add to day", 18)
	_add.custom_minimum_size = Vector2(170, 64)
	_add.pressed.connect(_add_selected)
	add_row.add_child(_add)

	var backup := HBoxContainer.new()
	backup.add_theme_constant_override("separation", 12)
	add_child(backup)
	var copy := UITheme.button("Copy backup", 18)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.theme_type_variation = "QuietButton"
	copy.custom_minimum_size = Vector2(0, 60)
	copy.pressed.connect(_copy_backup)
	backup.add_child(copy)
	var paste := UITheme.button("Restore from clipboard", 18)
	paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste.theme_type_variation = "QuietButton"
	paste.pressed.connect(_confirm_restore)
	backup.add_child(paste)

	Game.journal_changed.connect(refresh)
	refresh()


func _shift_month(dir: int) -> void:
	_month += dir
	if _month < 1:
		_month = 12
		_year -= 1
	elif _month > 12:
		_month = 1
		_year += 1
	refresh()


func refresh() -> void:
	_title.text = "%s %d" % [LedgerPanel._month_name(_month), _year]
	for c in _grid.get_children():
		c.queue_free()
	for wd in ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]:
		var l := UITheme.label(wd, 16, UITheme.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(CELL.x, 0)
		_grid.add_child(l)
	var first := "%04d-%02d-01" % [_year, _month]
	for i in DayKey.weekday(first):
		_grid.add_child(Control.new())
	var today := DayKey.today()
	for day in DayKey.days_in_month(_year, _month):
		var key := "%04d-%02d-%02d" % [_year, _month, day + 1]
		_grid.add_child(_day_cell(key, day + 1, today))
	_refresh_day()


func _day_cell(key: String, day: int, today: String) -> Button:
	var count := Game.journal.count_on(key)
	var b := Button.new()
	b.custom_minimum_size = CELL
	b.focus_mode = Control.FOCUS_NONE
	b.text = str(day)
	b.add_theme_font_size_override("font_size", 24)
	# Shade by how much got done: nothing, some, lots, goal met (gold number).
	var t := clampf(float(count) / Journal.DAILY_GOAL, 0.0, 1.0)
	var bg := UITheme.BG.lerp(UITheme.CRIMSON, t * 0.85) if count > 0 else UITheme.BG
	# Only the selected day and today have a frame.
	var framed := key == _selected or key == today
	var border := Color("f4ecd8") if key == _selected else UITheme.CYAN
	for state in [["normal", 0.0], ["hover", 0.08], ["pressed", 0.16]]:
		var face := bg.lightened(state[1])
		b.add_theme_stylebox_override(state[0], UITheme.box(face, border, 2, 4, 0) if framed
			else UITheme.row(0, face, 1.0))
	var ink := UITheme.TEXT if key <= today else UITheme.DIM.darkened(0.4)
	b.add_theme_color_override("font_color", UITheme.GOLD.lightened(0.2) if count >= Journal.DAILY_GOAL else ink)
	b.pressed.connect(func(): _selected = key; refresh())
	return b


func _refresh_day() -> void:
	var j := Game.journal
	var ids := j.done_on(_selected)
	var d := _selected
	var wd := LedgerPanel._weekday_name(DayKey.weekday(d))
	var label := "%s, %s %d" % [wd, LedgerPanel._month_name(d.substr(5, 2).to_int()), d.substr(8, 2).to_int()]
	_day_title.text = "%s · %d task%s%s" % [label, ids.size(), "" if ids.size() == 1 else "s",
		"  ·  chest ✓" if j.chests.has(d) else ""]
	for c in _day_list.get_children():
		c.queue_free()
	if ids.is_empty():
		_day_list.add_child(UITheme.label("Nothing logged.", 19, UITheme.DIM))
	for id in ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var cat: String = j.tasks[id]["category"] if j.tasks.has(id) else "personal"
		var icon := TextureRect.new()
		icon.texture = load("res://assets/sprites/icons/%s.png" % Journal.CATEGORIES[cat][2])
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var l := UITheme.label(j.task_name(id), 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(l)
		var remove := UITheme.flat_icon_button("remove", "Remove", Vector2(64, 52),
			func(): Game.log_task(id, _selected, false), 2)
		remove.modulate.a = 0.75
		row.add_child(remove)
		_day_list.add_child(row)

	_add_pick.clear()
	_add_ids = j.active_ids().filter(func(id): return not j.is_done(id, _selected))
	for id in _add_ids:
		_add_pick.add_item(j.task_name(id))
	if _add_ids.is_empty():
		_add_pick.text = "No tasks to add"
	_add_pick.disabled = _add_ids.is_empty() or _selected > DayKey.today()
	_add.disabled = _add_pick.disabled


func _add_selected() -> void:
	if _add_pick.disabled or _add_pick.selected < 0:
		return
	Game.log_task(_add_ids[_add_pick.selected], _selected, true)


func _copy_backup() -> void:
	DisplayServer.clipboard_set(JSON.stringify(Game.journal.to_dict()))
	Game.toast.emit("Ledger backup copied. Paste it somewhere safe.", UITheme.CYAN)


func _confirm_restore() -> void:
	var d := ConfirmationDialog.new()
	UITheme.frame_dialog(d, "Restore backup", "Replace your whole Ledger, past pages included, with the backup on the clipboard?")
	d.confirmed.connect(func():
		if not Game.restore_journal(DisplayServer.clipboard_get()):
			Game.toast.emit("Clipboard doesn't hold a Ledger backup.", UITheme.CRIMSON.lightened(0.3))
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()
