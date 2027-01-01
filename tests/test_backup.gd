extends TestCase
## Settings › Backup: the knight and the Ledger to a file and back (Game.backup_text, restore_backup, BackupBox).

const PATH := "user://test_backup.json"

var _game: Node
var _saved: Array
var _files := {}


func _setup() -> void:
	_game = Engine.get_main_loop().root.get_node("Game")
	_saved = [_game.state, _game.journal, _game.combat]
	for path in _paths():
		_files[path] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else null
	_game.state = PlayerState.new_game()
	_game.journal = SampleTasks.journal(DayKey.today())


func _teardown() -> void:
	for path in _paths():
		if _files[path] == null:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(_files[path])
			f.close()
	_game.state = _saved[0]
	_game.journal = _saved[1]
	_game.combat = _saved[2]
	_game._load_notes.clear()
	Sound.apply_volumes()
	_game.apply_frame_rate()
	_game.changed.emit()


func _paths() -> Array:
	return [_game.SAVE_PATH, _game.SAVE_PATH + SaveFile.BACKUP, _game.JOURNAL_PATH, _game.JOURNAL_PATH + SaveFile.BACKUP, PATH]


func _box() -> BackupBox:
	var box := BackupBox.new()
	Engine.get_main_loop().root.add_child(box)
	return box


func _questions(box: BackupBox) -> Array:
	return box.find_children("*", "ConfirmationDialog", true, false)


func test_the_whole_game_goes_to_a_file_and_back() -> void:
	_setup()
	_game.state.gold = 1234.0
	_game.state.hero_level = 42
	_game.state.skills["lunge"] = {"count": 2, "level": 5}
	var box := _box()
	box.save_to(PATH)
	assert_eq(box._note.text, "Backup saved.")
	_game.state = PlayerState.new_game()
	_game.state.settings["update_channel"] = "test"
	_game.journal = Journal.new()
	box.confirm_restore(SaveFile.import_text(PATH), "no")
	assert_eq(_game.state.hero_level, 1, "asks first")
	assert_true(_game.journal.tasks.is_empty(), "asks first")
	_questions(box)[0].confirmed.emit()
	assert_eq(_game.state.gold, 1234.0)
	assert_eq(_game.state.hero_level, 42)
	assert_eq(int(_game.state.skills["lunge"]["level"]), 5)
	assert_eq(_game.state.settings["update_channel"], "test", "the channel is this phone's")
	assert_eq(_game.journal.tasks.size(), 7)
	# What the next start will load.
	assert_eq(int(SaveFile.read(_game.SAVE_PATH)["data"]["hero_level"]), 42)
	assert_eq(SaveFile.read(_game.JOURNAL_PATH)["data"]["tasks"].size(), 7)
	box.free()
	_teardown()


func test_a_backup_keeps_what_a_newer_build_saved() -> void:
	_setup()
	var data: Dictionary = JSON.parse_string(_game.backup_text())
	data["save"]["companion"] = {"level": 3}
	data["journal"]["moods"] = ["calm"]
	assert_true(_game.restore_backup(JSON.stringify(data)))
	assert_eq(int(_game.state.to_dict()["companion"]["level"]), 3)
	assert_eq(_game.journal.to_dict()["moods"], ["calm"])
	_teardown()


func test_time_since_the_backup_counts_as_time_away() -> void:
	_setup()
	var data: Dictionary = JSON.parse_string(_game.backup_text())
	data["save"]["last_seen"] -= 7200
	assert_true(_game.restore_backup(JSON.stringify(data)))
	assert_true(_game.state.spoils["seconds"] >= 7200.0)
	_teardown()


## Backups made while only the Ledger could be saved.
func test_a_ledger_alone_leaves_the_knight() -> void:
	_setup()
	var ledger := JSON.stringify(_game.journal.to_dict())
	_game.state.hero_level = 42
	_game.journal = Journal.new()
	_game.journal.chests[DayKey.today()] = true
	assert_true(_game.restore_backup(ledger))
	assert_eq(_game.journal.tasks.size(), 7)
	assert_eq(_game.state.hero_level, 42)
	assert_true(_game.journal.chests.has(DayKey.today()), "today's chest can't pay again")
	_teardown()


func test_anything_else_is_refused() -> void:
	_setup()
	_game.state.hero_level = 42
	var whole: String = _game.backup_text()
	var box := _box()
	for text in ["", "not a backup", "[]", "{}", '{"save": {}, "journal": {}}', '{"save": {"gold": 1, "stage": 1}}',
			'{"save": 5, "journal": {"tasks": {}, "logs": {}}}', JSON.stringify(_game.state.to_dict()), whole.left(-5)]:
		box.confirm_restore(text, "no")
		assert_eq(_questions(box).size(), 0, text.left(40))
		assert_eq(box._note.text, "no")
		assert_false(_game.restore_backup(text), text.left(40))
	assert_eq(_game.state.hero_level, 42)
	assert_eq(_game.journal.tasks.size(), 7)
	box.free()
	_teardown()


func test_saves_from_older_builds_restore() -> void:
	_setup()
	for file in DirAccess.get_files_at("res://tests/saves"):
		var text := FileAccess.get_file_as_string("res://tests/saves/" + file)
		assert_true(_game.restore_backup(text), file)
		assert_false(_game.state.damaged or _game.journal.damaged, file)
	_teardown()
