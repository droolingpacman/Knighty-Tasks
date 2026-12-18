class_name TodayPanel
extends VBoxContainer
## "Today" tab: the daily checklist. Suggested tasks (learned from your history),
## a quick-add box, the daily-goal chest, and your task-currency balances.

var _date: Label
var _goal_bar: ProgressBar
var _goal_label: Label
var _chest: Button
var _wallet: Label
var _input: LineEdit
var _matches: HBoxContainer
var _list: VBoxContainer
var _show_all: Button
var _all := false
var _today := ""


func _ready() -> void:
	name = "Today"
	add_theme_constant_override("separation", 8)

	# Date + daily goal + chest.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	add_child(header)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	header.add_child(left)
	_date = UITheme.label("", 26)
	left.add_child(_date)
	_goal_bar = ProgressBar.new()
	_goal_bar.custom_minimum_size = Vector2(0, 14)
	_goal_bar.show_percentage = false
	_goal_bar.max_value = Journal.DAILY_GOAL
	_goal_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	left.add_child(_goal_bar)
	_goal_label = UITheme.label("", 17, UITheme.DIM)
	left.add_child(_goal_label)
	_chest = UITheme.button("Chest", 20)
	_chest.custom_minimum_size = Vector2(150, 74)
	_chest.pressed.connect(Game.claim_chest)
	header.add_child(_chest)

	_wallet = UITheme.label("", 18, UITheme.DIM)
	add_child(_wallet)

	# Quick add.
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 8)
	add_child(add_row)
	_input = LineEdit.new()
	_input.placeholder_text = "Did something else? Type it…"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.custom_minimum_size = Vector2(0, 64)
	_input.add_theme_font_size_override("font_size", 24)
	_input.text_changed.connect(_on_typing)
	_input.text_submitted.connect(_on_submit)
	add_row.add_child(_input)
	var add := UITheme.accent(UITheme.button("Log it", 22))
	add.custom_minimum_size = Vector2(120, 64)
	add.pressed.connect(func(): _on_submit(_input.text))
	add_row.add_child(add)
	_matches = HBoxContainer.new()
	_matches.add_theme_constant_override("separation", 6)
	add_child(_matches)

	# Checklist.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	add_child(footer)
	_show_all = UITheme.button("", 20)
	_show_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show_all.custom_minimum_size = Vector2(0, 64)
	_show_all.pressed.connect(func(): _all = not _all; refresh())
	footer.add_child(_show_all)
	var new_task := UITheme.button("+ New task", 20)
	new_task.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_task.pressed.connect(func(): TaskEditor.open(self, "", "", DayKey.today()))
	footer.add_child(new_task)

	Game.journal_changed.connect(refresh)
	Game.changed.connect(_refresh_wallet)
	refresh()


func _process(_delta: float) -> void:
	# Roll over to the new day if the app stays open past midnight.
	if _today != "" and DayKey.today() != _today:
		refresh()


func refresh() -> void:
	var j := Game.journal
	_today = DayKey.today()
	var d := Time.get_datetime_dict_from_system()
	_date.text = "%s, %s %d" % [_weekday_name(d["weekday"]), _month_name(d["month"]), d["day"]]
	var count := j.count_on(_today)
	_goal_bar.value = mini(count, Journal.DAILY_GOAL)
	if j.chests.has(_today):
		_goal_label.text = "%d done today · chest claimed ✓" % count
		_chest.text = "Claimed"
		_chest.disabled = true
	elif count >= Journal.DAILY_GOAL:
		_goal_label.text = "%d done today · daily chest ready!" % count
		_chest.text = "Open\nchest!"
		_chest.disabled = false
		UITheme.accent(_chest)
	else:
		_goal_label.text = "%d/%d tasks for today's chest" % [count, Journal.DAILY_GOAL]
		_chest.text = "Chest\n%d/%d" % [count, Journal.DAILY_GOAL]
		_chest.disabled = true
	if _chest.disabled:
		_chest.theme_type_variation = ""
	_refresh_wallet()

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
	for id in todo + done:
		_list.add_child(_task_row(id))
	if ids.is_empty():
		var empty := UITheme.label("Nothing suggested yet. Tap \"Show all tasks\" or add one above.", 20, UITheme.DIM)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(empty)
	_show_all.text = "Show suggested only" if _all else "Show all tasks (%d)" % j.active_ids().size()


func _refresh_wallet() -> void:
	var parts := []
	for cat in Journal.CATEGORY_ORDER:
		var currency: String = Journal.CATEGORIES[cat][1]
		parts.append("%s %s" % [Journal.CURRENCY_NAMES[currency], Stats.short(Game.state.currencies[currency])])
	_wallet.text = " · ".join(parts)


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
	row.custom_minimum_size = Vector2(0, 82)
	row.focus_mode = Control.FOCUS_NONE
	var bg := UITheme.PANEL_LIGHT.darkened(0.25) if done else UITheme.PANEL_LIGHT
	row.add_theme_stylebox_override("normal", UITheme.box(bg, UITheme.GOOD.darkened(0.4) if done else UITheme.BORDER, 1, 6))
	row.add_theme_stylebox_override("hover", UITheme.box(bg.lightened(0.05), UITheme.CYAN.darkened(0.3), 1, 6))
	row.add_theme_stylebox_override("pressed", UITheme.box(bg.darkened(0.1), UITheme.CYAN, 1, 6))
	row.pressed.connect(func():
		if tap_result(done, false) != done:
			Game.log_task(id, _today, tap_result(done, false)))

	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -6
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)

	# The check box is its own touch target: the only place a done task can be unchecked.
	var check_box := Button.new()
	check_box.focus_mode = Control.FOCUS_NONE
	check_box.custom_minimum_size = Vector2(56, 56)
	check_box.icon = UITheme.nav_icon("check") if done else null
	check_box.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	check_box.expand_icon = false
	var box_border: Color = UITheme.GOOD if done else UITheme.DIM
	var box_bg := Color("0b0c10")
	for state in ["normal", "hover", "pressed"]:
		check_box.add_theme_stylebox_override(state, UITheme.box(box_bg.lightened(0.08) if state == "pressed" else box_bg, box_border, 2, 6, 0))
	check_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	check_box.pressed.connect(func(): Game.log_task(id, _today, tap_result(done, true)))
	h.add_child(check_box)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -2)
	h.add_child(text)
	var title := UITheme.label(t["name"], 23, UITheme.DIM if done else UITheme.TEXT)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var sub_parts := ["%s · %s" % [info[0], Journal.TIERS[t["tier"]]]]
	var streak := j.streak(id, _today)
	if streak >= 2:
		sub_parts.append("🔥 %d days" % streak)
	if t["pinned"]:
		sub_parts.append("📌")
	text.add_child(UITheme.label("  ".join(sub_parts), 16, UITheme.DIM))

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

	var edit := UITheme.icon_button("edit", "Edit", Vector2(68, 68), func(): TaskEditor.open(self, id))
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(edit)
	return row


func _on_typing(text: String) -> void:
	for c in _matches.get_children():
		c.queue_free()
	for id in Game.journal.search(text).slice(0, 3):
		var b := UITheme.button(Game.journal.task_name(id), 18)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _log_and_clear(id))
		_matches.add_child(b)


## Enter/"Log it": check off a matching task, or create a new one.
func _on_submit(text: String) -> void:
	if text.strip_edges() == "":
		return
	var id := Game.journal.find_by_name(text)
	if id != "":
		_log_and_clear(id)
	else:
		TaskEditor.open(self, "", text, DayKey.today())
		_clear_input()


func _log_and_clear(id: String) -> void:
	if not Game.journal.is_done(id, DayKey.today()):
		Game.log_task(id, DayKey.today(), true)
	_clear_input()


func _clear_input() -> void:
	_input.text = ""
	_on_typing("")
	_input.release_focus()


static func _weekday_name(i: int) -> String:
	return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][i]


static func _month_name(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August",
		"September", "October", "November", "December"][m - 1]
