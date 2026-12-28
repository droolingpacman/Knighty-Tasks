class_name TaskEditor
extends ConfirmationDialog
## Popup for creating or editing a task: its name, category, size and when the Ledger shows it, each picked from tiles; and archive.
## A new task is only added, not checked off: that's a tap on its row. The name of a task there is already leads to editing that one.

const WIDTH := 600.0
## When the Ledger shows a task: [the choice, what it means, pinned, hidden].
const SHOWN := [
	["When likely", "as the Ledger learns your days", false, false],
	["Every day", "pinned to the top", true, false],
	["Never", "only under All tasks", false, true],
]

var task_id := "" ## "" = creating a new task.

var _name := LineEdit.new()
var _category := "personal"
var _tier := 0
var _shown := 0
var _shown_before := 0 ## As the task was, for telling whether it was changed.
var _taken := "" ## The task there is already by a new one's name.
var _guessing := false ## The category follows the name until one is tapped.
var _category_tiles := {}
var _tier_tiles: Array[ChoiceTile] = []
var _shown_tiles: Array[ChoiceTile] = []
var _pays: Array[Dictionary] = [] ## Each size's amount and its icon.
var _examples: Label
var _shown_means: Label
var _archive := Button.new()


static func open(parent: Node, id: String, prefill_name := "") -> TaskEditor:
	var e := TaskEditor.new()
	e.task_id = id
	parent.add_child(e)
	e._setup(prefill_name)
	e.popup_centered()
	if id == "":
		e._name.grab_focus()
	return e


func _setup(prefill_name: String) -> void:
	title = "New task" if task_id == "" else "Edit task"
	ok_button_text = "Add task" if task_id == "" else "Save"
	confirmed.connect(_save)
	canceled.connect(queue_free)

	var box := UITheme.frame_dialog(self, title)
	box.custom_minimum_size.x = WIDTH

	_name.placeholder_text = "What did you do? e.g. Walked the dogs"
	_name.custom_minimum_size = Vector2(0, 64)
	_name.text_changed.connect(func(_t): _on_name())
	box.add_child(_name)

	_examples = _heading(box, "Category")
	var categories := _row(box)
	for cat: String in Journal.CATEGORY_ORDER:
		var info: Array = Journal.CATEGORIES[cat]
		var tile := ChoiceTile.new(info[0], 108, _icon_of(cat), 48)
		tile.pressed.connect(func():
			_guessing = false
			_category = cat
			_refresh())
		categories.add_child(tile)
		_category_tiles[cat] = tile

	_heading(box, "Size").text = "more with a streak"
	var sizes := _row(box)
	for i in Journal.TIERS.size():
		var tile := ChoiceTile.new(Journal.TIERS[i], 88)
		var pay := HBoxContainer.new()
		pay.alignment = BoxContainer.ALIGNMENT_CENTER
		pay.add_theme_constant_override("separation", 8)
		var amount := UITheme.label("", 24, UITheme.GOLD)
		pay.add_child(amount)
		var icon := UpgradeRow.pixel_picture(null, 32)
		pay.add_child(icon)
		tile.add_line(pay)
		tile.pressed.connect(func():
			_tier = i
			_refresh())
		sizes.add_child(tile)
		_tier_tiles.append(tile)
		_pays.append({"amount": amount, "icon": icon})

	_shown_means = _heading(box, "Show it")
	var shown := _row(box)
	for i in SHOWN.size():
		var tile := ChoiceTile.new(SHOWN[i][0], 64)
		tile.pressed.connect(func():
			_shown = i
			_refresh())
		shown.add_child(tile)
		_shown_tiles.append(tile)

	if task_id != "":
		var t: Dictionary = Game.journal.tasks[task_id]
		_name.text = t["name"]
		_category = t["category"]
		_tier = t["tier"]
		_shown = 2 if t["hidden"] else 1 if t["pinned"] else 0 # a hidden one stays away even if it's pinned
		_shown_before = _shown
		_archive.text = "Archive task (keeps its history)"
		_archive.theme_type_variation = "QuietButton"
		_archive.custom_minimum_size = Vector2(0, 60)
		_archive.add_theme_font_size_override("font_size", 22)
		_archive.pressed.connect(_do_archive)
		box.add_child(_archive)
	else:
		_guessing = true
		_name.text = prefill_name
	_on_name()


## A group's name, with room at its right for a word about it: that label.
func _heading(box: Control, text: String) -> Label:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := UITheme.label(text, 24, UITheme.GOLD)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var about := UITheme.label("", 22, UITheme.DIM)
	row.add_child(about)
	return about


func _row(box: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	return row


static func _icon_of(cat: String) -> Texture2D:
	return load("res://assets/sprites/icons/%s.png" % Journal.CATEGORIES[cat][2])


func _on_name() -> void:
	if _guessing:
		_category = Journal.guess_category(_name.text)
	if task_id == "":
		_taken = Game.journal.find_by_name(_name.text)
	_refresh()


func _refresh() -> void:
	for cat in _category_tiles:
		_category_tiles[cat].selected = cat == _category
	_examples.text = Journal.CATEGORIES[_category][3] if _taken == "" else "You have this task already"
	_examples.add_theme_color_override("font_color", UITheme.DIM if _taken == "" else UITheme.CYAN)
	for tile: ChoiceTile in _category_tiles.values() + _tier_tiles + _shown_tiles: # the picks are for a new one
		tile.disabled = _taken != ""
		tile.modulate.a = 1.0 if _taken == "" else 0.4
	if task_id == "":
		ok_button_text = "Add task" if _taken == "" else "Edit it"
	for i in _tier_tiles.size():
		_tier_tiles[i].selected = i == _tier
		_pays[i]["amount"].text = "+%d" % (Journal.BASE_REWARD[Journal.CATEGORIES[_category][1]] * Journal.TIER_MULT[i])
		_pays[i]["icon"].texture = _icon_of(_category)
	for i in _shown_tiles.size():
		_shown_tiles[i].selected = i == _shown
	_shown_means.text = SHOWN[_shown][1]
	get_ok_button().disabled = _name.text.strip_edges() == ""


func _save() -> void:
	var j := Game.journal
	var task_name := _name.text.strip_edges()
	var new := task_id == ""
	if new:
		var existing := j.find_by_name(task_name)
		if existing != "":
			hide()
			TaskEditor.open(get_parent(), existing)
			queue_free()
			return
		task_id = j.add_task(task_name, _category, _tier, DayKey.today())
	var t: Dictionary = j.tasks[task_id]
	t["name"] = task_name
	t["category"] = _category
	t["tier"] = _tier
	if new or _shown != _shown_before: # an older task can be both pinned and hidden: left as it was unless it's changed
		t["pinned"] = SHOWN[_shown][2]
		t["hidden"] = SHOWN[_shown][3]
	Game.save_journal()
	Game.journal_changed.emit()
	queue_free()


func _do_archive() -> void:
	Game.journal.tasks[task_id]["archived"] = true
	Game.save_journal()
	Game.journal_changed.emit()
	queue_free()
