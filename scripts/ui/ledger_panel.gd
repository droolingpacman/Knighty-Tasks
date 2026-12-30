class_name LedgerPanel
extends VBoxContainer
## "Ledger" tab: the daily checklist of suggested tasks (learned from your history)
## and the daily-goal chest.

const TASK_COLUMN := 600.0 ## Narrowest a column of task rows gets before the list goes back to fewer columns.
const ROW := 84.0 ## 48dp: a full tap.
var _date: Label
var _goal_bar: NotchBar
var _goal_label: Label
var _chest: Button
var _list: ReflowGrid ## One column on a phone, two on a wide screen.
var _scroll: ScrollContainer
var _footer: HBoxContainer
var _empty: VBoxContainer ## Invites the player to add a first task; takes the list's place while there are none.
var _show_all: Button
var _all := false
var _first: Control ## The first unchecked task's row, or null.
var _new_task: Button ## The New task button on show.
var _today := ""


func _ready() -> void:
	name = "Ledger"
	add_theme_constant_override("separation", 12)

	# The page's name and date, then the daily goal with its chest.
	var head := PageHeader.new("Ledger")
	_date = head.add_title("")
	_date.add_theme_color_override("font_color", UITheme.DIM)
	_date.add_theme_font_size_override("font_size", 24)
	add_child(head)
	var bar_side := VBoxContainer.new()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	header.custom_minimum_size.y = 56 # the chest button's height, so its coming and going moves nothing
	add_child(header)
	bar_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_side.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_side.add_theme_constant_override("separation", 6)
	header.add_child(bar_side)
	_goal_label = UITheme.label("", 22, UITheme.DIM)
	bar_side.add_child(_goal_label)
	_goal_bar = NotchBar.new(Journal.DAILY_GOAL, UITheme.GOLD)
	bar_side.add_child(_goal_bar)
	_chest = UITheme.accent(UITheme.button("Open chest", 22))
	_chest.name = "Chest"
	_chest.icon = UITheme.nav_icon("chest_ready")
	_chest.custom_minimum_size = Vector2(170, 56)
	_chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chest.pressed.connect(Game.claim_chest)
	header.add_child(_chest)

	# Checklist.
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = ReflowGrid.new(TASK_COLUMN)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_list)

	_empty = VBoxContainer.new()
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.alignment = BoxContainer.ALIGNMENT_CENTER
	_empty.add_theme_constant_override("separation", 12)
	add_child(_empty)
	_empty.add_child(_centered("Your ledger is empty", 28, UITheme.TEXT))
	_empty.add_child(_centered("Add the things you do: dishes, a walk, a day's work. "
		+ "Check one off when it's done and your knight earns something.", 22, UITheme.DIM))
	var first := _new_task_button()
	first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_empty.add_child(first)

	# One main button in the middle, a quiet one beside it.
	_footer = HBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer.add_theme_constant_override("separation", 16)
	add_child(_footer)
	_show_all = UITheme.button("", 22)
	_show_all.custom_minimum_size = Vector2(220, 60)
	_show_all.pressed.connect(func(): _all = not _all; refresh())
	_footer.add_child(_show_all)
	_footer.add_child(_new_task_button())

	Game.journal_changed.connect(refresh)
	# The order follows the time of day. It's brought up to date as the page opens or the player returns to the
	# app, never while it's being read: a row mustn't move from under a finger.
	visibility_changed.connect(func():
		if is_visible_in_tree():
			refresh())
	refresh()


func _new_task_button() -> Button:
	var b := UITheme.accent(UITheme.button("+ New task", 24))
	b.custom_minimum_size = Vector2(240, 60)
	b.pressed.connect(func(): TaskEditor.open(self, ""))
	return b


## For Vesper's guide: the chest, or the first task to check off, or New task while there's none.
func guide_target(what: String) -> Control:
	if what == "chest" and _chest.visible:
		return _chest
	return _first if is_instance_valid(_first) else _new_task


func _centered(text: String, font_size: int, color: Color) -> Label:
	var l := UITheme.label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _list != null:
		refresh()


func _process(_delta: float) -> void:
	# Roll over to the new day if the app stays open past midnight.
	if _today != "" and DayKey.today() != _today:
		refresh()


func refresh() -> void:
	var j := Game.journal
	_today = DayKey.today()
	var d := Time.get_datetime_dict_from_system()
	_date.text = " %s, %s %d" % [_weekday_name(d["weekday"]), _month_name(d["month"]), d["day"]]
	var count := j.count_on(_today)
	_goal_bar.filled = mini(count, Journal.DAILY_GOAL)
	# The chest's button is there only when there's a chest to open.
	var claimed: bool = j.chests.has(_today)
	_chest.visible = not claimed and count >= Journal.DAILY_GOAL
	# One crimson button at a time: while the chest waits, New task steps back.
	_footer.get_child(-1).theme_type_variation = &"" if _chest.visible else &"AccentButton"
	if claimed:
		_goal_label.text = "%d done today · chest claimed ✓" % count
	elif _chest.visible:
		_goal_label.text = "%d done today · chest ready!" % count
	else:
		_goal_label.text = "%d of %d tasks for today's chest" % [count, Journal.DAILY_GOAL]

	for c in _list.get_children():
		c.queue_free()
	var ids: Array = j.active_ids() if _all else j.suggestions(_today, DayKey.minute_now())
	if not _all:
		# Tasks done today but not suggested (e.g. archived later) still show.
		for id in j.done_on(_today):
			if not id in ids:
				ids.append(id)
	# Unchecked first, finished ones sink to the bottom.
	var todo := ids.filter(func(id): return not j.is_done(id, _today))
	var done := ids.filter(func(id): return j.is_done(id, _today))
	_first = null
	for id in todo + done:
		var row := _task_row(id)
		_list.add_child(row)
		if _first == null and not todo.is_empty():
			_first = row
	# No tasks at all: the invitation, with its own button, in place of the list and the footer.
	var blank := ids.is_empty() and j.active_ids().is_empty()
	_empty.visible = blank
	_scroll.visible = not blank
	_footer.visible = not blank
	_new_task = (_empty if blank else _footer).get_child(-1)
	if ids.is_empty():
		var empty := UITheme.label("Nothing suggested yet. Tap \"All tasks\" or add a new one.", 20, UITheme.DIM)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL # or the grid gives it a 1 px column
		_list.add_child(empty)
	_show_all.text = "Suggested only" if _all else "All tasks (%d)" % j.active_ids().size()


## What a tap does to a task's checked state. Checking works from anywhere on the
## row; unchecking only from the check box, so a stray tap can't undo a task.
static func tap_result(done: bool, on_box: bool) -> bool:
	return not done or not on_box


func _task_row(id: String) -> Control:
	var j := Game.journal
	var t: Dictionary = j.tasks[id]
	var done := j.is_done(id, _today)
	var info: Array = Journal.CATEGORIES[t["category"]]

	var row := Button.new()
	row.set_meta("no_ink", true) # for Lamplight
	row.custom_minimum_size = Vector2(0, ROW)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.focus_mode = Control.FOCUS_NONE
	var lift := 0.02 if done else 0.05
	row.add_theme_stylebox_override("normal", UITheme.row(0, Color.WHITE, lift))
	row.add_theme_stylebox_override("hover", UITheme.row(0, Color.WHITE, lift + 0.02))
	row.add_theme_stylebox_override("pressed", UITheme.row(0, UITheme.CYAN, 0.12))
	row.pressed.connect(func():
		if tap_result(done, false) != done:
			Game.log_task(id, _today, tap_result(done, false)))

	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 0
	h.offset_right = 0
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)

	# The check box is its own touch target: the only place a done task can be unchecked.
	var check_box := Button.new()
	check_box.focus_mode = Control.FOCUS_NONE
	check_box.custom_minimum_size = Vector2(84, ROW) # the drawn box is 52 px, the tap the row's full height
	check_box.icon = UITheme.nav_icon("check", 2) if done else null
	check_box.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	check_box.expand_icon = false
	var box_border: Color = UITheme.GOOD.darkened(0.4) if done else UITheme.DIM.darkened(0.3)
	var box_bg := Color("0b0c10")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var plate: StyleBoxTexture = UITheme.box(box_bg.lightened(0.08) if state.ends_with("pressed") else box_bg, box_border, 2, 6, 0).duplicate()
		plate.set_expand_margin_all(-16)
		check_box.add_theme_stylebox_override(state, plate)
	check_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	check_box.pressed.connect(func(): Game.log_task(id, _today, tap_result(done, true)))
	h.add_child(check_box)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -2)
	h.add_child(text)
	var title := UITheme.label(t["name"], 24, UITheme.DIM if done else UITheme.TEXT)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 6)
	text.add_child(facts)
	facts.add_child(UITheme.label("%s · %s" % [info[0], Journal.TIERS[t["tier"]]], 22, UITheme.DIM))
	var streak := j.streak(id, _today)
	if streak >= 2:
		facts.add_child(UITheme.label("·", 22, UITheme.DIM))
		facts.add_child(_mark("streak"))
		facts.add_child(UITheme.label("%d days" % streak, 22, UITheme.DIM))
	if t["pinned"]:
		facts.add_child(_mark("pin"))

	var reward := j.reward_for(id, _today)
	var amount: int = reward.values()[0]
	var paid: bool = id in j.paid.get(_today, [])
	var reward_label := UITheme.label("+%d" % amount, 22, UITheme.DIM if paid else UITheme.GOLD)
	reward_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(reward_label)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/%s.png" % info[2])
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate.a = 0.5 if paid else 1.0
	h.add_child(icon)

	var edit := UITheme.flat_icon_button("edit", "Edit", Vector2(68, ROW), func(): TaskEditor.open(self, id), 2)
	edit.modulate.a = 0.7
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(edit)
	return row


static func _mark(icon_name: String) -> TextureRect:
	var m := TextureRect.new()
	m.texture = UITheme.nav_icon(icon_name, 2)
	m.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


static func _weekday_name(i: int) -> String:
	return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][i]


static func _month_name(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August",
		"September", "October", "November", "December"][m - 1]
