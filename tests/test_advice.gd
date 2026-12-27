extends TestCase
## The forecast of a Trial (Promotion.forecast) and what's holding him back (Advice).


## A knight with six slots, Lunge for farming and Rend for bosses.
func _state() -> PlayerState:
	var s := PlayerState.new_game()
	s.rank = 11
	s.stage = 30
	s.best_stage = 30
	SkillBook.add_skill(s, "rend")
	s.skill_slots = ["lunge", "", "", "", "", ""]
	s.boss_slots = ["rend", "", "", "", "", ""]
	return s


func test_a_win_that_needs_a_lucky_crit_is_not_promised() -> void:
	var s := _state()
	s.growth["hp"] = 10000000
	s.growth["crit_dmg"] = 20000000 # a crit is worth thousands of blows
	while Promotion.forecast(s, 12)["win"] > 30.0: # on average he'd win with time to spare
		s.growth["atk"] += 1 + s.growth["atk"] / 10
	assert_eq(Promotion.forecast(s, 12)["verdict"], Promotion.MAYBE)
	s.growth["crit_rate"] = 450
	assert_eq(Promotion.forecast(s, 12)["verdict"], Promotion.YES, "(with crits all the time it's a sure thing)")


func test_the_forecast_goes_by_the_bosses_set() -> void:
	var s := _state()
	var with_rend: float = Promotion.forecast(s, 12)["win"]
	s.skill_slots = ["", "", "", "", "", ""]
	assert_near(Promotion.forecast(s, 12)["win"], with_rend, 0.001)
	s.boss_slots = ["", "", "", "", "", ""]
	assert_true(Promotion.forecast(s, 12)["win"] > with_rend)


## A knight with everything usual for his rank, and both sets at their best.
func _usual(rank: int) -> PlayerState:
	var s := _state()
	s.rank = rank
	s.stage = Promotion.required_stage(rank)
	s.best_stage = s.stage
	for slot in ["weapon", "armor", "ring"]:
		var r: int = Advice.TYPICAL[slot][rank]
		Armory.add_item(s, slot, r)
		s.equipped[slot] = r
	s.training["power"] = Advice.TYPICAL["body"][rank]
	s.training["vitality"] = Advice.TYPICAL["heart"][rank]
	s.techniques["sharpen"] = Advice.TYPICAL["techniques"][rank]
	for id in ["follow_through", "echo", "breaker", "last_stand"]:
		for boss in [false, true]:
			Forms.pick(s, id, boss)
	SkillBook.equip_best(s)
	SkillBook.equip_best(s, true)
	return s


func test_advice_goes_from_the_trial_to_the_sets_to_what_is_behind() -> void:
	var s := _usual(9)
	assert_eq(Advice.next(s)["kind"], "farm", "nothing is behind")
	s.training["vitality"] = Advice.TYPICAL["heart"][4]
	assert_eq(Advice.next(s)["kind"], "heart")
	s.training["power"] = Advice.TYPICAL["body"][2]
	assert_eq(Advice.next(s)["kind"], "body", "the one furthest behind")
	s.forms.erase("echo")
	assert_true(Advice.next(s)["text"].contains("Techniques page"), "a row without its Form comes before that")
	SkillBook.unequip(s, 0, true)
	assert_eq(Advice.next(s)["kind"], "set", "an empty slot comes first")
	s.growth["atk"] = 100000000
	s.growth["hp"] = 100000000
	s.best_stage = Promotion.required_stage(10)
	assert_eq(Advice.next(s)["kind"], "trial", "and a Trial he can win before that")


func test_every_upgrade_has_a_usual_level_for_every_rank_and_words() -> void:
	for what in Advice.TYPICAL:
		assert_eq(Advice.TYPICAL[what].size(), Promotion.RANKS.size(), what)
		assert_true(Advice.WAYS.has(what), what)
		for i in range(1, Promotion.RANKS.size()):
			assert_true(Advice.TYPICAL[what][i] >= Advice.TYPICAL[what][i - 1], "%s never falls" % what)
