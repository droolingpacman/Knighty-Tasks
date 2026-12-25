extends TestCase


func _rng(seed_value := 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_first_copy_unlocks_and_auto_equips() -> void:
	var s := PlayerState.new()
	assert_true(Armory.add_item(s, "weapon", 2), "(first copy is new)")
	assert_eq(s.equipped["weapon"], 2)
	assert_false(Armory.add_item(s, "weapon", 2), "(second copy is a spare)")
	assert_eq(s.items["weapon_2"]["count"], 1)


func test_auto_equip_only_upgrades() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "armor", 5)
	Armory.add_item(s, "armor", 1)
	assert_eq(s.equipped["armor"], 5)


func test_merge_consumes_spares_and_unlocks_next_rank() -> void:
	var s := PlayerState.new()
	for i in 1 + Balance.MERGE_COST:
		Armory.add_item(s, "ring", 0)
	assert_true(Armory.merge(s, "ring", 0))
	assert_eq(s.items["ring_0"]["count"], 0)
	assert_true(s.items.has("ring_1"))
	assert_false(Armory.merge(s, "ring", 0), "(no spares left)")


func test_merge_all_cascades() -> void:
	var s := PlayerState.new()
	# 1 unlock + 25 spares of rank 0 -> 5 merges -> rank 1 gets unlock + 4 spares -> not enough to merge again.
	for i in 26:
		Armory.add_item(s, "amulet", 0)
	assert_eq(Armory.merge_all(s, "amulet"), 5)
	assert_eq(s.items["amulet_1"]["count"], 4)
	# 5 more spares of rank 1 lets it cascade to rank 2.
	Armory.add_item(s, "amulet", 1)
	assert_eq(Armory.merge_all(s, "amulet"), 1)
	assert_true(s.items.has("amulet_2"))


func test_enhance_costs_ingots_and_respects_max() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "weapon", 0)
	assert_false(Armory.enhance(s, "weapon", 0), "(no ingots)")
	s.currencies["ingots"] = 1000000
	for i in 100:
		Armory.enhance(s, "weapon", 0)
	assert_eq(s.items["weapon_0"]["level"], Balance.item_max_level(0))


func test_summon_spends_stars_and_tracks_pulls() -> void:
	var s := PlayerState.new()
	s.currencies["stars"] = 15
	var results := Armory.summon(s, "weapon", 10, _rng())
	assert_eq(results.size(), 10)
	assert_eq(s.currencies["stars"], 5)
	assert_eq(s.summons["weapon"]["pulls"], 10)
	assert_eq(Armory.summon(s, "weapon", 10, _rng()), [], "(can't afford)")


func test_summon_pity_guarantees_epic() -> void:
	var s := PlayerState.new()
	s.currencies["stars"] = 1
	s.summons["armor"]["pity"] = Balance.PITY_PULLS - 1
	var results := Armory.summon(s, "armor", 1, _rng())
	assert_true(Balance.grade_of(results[0]["rank"]) >= Balance.pity_grade(1))
	assert_eq(s.summons["armor"]["pity"], 0)


func test_pity_grade_rises_with_summon_level() -> void:
	assert_eq(Balance.pity_grade(1), 3) # Moonsteel
	assert_eq(Balance.pity_grade(Balance.SUMMON_LEVEL_PULLS.size()), Balance.GRADES.size() - 1)
	for lvl in range(2, Balance.SUMMON_LEVEL_PULLS.size() + 1):
		assert_true(Balance.pity_grade(lvl) >= Balance.pity_grade(lvl - 1))
	var s := PlayerState.new()
	s.currencies["stars"] = 1
	s.summons["weapon"]["pulls"] = Balance.SUMMON_LEVEL_PULLS[-1]
	s.summons["weapon"]["pity"] = Balance.PITY_PULLS - 1
	var r: Dictionary = Armory.summon(s, "weapon", 1, _rng())[0]
	assert_eq(Balance.grade_of(r["rank"]), Balance.GRADES.size() - 1, "the last level's pity gives the last grade")


func test_accessory_banner_gives_rings_and_amulets() -> void:
	var s := PlayerState.new()
	s.currencies["stars"] = 200
	var slots := {}
	for r in Armory.summon(s, "accessory", 200, _rng(7)):
		slots[r["slot"]] = true
	assert_true(slots.has("ring") and slots.has("amulet") and slots.size() == 2)


func test_summon_odds_roughly_match_table() -> void:
	var rng := _rng(42)
	var counts := []
	counts.resize(Balance.GRADES.size())
	counts.fill(0)
	var n := 20000
	for i in n:
		counts[Armory.roll_grade(1, rng)] += 1
	var common_pct: float = 100.0 * counts[0] / n
	assert_true(absf(common_pct - Balance.GRADE_ODDS[0][0]) < 1.5, "(common %.1f%%)" % common_pct)


func test_summon_level_thresholds() -> void:
	assert_eq(Balance.summon_level(0), 1)
	var second: int = Balance.SUMMON_LEVEL_PULLS[1]
	assert_eq(Balance.summon_level(second - 1), 1)
	assert_eq(Balance.summon_level(second), 2)
	assert_eq(Balance.summon_level(99999), Balance.SUMMON_LEVEL_PULLS.size())


func test_equip_best_picks_highest_effect() -> void:
	var s := PlayerState.new()
	s.settings["auto_equip"] = false
	Armory.add_item(s, "weapon", 3)
	Armory.add_item(s, "weapon", 4)
	s.items["weapon_3"]["level"] = 10 # 3 enhanced 10x beats a fresh rank 4? 1.35 < 2.0, so yes.
	Armory.equip_best(s)
	assert_eq(s.equipped["weapon"], 3)


# --- Late grades & awakening ---------------------------------------------------

func test_late_grades_exist_with_names_and_looks() -> void:
	assert_eq(Balance.RANKS, Balance.GRADES.size() * Balance.TIERS_PER_GRADE)
	assert_eq(Balance.GRADE_COLORS.size(), Balance.GRADES.size())
	assert_eq(Balance.GRADE_ODDS.size(), Balance.SUMMON_LEVEL_PULLS.size())
	assert_eq(Balance.PITY_GRADE.size(), Balance.SUMMON_LEVEL_PULLS.size())
	for row in Balance.GRADE_ODDS:
		assert_eq(row.size(), Balance.GRADES.size())
	assert_eq(HeroLook.BLADE_BY_GRADE.size(), Balance.GRADES.size())
	assert_eq(HeroLook.ARMOR_BY_GRADE.size(), Balance.GRADES.size())
	for slot in GearDB.SLOTS:
		assert_eq(GearDB.NAMES[slot].size(), Balance.RANKS if slot == "weapon" else Balance.GRADES.size(), slot)
	assert_eq(GearDB.full_name("weapon", 35), "Primordial Genesis Axe ★★★★")
	assert_eq(GearDB.full_name("armor", 35), "Primordial Carapace ★★★★")


func test_every_weapon_has_a_name_and_an_icon_of_its_own() -> void:
	var names := {}
	var icons := {}
	for rank in Balance.RANKS:
		names[GearDB.item_name("weapon", rank)] = true
		icons[GearDB.icon("weapon", rank).resource_path] = true
	assert_eq(names.size(), Balance.RANKS)
	assert_eq(icons.size(), Balance.RANKS)
	assert_eq(GearDB.icon("ring", 13), GearDB.icon("ring", 12), "the other slots share a grade's look")


func test_late_grades_never_drop_at_summon_level_1() -> void:
	var odds := Balance.grade_odds(1)
	for g in range(6, Balance.GRADES.size()):
		assert_eq(odds[g], 0.0)
	assert_true(Balance.grade_odds(Balance.SUMMON_LEVEL_PULLS.size())[-1] > 0.0)


func test_awaken_spends_copies_and_raises_effect_and_cap() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "weapon", 20)
	assert_false(Armory.can_awaken(s, "weapon", 20), "no spare copies yet")
	Armory.add_item(s, "weapon", 20)
	var before := Armory.effect_of(s, "weapon", 20)
	assert_true(Armory.awaken(s, "weapon", 20))
	assert_eq(s.items["weapon_20"]["awaken"], 1)
	assert_eq(s.items["weapon_20"]["count"], 0)
	assert_true(Armory.effect_of(s, "weapon", 20) > before)
	assert_eq(Balance.item_max_level(20, 1), Balance.item_max_level(20) + Balance.AWAKEN_LEVELS)
	# Second awakening costs 2 copies.
	Armory.add_item(s, "weapon", 20)
	assert_false(Armory.can_awaken(s, "weapon", 20))
	Armory.add_item(s, "weapon", 20)
	assert_true(Armory.awaken(s, "weapon", 20))


func test_awaken_stops_at_max() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "ring", 30)
	s.items["ring_30"]["count"] = 100
	var n := 0
	while Armory.awaken(s, "ring", 30):
		n += 1
	assert_eq(n, Balance.AWAKEN_MAX)
	assert_eq(s.items["ring_30"]["count"], 100 - 15)


func test_awaken_survives_save() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "armor", 26)
	Armory.add_item(s, "armor", 26)
	Armory.awaken(s, "armor", 26)
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.items["armor_26"]["awaken"], 1)


func test_skill_summon_handles_late_grade_rolls() -> void:
	var s := PlayerState.new()
	s.summons["skill"]["pulls"] = 999999 # max summon level: late grades can roll
	s.currencies["scrolls"] = SkillBook.SUMMON_COST * 400
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var results := SkillBook.summon(s, 400, rng)
	assert_eq(results.size(), 400)
	for r in results:
		assert_true(SkillDB.SKILLS.has(r["id"]))
