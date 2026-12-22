class_name TaskEditor
extends ConfirmationDialog
## Popup for creating or editing a task: name, category, tier, pin, hide, archive.
## For a new task, `log_day` (if set) is the day it gets checked off once saved.

var task_id := "" ## "" = creating a new task.
var log_day := ""

var _name := LineEdit.new()
var _category := OptionButton.new()
var _tier := OptionButton.new()
var _reward := Label.new()
var _pin := CheckBox.new()
var _hide := CheckBox.new()
var _archive := Button.new()


static func open(parent: Node, id: String, prefill_name := "", day := "") -> TaskEditor:
	var e := TaskEditor.new()
	e.task_id = id
	e.log_day = day
	parent.add_child(e)
	e._setup(prefill_name)
	e.popup_centered(Vector2i(620, 0))
	if id == "":
		e._name.grab_focus()
	return e


func _setup(prefill_name: String) -> void:
	title = "New task" if task_id == "" else "Edit task"
	ok_button_text = "Add & check off" if task_id == "" and log_day != "" else "Save"
	confirmed.connect(_save)
	canceled.connect(queue_free)

	var box := UITheme.frame_dialog(self, title)

	box.add_child(UITheme.label("Name", 20, UITheme.DIM))
	_name.placeholder_text = "e.g. Walked the dogs"
	_name.custom_minimum_size = Vector2(0, 60)
	_name.text_changed.connect(func(_t): _update_reward())
	box.add_child(_name)

	box.add_child(UITheme.label("Category (decides which resource it earns)", 20, UITheme.DIM))
	for cat in Journal.CATEGORY_ORDER:
		var info: Array = Journal.CATEGORIES[cat]
		_category.add_icon_item(load("res://assets/sprites/icons/%s.png" % info[2]),
			"%s → %s" % [info[0], Journal.CURRENCY_NAMES[info[1]]])
	_category.custom_minimum_size = Vector2(0, 60)
	_category.item_selected.connect(func(_i): _update_reward())
	box.add_child(_category)

	box.add_child(UITheme.label("Size (decides how much)", 20, UITheme.DIM))
	for i in Journal.TIERS.size():
		_tier.add_item("%s  (×%d)" % [Journal.TIERS[i], Journal.TIER_MULT[i]])
	_tier.custom_minimum_size = Vector2(0, 60)
	_tier.item_selected.connect(func(_i): _update_reward())
	box.add_child(_tier)

	_reward.add_theme_color_override("font_color", UITheme.GOLD)
	box.add_child(_reward)

	_pin.text = "Pin to the Ledger every day"
	_hide.text = "Never suggest (kept in Past pages)"
	box.add_child(_pin)
	box.add_child(_hide)

	if task_id != "":
		var t: Dictionary = Game.journal.tasks[task_id]
		_name.text = t["name"]
		_category.select(Journal.CATEGORY_ORDER.find(t["category"]))
		_tier.select(t["tier"])
		_pin.button_pressed = t["pinned"]
		_hide.button_pressed = t["hidden"]
		_archive.text = "Archive task (keeps its history)"
		_archive.theme_type_variation = "QuietButton"
		_archive.custom_minimum_size = Vector2(0, 60)
		_archive.pressed.connect(_do_archive)
		box.add_child(_archive)
	else:
		_name.text = prefill_name
		_category.select(Journal.CATEGORY_ORDER.find(Journal.guess_category(prefill_name)))
		_tier.select(0)
	_update_reward()


func _update_reward() -> void:
	var cat: String = Journal.CATEGORY_ORDER[_category.selected]
	var currency: String = Journal.CATEGORIES[cat][1]
	var amount: int = Journal.BASE_REWARD[currency] * Journal.TIER_MULT[_tier.selected]
	_reward.text = "Worth +%d %s per day (more with a streak)" % [amount, Journal.CURRENCY_NAMES[currency]]
	get_ok_button().disabled = _name.text.strip_edges() == ""


func _save() -> void:
	var j := Game.journal
	var task_name := _name.text.strip_edges()
	var cat: String = Journal.CATEGORY_ORDER[_category.selected]
	if task_id == "":
		var existing := j.find_by_name(task_name)
		task_id = existing if existing != "" else j.add_task(task_name, cat, _tier.selected, DayKey.today())
	var t: Dictionary = j.tasks[task_id]
	t["name"] = task_name
	t["category"] = cat
	t["tier"] = _tier.selected
	t["pinned"] = _pin.button_pressed
	t["hidden"] = _hide.button_pressed
	Game.save_journal()
	if log_day != "":
		Game.log_task(task_id, log_day, true)
	else:
		Game.journal_changed.emit()
	queue_free()


func _do_archive() -> void:
	Game.journal.tasks[task_id]["archived"] = true
	Game.save_journal()
	Game.journal_changed.emit()
	queue_free()
