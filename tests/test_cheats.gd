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


func test_developer_settings_survive_a_save() -> void:
	var s := PlayerState.new_game()
	s.settings["dev_mode"] = true
	s.settings["dev_cats"] = true
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(back.settings["dev_mode"], "(developer mode kept)")
	assert_true(back.settings["dev_cats"], "(cat cheat kept)")


func test_unlock_all_stages_opens_every_land_without_moving_the_knight() -> void:
	var s := PlayerState.new_game()
	s.stage = 3
	s.best_stage = 5
	var last := Cheats.last_named_stage()
	assert_eq(Balance.stage_name(last), "32-10", "(the last named area of the last land)")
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
