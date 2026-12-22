class_name TodayPanel
extends VBoxContainer
## "Today" tab: the daily checklist of suggested tasks (learned from your history)
## and the daily-goal chest. Balances show in the top bar. `compact` (the home pane, under the
## skills): the chest progress on one line, only the next few unchecked tasks, a line each, and
## "All tasks" opens the Today tab (show_all_pressed).

signal show_all_pressed

const TASK_COLUMN := 600.0 ## Narrowest a column of task rows gets before the list goes back to fewer columns.
const COMPACT_ROWS := 3 ## Tasks the home pane shows on a phone; a taller pane fits more.
const COMPACT_ROW := 58.0
const COMPACT_GAP := 6.0
const ROW := 80.0
var compact := false
var _date: Label
var _goal_bar: ProgressBar
var _goal_label: Label
var _chest: Button
var _list: ReflowGrid ## One column on a phone, two on a wide screen.
var _show_all: Button
var _scroll: ScrollContainer
var _fits := COMPACT_ROWS ## compact: the rows the list has room for.
var _all := false
var _today := ""


func _init(compact_mode := false) -> void:
	compact = compact_mode


func _ready() -> void:
	name = "TodayCompact" if compact else "Today"
	add_theme_constant_override("separation", 12)

	# The date, then the daily goal with its chest.
	var bar_side: Container = VBoxContainer.new()
	if not compact:
		var head := PageHeader.new()
		_date = head.add_title("")
		add_child(head)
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
	_goal_bar = ProgressBar.new()
	_goal_bar.custom_minimum_size = Vector2(0, 12)
	_goal_bar.show_percentage = false
	_goal_bar.max_value = Journal.DAILY_GOAL
	_goal_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	bar_side.add_child(_goal_bar)
	_chest = UITheme.accent(UITheme.button("Open chest", 22))
	_chest.custom_minimum_size = Vector2(170, 56)
	_chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chest.pressed.connect(Game.claim_chest)
	header.add_child(_chest)

	# Checklist.
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if compact:
		scroll.resized.connect(_refit)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = ReflowGrid.new(TASK_COLUMN)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", COMPACT_GAP if compact else 8.0)
	scroll.add_child(_list)
	if compact:
		_list.columns_changed.connect(func(_c): refresh())

	# One main button in the middle, a quiet one beside it.
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	add_child(footer)
	_show_all = UITheme.button("", 22)
	_show_all.custom_minimum_size = Vector2(220, 60)
	if compact:
		_show_all.pressed.connect(show_all_pressed.emit)
	else:
		_show_all.pressed.connect(func(): _all = not _all; refresh())
	footer.add_child(_show_all)
	var new_task := UITheme.accent(UITheme.button("+ New task", 24))
	new_task.custom_minimum_size = Vector2(240, 60)
	new_task.pressed.connect(func(): TaskEditor.open(self, "", "", DayKey.today()))
	footer.add_child(new_task)

	Game.journal_changed.connect(refresh)
	refresh()


func _process(_delta: float) -> void:
	# Roll over to the new day if the app stays open past midnight.
	if _today != "" and DayKey.today() != _today:
		refresh()


func refresh() -> void:
	var j := Game.journal
	_today = DayKey.today()
	var d := Time.get_datetime_dict_from_system()
	if _date:
		_date.text = "%s, %s %d" % [_weekday_name(d["weekday"]), _month_name(d["month"]), d["day"]]
	var count := j.count_on(_today)
	_goal_bar.value = mini(count, Journal.DAILY_GOAL)
	# The chest's button is there only when there's a chest to open.
	var claimed: bool = j.chests.has(_today)
	_chest.visible = not claimed and count >= Journal.DAILY_GOAL
	if claimed:
		_goal_label.text = "%d done today · chest claimed ✓" % count
	elif _chest.visible:
		_goal_label.text = "%d done today · chest ready!" % count
	else:
		_goal_label.text = "%d of %d tasks for today's chest" % [count, Journal.DAILY_GOAL]

	for c in _list.get_children():
		c.queue_free()
	var ids: Array = j.active_ids() if _all else j.suggestions(_today)
	if not _all:
		# Tasks done today but not suggested (e.g. archived later) still show.
		for id in j.done_on(_today):
			if not id in ids:
				ids.append(id)
	# Unchecked first, finished ones sink to the bottom.
	var todo := ids.filter(func(id): return not j.is_done(id, _today))
	var done := ids.filter(func(id): return j.is_done(id, _today))
	var shown: Array = todo.slice(0, shown_limit()) if compact else todo + done
	for id in shown:
		_list.add_child(_task_row(id))
	if compact and shown.is_empty() and not ids.is_empty():
		_list.add_child(UITheme.label("All of today's suggestions done ✓", 20, UITheme.GOOD))
	if ids.is_empty():
		var empty := UITheme.label("Nothing suggested yet. Tap \"All tasks\" or add a new one.", 20, UITheme.DIM)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL # or the grid gives it a 1 px column
		_list.add_child(empty)
	_show_all.text = "Suggested only" if _all else "All tasks (%d)" % j.active_ids().size()


## compact: how many tasks to show: as many rows as fit, at least COMPACT_ROWS' worth on a phone.
func shown_limit() -> int:
	return maxi(_fits, 1) * maxi(_list.columns, 1)


func _refit() -> void:
	var fits := int((_scroll.size.y + COMPACT_GAP) / (COMPACT_ROW + COMPACT_GAP))
	if fits != _fits and fits > 0:
		_fits = fits
		refresh()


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
	row.custom_minimum_size = Vector2(0, COMPACT_ROW if compact else ROW)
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
	h.offset_left = 12
	h.offset_right = -16 if compact else 0
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)

	# The check box is its own touch target: the only place a done task can be unchecked.
	var check_box := Button.new()
	check_box.focus_mode = Control.FOCUS_NONE
	check_box.custom_minimum_size = Vector2(42, 42) if compact else Vector2(52, 52)
	check_box.icon = UITheme.nav_icon("check", 2) if done else null
	check_box.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	check_box.expand_icon = false
	var box_border: Color = UITheme.GOOD.darkened(0.4) if done else UITheme.DIM.darkened(0.3)
	var box_bg := Color("0b0c10")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		check_box.add_theme_stylebox_override(state, UITheme.box(box_bg.lightened(0.08) if state.ends_with("pressed") else box_bg, box_border, 2, 6, 0))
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
	var sub_parts := ["%s · %s" % [info[0], Journal.TIERS[t["tier"]]]]
	var streak := j.streak(id, _today)
	if streak >= 2:
		sub_parts.append("🔥 %d days" % streak)
	if t["pinned"]:
		sub_parts.append("📌")
	if not compact: # one line a task on the home pane
		text.add_child(UITheme.label("  ".join(sub_parts), 22, UITheme.DIM.darkened(0.15)))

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

	if compact:
		return row
	var edit := UITheme.flat_icon_button("edit", "Edit", Vector2(68, ROW), func(): TaskEditor.open(self, id), 2)
	edit.modulate.a = 0.7
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(edit)
	return row


static func _weekday_name(i: int) -> String:
	return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][i]


static func _month_name(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August",
		"September", "October", "November", "December"][m - 1]
