extends TestCase
## Developer cheats.


func test_unlock_all_gear_adds_every_item_once() -> void:
	var s := PlayerState.new_game()
	Armory.add_item(s, "weapon", 0)
	s.items[GearDB.item_id("weapon", 0)]["count"] = 3
	var before: int = s.equipped["weapon"]
	var owned := s.items.size()
	var added := Cheats.unlock_all_gear(s)
	assert_eq(added, GearDB.SLOTS.size() * Balance.RANKS - owned, "every item not already owned")
	for slot in GearDB.SLOTS:
		for rank in Balance.RANKS:
			assert_true(s.items.has(GearDB.item_id(slot, rank)))
	assert_eq(s.items[GearDB.item_id("weapon", 0)]["count"], 3, "owned items keep their copies")
	assert_eq(s.equipped["weapon"], before, "nothing is equipped for you")
	assert_eq(Cheats.unlock_all_gear(s), 0, "a second press adds nothing")


func test_unlock_all_skills_adds_every_skill_once() -> void:
	var s := PlayerState.new_game()
	s.skills["lunge"] = {"count": 3, "level": 5}
	var slots := s.skill_slots.duplicate()
	assert_eq(Cheats.unlock_all_skills(s), SkillDB.SKILLS.size() - 1, "every skill not already owned")
	for id in SkillDB.SKILLS:
		assert_true(s.skills.has(id), id)
	assert_eq(s.skills["lunge"], {"count": 3, "level": 5}, "owned skills keep their level and copies")
	assert_eq(s.skill_slots, slots, "nothing is equipped for you")
	assert_eq(Cheats.unlock_all_skills(s), 0, "a second press adds nothing")


func test_all_skill_slots_opens_them_at_any_rank_and_closes_them_again() -> void:
	var s := PlayerState.new_game()
	Cheats.unlock_all_skills(s)
	assert_false(SkillBook.equip(s, 5, "rend"), "(a Recruit has one slot)")
	s.settings["dev_slots"] = true
	assert_eq(SkillBook.open_slots(s), 6)
	assert_true(SkillBook.equip(s, 5, "rend"))
	assert_true("rend" in SkillBook.active(s))
	assert_eq(s.rank, 0, "the rank stays")
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true("rend" in SkillBook.active(back), "(kept in the save)")
	s.settings["dev_slots"] = false
	assert_false("rend" in SkillBook.active(s), "off: only the rank's slots fight")
	assert_eq(s.skill_slots[5], "rend", "and the skill waits in its slot")


func test_developer_settings_survive_a_save() -> void:
	var s := PlayerState.new_game()
	s.settings["dev_mode"] = true
	s.settings["dev_cats"] = true
	s.settings["dev_hero"] = true
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(back.settings["dev_mode"], "(developer mode kept)")
	assert_true(back.settings["dev_cats"], "(cat cheat kept)")
	assert_true(back.settings["dev_hero"], "(new knight kept)")
	var old: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	old["settings"].erase("dev_hero")
	assert_false(PlayerState.from_dict(old).settings["dev_hero"], "a save from before it has the usual knight")


func test_unlock_all_stages_opens_every_land_without_moving_the_knight() -> void:
	var s := PlayerState.new_game()
	s.stage = 3
	s.best_stage = 5
	var last := Cheats.last_named_stage()
	assert_eq(Balance.stage_name(last), "31-10", "(the last named area of the last land)")
	assert_eq(Cheats.unlock_all_stages(s), last - 5, "every stage past the deepest")
	assert_eq(s.best_stage, last)
	assert_eq(s.stage, 3, "the knight stays put")
	for i in Biomes.LIST.size():
		assert_true(Biomes.first_stage(i) <= s.best_stage, "land %d is open" % i)
	assert_eq(Cheats.unlock_all_stages(s), 0, "a second press opens nothing")


func test_unlock_all_stages_never_moves_the_deepest_stage_back() -> void:
	var s := PlayerState.new_game()
	s.best_stage = Cheats.last_named_stage() + 40
	assert_eq(Cheats.unlock_all_stages(s), 0)
	assert_eq(s.best_stage, Cheats.last_named_stage() + 40)


func test_fresh_install_starts_over_but_keeps_channel_and_dev_mode() -> void:
	var old := PlayerState.new_game()
	old.gold = 12345.0
	old.stage = 40
	old.best_stage = 55
	old.rank = 3
	old.currencies["stars"] = 99
	Cheats.unlock_all_gear(old)
	old.settings["update_channel"] = "test"
	old.settings["dev_mode"] = true
	old.settings["dev_cats"] = true
	old.settings["music_vol"] = 5
	old.last_seen = 1000
	var fresh := Cheats.fresh_install(old)
	var s: PlayerState = fresh["state"]
	assert_eq(s.settings["update_channel"], "test", "update channel kept")
	assert_true(s.settings["dev_mode"], "developer mode kept")
	var expected := PlayerState.new_game()
	expected.settings["update_channel"] = "test"
	expected.settings["dev_mode"] = true
	assert_eq(JSON.stringify(s.to_dict()), JSON.stringify(expected.to_dict()), "everything else as a new game")
	var j: Journal = fresh["journal"]
	assert_eq(JSON.stringify(j.to_dict()), JSON.stringify(Journal.new().to_dict()), "an empty journal, as a first run")
	assert_true(j.tasks.is_empty(), "no tasks")
	assert_true(j.logs.is_empty(), "no history")
	assert_true(j.chests.is_empty(), "no chests claimed")


func test_delete_files_removes_files_and_tmp_leftovers() -> void:
	var paths := ["user://test_reset_a.json", "user://test_reset_b.json"]
	for p in paths + ["user://test_reset_a.json.tmp"]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("{}")
		f.close()
	var keep := "user://test_reset_keep.json"
	FileAccess.open(keep, FileAccess.WRITE).store_string("{}")
	Cheats.delete_files(paths + ["user://test_reset_missing.json"])
	for p in paths + ["user://test_reset_a.json.tmp"]:
		assert_false(FileAccess.file_exists(p), p + " deleted")
	assert_true(FileAccess.file_exists(keep), "other files left alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keep))
