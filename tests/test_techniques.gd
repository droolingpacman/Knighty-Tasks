extends TestCase
## Techniques: rows, prices and what each does to the knight.


func _state(rank := 9, scrolls := 1000000) -> PlayerState:
	var s := PlayerState.new_game()
	s.rank = rank
	s.currencies["scrolls"] = scrolls
	return s


func test_each_path_has_one_in_each_row() -> void:
	for path in Techniques.PATHS:
		assert_eq(Techniques.ids_in_path(path).map(func(id): return Techniques.LIST[id]["row"]), [0, 1, 2, 3], path)
		assert_true(Techniques.EMBLEMS[path] in Techniques.ids_in_path(path))
	for id in Techniques.LIST.keys() + Forms.LIST.keys():
		assert_true(Techniques.icon(id) != null, id)


func test_locked_until_rank() -> void:
	var s := _state(1)
	assert_false(Techniques.buy(s, "sharpen"))
	assert_eq(Techniques.row_needs(s, 0), "Opens at Man-at-Arms")
	s.rank = 2
	assert_true(Techniques.buy(s, "sharpen"))
	assert_eq(Techniques.level(s, "sharpen"), 1)


func test_rows_need_levels_in_the_rows_before() -> void:
	var s := _state(4)
	assert_false(Techniques.can_buy(s, "keen_eye"))
	assert_eq(Techniques.row_needs(s, 1), "Opens at 15 levels (0)")
	for i in Techniques.ROWS[1]["levels"]:
		assert_true(Techniques.buy(s, ["sharpen", "iron_hide"][i % 2]))
	assert_true(Techniques.can_buy(s, "keen_eye"))


func test_highest_level() -> void:
	var s := _state()
	var n := 0
	while Techniques.buy(s, "sharpen"):
		n += 1
	assert_eq(n, Techniques.LIST["sharpen"]["max"])
	assert_true(Techniques.is_maxed(s, "sharpen"))


## Whatever his gear gives, a Technique multiplies on top of it.
func test_each_raises_its_stat_by_as_much_late_in_the_year() -> void:
	var stats := {"sharpen": "atk", "rhythm": "atk_speed", "butcher": "crit_dmg", "focus": "skill_dmg", "arcana": "big_dmg",
		"long_breath": "buff_time", "iron_hide": "hp", "plunder": "gold_find", "tenacity": "regen", "fortune": "exp_find"}
	for gear in [0, 35]:
		for id in stats:
			var s := _state()
			for slot in GearDB.SLOTS:
				Armory.add_item(s, slot, gear)
				Armory.equip(s, slot, gear)
			var before: float = Stats.compute(s)[stats[id]]
			s.techniques[id] = 10
			assert_near(Stats.compute(s)[stats[id]] / before, 1.0 + Techniques.LIST[id]["pct"] / 10.0, 0.0001, "%s, gear %d" % [id, gear])
	var t := _state()
	t.techniques = {"keen_eye": 10, "quick_mind": 10}
	assert_near(Stats.compute(t)["crit_rate"], Balance.BASE_CRIT_RATE + 0.04, 0.0001)
	assert_near(Stats.compute(t)["cdr"], 0.1, 0.0001)


## Long Breath keeps his buffs up longer, and Ashen Arcana raises big hits only.
func test_long_breath_and_arcana_in_a_fight() -> void:
	var s := _state()
	s.techniques = {"long_breath": 20, "arcana": 10}
	var c := Combat.new(Stats.compute(s))
	assert_near(c.buff_time("battle_cry"), SkillDB.info("battle_cry")["duration"] * 1.2, 0.001)
	var big: String = SkillDB.SKILLS.keys().filter(func(id): return SkillDB.big_hit(id))[0]
	assert_near(c._skill_dmg(big) / c._skill_dmg("lunge"), 1.3, 0.001)


func test_older_saves_get_weapon_masterys_scrolls_back_once() -> void:
	var s := PlayerState.from_dict({"techniques": {"mastery": 5, "sharpen": 6}, "currencies": {"scrolls": 10}})
	assert_eq(s.currencies["scrolls"], 10 + 50 + 57 + 63 + 71 + 79, "what the game asked for them")
	assert_eq(PlayerState.from_dict(s.to_dict()).currencies["scrolls"], s.currencies["scrolls"], "only once")
	assert_eq(PlayerState.from_dict({"techniques": {"mastery": "x"}}).currencies["scrolls"], PlayerState.new().currencies["scrolls"])
	assert_eq(s.techniques, {"sharpen": 6})
	assert_eq(s.unknown, {})
	assert_eq(Techniques.total_levels(s), 6)


func test_older_saves_keep_their_rows_open() -> void:
	var s := PlayerState.from_dict({"rank": 6, "techniques": {"plunder": 20, "butcher": 20, "quick_mind": 3, "tenacity": 4}})
	for row in 3: # Plunder and Butcher stood in the first two rows
		assert_true(Techniques.row_open(s, row), "row %d" % row)
	assert_false(Techniques.row_open(s, 3))


func test_effect_text() -> void:
	assert_eq(Techniques.effect_text("keen_eye", 14), "+5.6% crit chance")
	assert_eq(Techniques.effect_text("quick_mind", 10), "-10% cooldowns")
