extends TestCase
## The save files themselves (SaveFile), and loading saves with damaged values in them.

const PATH := "user://test_save_file.json"


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clear() -> void:
	Cheats.delete_files([PATH])
	for path in [PATH + SaveFile.UNREADABLE]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_write_then_read() -> void:
	_clear()
	assert_eq(SaveFile.read(PATH)["status"], "none")
	assert_true(SaveFile.write(PATH, {"gold": 5}))
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "(no leftovers)")
	var got := SaveFile.read(PATH)
	assert_eq(got["status"], "ok")
	assert_eq(int(got["data"]["gold"]), 5)
	_clear()


func test_a_save_cut_short_loads_the_backup() -> void:
	_clear()
	SaveFile.write(PATH, {"gold": 5})
	SaveFile.back_up(PATH)
	for broken in ["", "{}", '{"gold": 5, "items": {"weap', "[1, 2]"]:
		_put(PATH, broken)
		var got := SaveFile.read(PATH)
		assert_eq(got["status"], "backup", broken)
		assert_eq(int(got["data"]["gold"]), 5)
		assert_eq(FileAccess.get_file_as_string(PATH + SaveFile.UNREADABLE), broken, "(the broken file is kept)")
	_clear()


## A script error inside to_dict hands back an empty dictionary: it must not replace a save, or its backup.
func test_an_empty_save_is_never_written_or_trusted() -> void:
	_clear()
	SaveFile.write(PATH, {"gold": 5})
	SaveFile.back_up(PATH)
	assert_false(SaveFile.write(PATH, {}))
	assert_eq(SaveFile.read(PATH)["status"], "ok", "(the save that was there stays)")
	_put(PATH, "{}")
	assert_eq(SaveFile.read(PATH)["status"], "backup")
	_clear()


func test_a_missing_save_loads_the_backup() -> void:
	_clear()
	_put(PATH + SaveFile.BACKUP, '{"gold": 7}')
	assert_eq(SaveFile.read(PATH)["status"], "backup")
	_clear()


func test_nothing_readable_is_lost_not_none() -> void:
	_clear()
	_put(PATH, "{")
	assert_eq(SaveFile.read(PATH)["status"], "lost")
	assert_true(FileAccess.file_exists(PATH + SaveFile.UNREADABLE))
	_clear()


func test_a_reset_deletes_the_backup_too() -> void:
	SaveFile.write(PATH, {"gold": 5})
	SaveFile.back_up(PATH)
	Cheats.delete_files([PATH])
	assert_eq(SaveFile.read(PATH)["status"], "none")


## Every known value of a save, one at a time, replaced by something of the wrong type.
func test_one_damaged_value_costs_only_itself() -> void:
	var s := PlayerState.new_game()
	s.gold = 500.0
	s.best_stage = 77
	s.techniques["sharpen"] = 2
	var text := JSON.stringify(s.to_dict())
	for key in s.to_dict():
		for bad in [null, "x", [null], {"weapon": null, "weapon_0": null, "lunge": 3, "sharpen": null, "skin": null}]:
			var d: Dictionary = JSON.parse_string(text)
			d[key] = bad
			var got := PlayerState.from_dict(d)
			assert_true(got != null, "%s = %s" % [key, bad])
			if got == null:
				continue
			assert_eq(got.gold, 0.0 if key == "gold" else 500.0, "gold with %s = %s" % [key, bad])
			assert_eq(got.best_stage, 0 if key == "best_stage" else 77, "stage with %s = %s" % [key, bad])
			Stats.compute(got)
			PlayerState.from_dict(JSON.parse_string(JSON.stringify(got.to_dict())))


func test_damage_is_noticed_and_a_good_save_is_not() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(PlayerState.new_game().to_dict()))
	assert_false(PlayerState.from_dict(d).damaged)
	assert_false(PlayerState.from_dict({}).damaged, "(an old save without the keys)")
	d["gold"] = null
	assert_true(PlayerState.from_dict(d).damaged)


func test_loading_leaves_the_given_dictionary_alone() -> void:
	var d := {"gold": null, "items": {"weapon_0": null}}
	PlayerState.from_dict(d)
	assert_eq(d, {"gold": null, "items": {"weapon_0": null}})


func test_a_damaged_task_keeps_the_rest_of_the_journal() -> void:
	var d := {"tasks": {"t1": {"name": "Dogs", "category": "care"}, "t2": null, "t3": {"tier": "x", "category": 5}},
		"logs": {"2026-01-01": ["t1", "t2"], "2026-01-02": null}, "paid": null, "chests": {"2026-01-01": true}}
	var j := Journal.from_dict(d)
	assert_true(j != null)
	if j == null:
		return
	assert_true(j.damaged)
	assert_eq(j.tasks["t1"]["name"], "Dogs")
	assert_eq(j.tasks["t1"]["tier"], 0)
	assert_eq(j.tasks["t3"]["category"], "personal")
	assert_eq(j.logs["2026-01-01"], ["t1", "t2"])
	assert_false(j.logs.has("2026-01-02"))
	assert_eq(j.next_id, 4, "(a new task can't take over an old id)")
	j.suggestions("2026-01-03")


func test_a_good_journal_is_unchanged_by_loading() -> void:
	var text := JSON.stringify(SampleTasks.journal("2026-01-01").to_dict())
	var j := Journal.from_dict(JSON.parse_string(text))
	assert_false(j.damaged)
	assert_eq(JSON.parse_string(JSON.stringify(j.to_dict())), JSON.parse_string(text))


func test_a_damaged_value_comes_from_the_backup() -> void:
	var s := PlayerState.new_game()
	s.gold = 500.0
	s.best_stage = 77
	s.items["weapon_0"] = {"count": 3, "level": 9, "awaken": 0}
	var backup: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d["gold"] = 900.0
	d["best_stage"] = null
	d["items"]["weapon_0"] = {"count": 4, "level": "x", "awaken": 0}
	var got := PlayerState.from_dict(d, backup)
	assert_true(got.damaged and got.mended)
	assert_eq(got.best_stage, 77)
	assert_eq(got.gold, 900.0, "(what's whole stays as saved)")
	assert_eq(got.items["weapon_0"], {"count": 4, "level": 9, "awaken": 0})
	backup["best_stage"] = "x"
	got = PlayerState.from_dict(d, backup)
	assert_true(got.damaged and not got.mended, "(damaged in both)")
	assert_eq(got.best_stage, 0)


func test_a_good_save_takes_nothing_from_the_backup() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(PlayerState.new_game().to_dict()))
	var old := PlayerState.new_game()
	old.gold = 5.0
	var got := PlayerState.from_dict(d, old.to_dict())
	assert_eq(got.gold, 0.0)
	assert_false(got.damaged or got.mended)


func test_damaged_tasks_and_days_come_from_the_backup() -> void:
	var backup: Dictionary = JSON.parse_string(JSON.stringify(SampleTasks.journal("2026-01-01").to_dict()))
	backup["logs"] = {"2025-12-30": ["t1"], "2025-12-31": ["t2"]}
	var d := backup.duplicate(true)
	d["tasks"]["t1"] = null
	d["tasks"]["t2"]["name"] = 5
	d["logs"]["2025-12-31"] = null
	d["logs"]["2026-01-01"] = ["t3"]
	var j := Journal.from_dict(d, backup)
	assert_true(j.damaged and j.mended)
	assert_eq(j.tasks["t1"]["name"], backup["tasks"]["t1"]["name"])
	assert_eq(j.tasks["t2"]["name"], backup["tasks"]["t2"]["name"])
	assert_eq(j.logs, {"2025-12-30": ["t1"], "2025-12-31": ["t2"], "2026-01-01": ["t3"]})


func test_the_backup_is_read_only_if_whole() -> void:
	_clear()
	assert_eq(SaveFile.read_backup(PATH), {})
	_put(PATH + SaveFile.BACKUP, '{"gold": 7')
	assert_eq(SaveFile.read_backup(PATH), {})
	_put(PATH + SaveFile.BACKUP, '{"gold": 7}')
	assert_eq(int(SaveFile.read_backup(PATH)["gold"]), 7)
	_clear()
