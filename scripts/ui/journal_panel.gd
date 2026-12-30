class_name JournalPanel
extends VBoxContainer
## "Past pages" (a dialog from the top bar), the journal: a month calendar where each day has a notch lit for every task toward its
## chest. Tap a day to read its log, add tasks you forgot, or take out mistakes with the quill.

const CELL := Vector2(84, 64)
const NAME_MAX := 38 ## Letters of a task's name in the list to add from, which grows with the longest.
const NOTCHES := 52.0 ## The width of a day's row of them.

var _year := 0
var _month := 0
var _selected := ""
var _today := ""
var _title: Label
var _sum: Label ## The month in a line.
var _next: Button
var _grid: GridContainer
var _day_title: Label
var _event: Label ## The name of the day's event, in front of its count...
var _event_icon: TextureRect ## ...after its picture, on the holiday itself.
var _day_sum: Label
var _chest: TextureRect ## Beside the day's count once its chest was opened.
var _fireside: Button ## The scroll beside the day's title, when it has a Fireside to read.
var _edit: Button
var _editing := false ## The day's tasks have a cross to take them out.
var _day_list: VBoxContainer
var _add: MenuButton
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
	head.add_child(UITheme.flat_icon_button("previous", "Month before", Vector2(84, 68), _shift_month.bind(-1)))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	_title = UITheme.label("", 28)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(_title)
	_sum = UITheme.label("", 22, UITheme.DIM)
	_sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(_sum)
	_next = UITheme.flat_icon_button("next", "Month after", Vector2(84, 68), _shift_month.bind(1))
	head.add_child(_next)

	var center := CenterContainer.new()
	add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	center.add_child(_grid)

	var detail := PanelContainer.new()
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_stylebox_override("panel", UITheme.row(14))
	add_child(detail)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 8)
	detail.add_child(dbox)
	var day_row := HBoxContainer.new()
	day_row.custom_minimum_size.y = 64 # the icons' height, so their coming and going moves nothing
	dbox.add_child(day_row)
	var day_names := VBoxContainer.new()
	day_names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	day_names.alignment = BoxContainer.ALIGNMENT_CENTER
	day_names.add_theme_constant_override("separation", 0)
	day_row.add_child(day_names)
	_day_title = UITheme.label("", 24, UITheme.GOLD)
	day_names.add_child(_day_title)
	var sum_row := HBoxContainer.new()
	sum_row.add_theme_constant_override("separation", 8)
	day_names.add_child(sum_row)
	_event_icon = TextureRect.new()
	_event_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sum_row.add_child(_event_icon)
	_event = UITheme.label("", 22, UITheme.EXP)
	sum_row.add_child(_event)
	_day_sum = UITheme.label("", 22, UITheme.DIM)
	sum_row.add_child(_day_sum)
	_chest = TextureRect.new()
	_chest.texture = UITheme.nav_icon("chest_ready", 2)
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sum_row.add_child(_chest)
	_fireside = UITheme.flat_icon_button("fireside", "Last Light", Vector2(84, 64),
		func(): FiresideDialog.open(self, _selected), 2)
	day_row.add_child(_fireside)
	_edit = UITheme.flat_icon_button("edit", "Edit this day", Vector2(72, 64),
		func(): _editing = not _editing; _refresh_day(), 2)
	day_row.add_child(_edit)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dbox.add_child(scroll)
	_day_list = VBoxContainer.new()
	_day_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_day_list)
	_add = _choices("+ Add a task")
	_add.get_popup().id_pressed.connect(func(i: int): Game.log_task(_add_ids[i], _selected, true))
	dbox.add_child(_add)

	var backup := HBoxContainer.new()
	backup.add_theme_constant_override("separation", 12)
	add_child(backup)
	backup.add_child(_choices("Back up", [["Save to a file", _save_file, true], ["Copy as text", _copy_backup, false]]))
	backup.add_child(_choices("Restore", [["From a file", _pick_file, true], ["From copied text", _restore_copied, false]]))

	Game.journal_changed.connect(refresh)
	refresh()


## Rolls over to the new day if Past pages stays open past midnight, or today would be a day to come.
func _process(_delta: float) -> void:
	if DayKey.today() != _today:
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
	_clear(_grid)
	for wd in ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]:
		var l := UITheme.label(wd, 16, UITheme.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(CELL.x, 0)
		_grid.add_child(l)
	var first := "%04d-%02d-01" % [_year, _month]
	for i in DayKey.weekday(first):
		_grid.add_child(Control.new())
	_today = DayKey.today()
	var tasks := 0
	var full := 0
	for day in DayKey.days_in_month(_year, _month):
		var key := "%04d-%02d-%02d" % [_year, _month, day + 1]
		_grid.add_child(_day_cell(key, day + 1, _today))
		tasks += Game.journal.count_on(key)
		full += int(Game.journal.count_on(key) >= Journal.DAILY_GOAL)
	_sum.text = "Nothing logged" if tasks == 0 else "%s · %s" % [_count(tasks, "task"), _count(full, "full day")]
	var last := _today
	for day: String in Game.journal.logs: # one logged while the phone's clock was wrong can still be reached
		if day > last and Game.journal.count_on(day) > 0:
			last = day
	_next.disabled = first.left(7) >= last.left(7)
	_next.modulate.a = 0.25 if _next.disabled else 1.0
	_refresh_day()


static func _count(n: int, what: String) -> String:
	return "%d %s%s" % [n, what, "" if n == 1 else "s"]


## Takes the children out at once: left in until they're freed, they'd count beside the new ones and stretch
## the pop-up for good.
static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## A day: its number over a notch for each task toward the chest, all gold once it's full. A day to come is only its number, and
## can be tapped only to read what its event is. The days around a holiday have its border, and the holiday itself its picture too.
func _day_cell(key: String, day: int, today: String) -> Button:
	var count := Game.journal.count_on(key)
	var full := count >= Journal.DAILY_GOAL
	var b := Button.new()
	b.custom_minimum_size = CELL
	b.focus_mode = Control.FOCUS_NONE
	var to_come := key > today and count == 0
	var theme := Wardrobe.theme(key)
	b.disabled = to_come and theme == ""
	# Only the day on show and today have a frame.
	var framed := key == _selected or key == today
	var tint := UITheme.GOLD if full else Color.WHITE
	var strength := 0.14 if full else 0.055 if count > 0 else 0.015
	for state in [["normal", 0.0], ["hover", 0.04], ["pressed", 0.08]]:
		var face := Color("16181c").lerp(tint, strength + state[1])
		var style := UITheme.row(0, tint, strength + state[1])
		if framed:
			style = UITheme.box(face, Color("f4ecd8") if key == _selected else UITheme.CYAN, 2, 4, 0)
			if theme != "": # round the holiday's border, in the gap between two days
				style = style.duplicate()
				style.set_expand_margin_all(6)
		b.add_theme_stylebox_override(state[0], style)
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	if theme != "":
		var border := TextureRect.new()
		border.texture = load("res://assets/sprites/ui/day_%s.png" % theme)
		border.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		border.size = CELL
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.modulate.a = 0.5 if to_come else 1.0
		b.add_child(border)
	var number := UITheme.label(str(day), 24, UITheme.GOLD.lightened(0.2) if full else UITheme.TEXT if count > 0 else UITheme.DIM.darkened(0.25))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.size = Vector2(CELL.x, CELL.y - (0.0 if to_come else 16.0))
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(number)
	if to_come:
		number.modulate.a = 0.5
	else:
		var notches := NotchBar.new(Journal.DAILY_GOAL, UITheme.GOLD)
		notches.gap = 1.0
		notches.filled = count
		notches.position = Vector2((CELL.x - NOTCHES) / 2.0, CELL.y - 21.0)
		notches.size = Vector2(NOTCHES, 11.0)
		b.add_child(notches)
	if Talk.holiday(key) != "":
		var icon := TextureRect.new()
		icon.texture = UITheme.nav_icon("day_" + Talk.holiday(key), 2)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(CELL.x - 38.0, 10.0)
		number.position.x = -13.0 # beside it
		b.add_child(icon)
	b.pressed.connect(func():
		_selected = key
		_editing = false
		refresh())
	return b


func _refresh_day() -> void:
	var j := Game.journal
	var ids := j.done_on(_selected)
	var d := _selected
	_day_title.text = "%s, %s %d" % [LedgerPanel._weekday_name(DayKey.weekday(d)),
		LedgerPanel._month_name(d.substr(5, 2).to_int()), d.substr(8, 2).to_int()]
	var to_come := d > _today and ids.is_empty()
	_event.text = Wardrobe.event_name(d)
	_event.visible = _event.text != ""
	_event_icon.visible = Talk.holiday(d) != ""
	if _event_icon.visible:
		_event_icon.texture = UITheme.nav_icon("day_" + Talk.holiday(d), 2)
	_day_sum.text = "Still to come" if to_come else "Nothing logged" if ids.is_empty() else _count(ids.size(), "task")
	_chest.visible = j.chests.has(d)
	_fireside.visible = j.firesides.has(d)
	_editing = _editing and not ids.is_empty()
	_edit.visible = not ids.is_empty()
	_edit.modulate = Color.WHITE if _editing else Color(1, 1, 1, 0.6)
	_clear(_day_list)
	for id in ids:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 48
		row.add_theme_constant_override("separation", 12)
		row.add_child(UpgradeRow.pixel_picture(_icon_of(id), 32))
		var l := UITheme.label(j.task_name(id), 24)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(l)
		if _editing:
			row.add_child(UITheme.flat_icon_button("remove", "Remove", Vector2(72, 48),
				func(): Game.log_task(id, _selected, false), 2))
		_day_list.add_child(row)

	_add_ids = j.active_ids().filter(func(id): return not j.is_done(id, _selected))
	var menu := _add.get_popup()
	menu.clear()
	for i in _add_ids.size():
		var task := j.task_name(_add_ids[i])
		menu.add_icon_item(_icon_of(_add_ids[i]), task if task.length() <= NAME_MAX else task.left(NAME_MAX - 1) + "…", i)
	_add.disabled = _add_ids.is_empty() or to_come


func _icon_of(id: String) -> Texture2D:
	var cat: String = Game.journal.tasks[id]["category"] if Game.journal.tasks.has(id) else "personal"
	return load("res://assets/sprites/icons/%s.png" % Journal.CATEGORIES[cat][2])


## A quiet button that opens a short list: [text, what it does, whether it needs the phone's file picker].
func _choices(text: String, list := []) -> MenuButton:
	var b := MenuButton.new()
	b.text = text
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "QuietButton"
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 60)
	var menu := b.get_popup()
	menu.add_theme_font_size_override("font_size", 26)
	menu.add_theme_constant_override("v_separation", 20)
	for i in list.size():
		menu.add_item(list[i][0], i)
		menu.set_item_disabled(i, list[i][2] and not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE))
	if not list.is_empty():
		menu.id_pressed.connect(func(i: int): list[i][1].call())
	return b


func _backup_text() -> String:
	return JSON.stringify(Game.journal.to_dict())


func _copy_backup() -> void:
	DisplayServer.clipboard_set(_backup_text())
	Game.toast.emit("Ledger backup copied. Paste it somewhere safe.", UITheme.CYAN)


## Asks the phone where to keep the backup (Downloads, a cloud drive...) and writes it there.
func _save_file() -> void:
	DisplayServer.file_dialog_show("Save the Ledger", "", "knightly-ledger-%s.json" % DayKey.today(), false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["*.json;Ledger backup;application/json"],
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				save_to(paths[0]))


func save_to(path: String) -> void:
	if SaveFile.export_text(path, _backup_text()):
		Game.toast.emit("Ledger saved to a file.", UITheme.CYAN)
	else:
		_complain("The file couldn't be saved. Try another folder.")


## Any file can be picked: a phone doesn't always know a backup it was sent is JSON.
func _pick_file() -> void:
	DisplayServer.file_dialog_show("Open a Ledger backup", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, [],
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				confirm_restore(SaveFile.import_text(paths[0]), "That file isn't a Ledger backup."))


func _restore_copied() -> void:
	confirm_restore(DisplayServer.clipboard_get(), "The clipboard doesn't hold a Ledger backup.")


## Says what's in a backup and asks before it replaces everything; `wrong` is said if it isn't one.
func confirm_restore(text: String, wrong: String) -> void:
	var data := Game.read_backup(text)
	if data.is_empty():
		_complain(wrong)
		return
	var d := ConfirmationDialog.new()
	d.ok_button_text = "Replace"
	UITheme.frame_dialog(d, "Restore backup",
		"The backup holds %d tasks and %d logged days. Replace your whole Ledger, past pages included, with it?" % [
			data["tasks"].size(), data["logs"].size()])
	d.confirmed.connect(func():
		if Game.restore_journal(text):
			Game.toast.emit("Ledger restored.", UITheme.CYAN)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


func _complain(text: String) -> void:
	Game.toast.emit(text, UITheme.CRIMSON.lightened(0.3))
