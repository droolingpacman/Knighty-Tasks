extends TestCase
## The Ledger page: what a tap on a row or its check box does to a task, and the page before
## there are any tasks. The panel is loaded at runtime because it uses the Game autoload.


func test_row_tap_checks_an_undone_task() -> void:
	assert_true(LedgerPanel.tap_result(false, false))


func test_row_tap_leaves_a_done_task_checked() -> void:
	assert_true(LedgerPanel.tap_result(true, false))


func test_box_tap_unchecks_a_done_task() -> void:
	assert_false(LedgerPanel.tap_result(true, true))


func test_box_tap_checks_an_undone_task() -> void:
	assert_true(LedgerPanel.tap_result(false, true))


func test_an_empty_ledger_invites_the_first_task() -> void:
	var root: Window = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var saved: Journal = game.journal
	game.journal = Journal.new()
	var p: Control = load("res://scripts/ui/ledger_panel.gd").new()
	root.add_child(p)
	assert_true(p._empty.visible, "the invitation")
	assert_false(p._scroll.visible, "no list")
	assert_eq(_new_task_buttons(p), 1, "one New task button")
	var id: String = game.journal.add_task("Dishes", "chores", 0, DayKey.today())
	p.refresh()
	assert_false(p._empty.visible, "gone once there's a task")
	assert_true(p._scroll.visible)
	assert_eq(_new_task_buttons(p), 1, "still one New task button")
	# Every task archived: back to the invitation, unless one was done today.
	game.journal.tasks[id]["archived"] = true
	p.refresh()
	assert_true(p._empty.visible)
	game.journal.set_done(id, DayKey.today(), true, DayKey.today())
	p.refresh()
	assert_false(p._empty.visible, "today's finished task still shows")
	p.free()
	game.journal = saved


func test_new_task_steps_back_while_the_chest_waits() -> void:
	var root: Window = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var saved: Journal = game.journal
	game.journal = Journal.new()
	var today := DayKey.today()
	for i in Journal.DAILY_GOAL:
		game.journal.add_task("Task %d" % i, "chores", 0, today)
	var p: Control = load("res://scripts/ui/ledger_panel.gd").new()
	root.add_child(p)
	assert_eq(p._new_task.theme_type_variation, &"AccentButton", "the main button")
	for id in game.journal.tasks:
		game.journal.set_done(id, today, true, today)
	p.refresh()
	assert_true(p._chest.visible)
	assert_eq(p._new_task.theme_type_variation, &"", "plain beside the chest")
	game.journal.chests[today] = true
	p.refresh()
	assert_eq(p._new_task.theme_type_variation, &"AccentButton", "back once it's opened")
	p.free()
	game.journal = saved


func test_a_new_task_is_added_but_not_checked_off() -> void:
	var root: Window = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var saved: Journal = game.journal
	game.journal = Journal.new()
	var p: Control = load("res://scripts/ui/ledger_panel.gd").new()
	root.add_child(p)
	var e: Node = load("res://scripts/ui/task_editor.gd").open(p, "", "Walked the dogs")
	e._save()
	var today := DayKey.today()
	var id: String = game.journal.find_by_name("Walked the dogs")
	assert_true(id != "", "added")
	assert_false(game.journal.is_done(id, today), "not checked off")
	assert_eq(game.journal.total_paid(), 0, "nothing paid yet")
	assert_true(id in game.journal.suggestions(today), "waiting in today's list")
	p.free()
	game.journal = saved
	game.save_journal()


func test_the_category_follows_the_name_until_one_is_picked() -> void:
	var root: Window = Engine.get_main_loop().root
	var e: Node = load("res://scripts/ui/task_editor.gd").open(root, "")
	assert_true(e.get_ok_button().disabled, "it needs a name")
	_type(e, "Fed the dogs")
	assert_eq(e._category, "care")
	assert_true(e._category_tiles["care"].selected)
	assert_eq(e._pays[2]["amount"].text, "+16", "a Big one in Hearts")
	_type(e, "Did the laundry")
	assert_eq(e._category, "chores")
	assert_eq(e._pays[2]["amount"].text, "+48")
	e._category_tiles["personal"].pressed.emit()
	_type(e, "Went to work")
	assert_eq(e._category, "personal", "the pick stays")
	e.free()


func test_a_name_used_already_leads_to_editing_that_task() -> void:
	var root: Window = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var saved: Journal = game.journal
	game.journal = Journal.new()
	var id: String = game.journal.add_task("Dishes", "work", 2, DayKey.today())
	var t: Dictionary = game.journal.tasks[id]
	t["pinned"] = true
	var before := t.duplicate()
	var e: Node = load("res://scripts/ui/task_editor.gd").open(root, "")
	_type(e, " dishes ")
	assert_eq(e.ok_button_text, "Edit it")
	assert_true(e._tier_tiles[0].disabled, "nothing to pick for a new one")
	_type(e, "dishes by hand")
	assert_eq(e.ok_button_text, "Add task")
	assert_false(e._tier_tiles[0].disabled)
	_type(e, " dishes ")
	e.get_ok_button().pressed.emit()
	assert_eq(t, before, "untouched")
	assert_eq(game.journal.tasks.size(), 1)
	var editor: Node = root.get_children().filter(func(c): return c is TaskEditor and not c.is_queued_for_deletion())[0]
	assert_eq(editor.task_id, id)
	assert_eq(editor._name.text, "Dishes")
	assert_true(editor.visible and not e.visible)
	e.free()
	editor.free()
	t["archived"] = true # one put away doesn't hold its name
	e = load("res://scripts/ui/task_editor.gd").open(root, "", "Dishes")
	assert_eq(e.ok_button_text, "Add task")
	e.free()
	game.journal = saved


func test_editing_a_task_keeps_what_it_was() -> void:
	var root: Window = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var saved: Journal = game.journal
	game.journal = Journal.new()
	var id: String = game.journal.add_task("Fed the dogs", "personal", 2, DayKey.today())
	var t: Dictionary = game.journal.tasks[id]
	for shown in [[false, false], [true, false], [false, true], [true, true]]:
		t["pinned"] = shown[0]
		t["hidden"] = shown[1]
		var before := t.duplicate()
		var e: Node = load("res://scripts/ui/task_editor.gd").open(root, id)
		_type(e, "Fed the dogs")
		e._save()
		e.free() # now, or the next one opens over it
		assert_eq(t, before)
	var e: Node = load("res://scripts/ui/task_editor.gd").open(root, id)
	e._shown_tiles[1].pressed.emit()
	e._tier_tiles[0].pressed.emit()
	e._save()
	e.free()
	assert_true(t["pinned"] and not t["hidden"] and t["tier"] == 0)
	game.journal = saved
	game.save_journal()


func _type(e: Node, text: String) -> void:
	e._name.text = text
	e._name.text_changed.emit(text)


func _new_task_buttons(p: Control) -> int:
	return p.find_children("*", "Button", true, false).filter(
		func(b): return b.text == "+ New task" and b.is_visible_in_tree()).size()
