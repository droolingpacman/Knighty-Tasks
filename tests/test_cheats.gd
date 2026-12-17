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
