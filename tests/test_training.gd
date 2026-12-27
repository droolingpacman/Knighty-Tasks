extends TestCase
## The six drills (Training): prices, milestones and what each does to the knight.

const RAISES := {"power": "atk", "precision": "crit_dmg", "endurance": "gold_find", "vitality": "hp", "recovery": "regen",
	"courage": "boss_dmg"}


func _state() -> PlayerState:
	var s := PlayerState.new_game()
	for currency in Training.GROUPS:
		s.currencies[currency] = 100000
	return s


func test_each_drill_multiplies_its_own_stat() -> void:
	for key in Training.DRILLS:
		var s := _state()
		var before := Stats.compute(s)
		s.training[key] = 25
		var after := Stats.compute(s)
		assert_near(after[RAISES[key]] / before[RAISES[key]], Balance.training_mult(25), 0.0001, key)
		for other in RAISES:
			if other != key:
				assert_eq(after[RAISES[other]], before[RAISES[other]], "%s leaves %s alone" % [key, other])


## The point of it all: a late level is worth what an early one was, whatever else he has.
func test_a_level_is_worth_the_same_all_year() -> void:
	var s := _state()
	s.rank = 15
	Armory.add_item(s, "weapon", 35)
	Armory.equip(s, "weapon", 35)
	for level in [1, 101, 301]:
		s.training["power"] = level
		var before: float = Stats.compute(s)["atk"]
		assert_true(Training.train(s, "power"))
		assert_near(Stats.compute(s)["atk"] / before, 1.0 + Balance.TRAINING_PCT / 100.0, 0.0001, "level %d" % level)


func test_every_tenth_level_gives_more() -> void:
	assert_near(Balance.training_mult(10) / Balance.training_mult(9),
		(1.0 + Balance.TRAINING_PCT / 100.0) * (1.0 + Balance.TRAINING_STEP_PCT / 100.0), 0.0001)
	var s := _state()
	assert_eq(Training.next_milestone(s, "power"), 10)
	s.training["power"] = 10
	assert_eq(Training.next_milestone(s, "power"), 20)


## A Big task on a full streak always buys a level, however far he is.
func test_a_big_task_is_always_worth_a_level() -> void:
	for category in ["health", "care"]:
		var currency: String = Journal.CATEGORIES[category][1]
		var pay: float = Journal.BASE_REWARD[currency] * Journal.TIER_MULT[2] * (1.0 + Journal.STREAK_BONUS_CAP)
		assert_true(Training.GROUPS.has(currency))
		assert_true(pay >= Balance.training_cost(currency, 500), "%s: %d for a level" % [currency, Balance.training_cost(currency, 500)])


func test_training_takes_its_own_currency() -> void:
	var s := PlayerState.new_game()
	assert_false(Training.train(s, "power"))
	s.currencies["hearts"] = 100
	assert_false(Training.train(s, "power"), "Hearts don't pay for the body")
	assert_true(Training.train(s, "vitality"))
	assert_eq(s.currencies["hearts"], 100 - Balance.training_cost("hearts", 0))


## Recovery heals more by every way he has, Courage hurts only bosses and Trial monsters.
func test_recovery_and_courage_in_a_fight() -> void:
	var s := _state()
	s.training["recovery"] = 40
	s.training["courage"] = 40
	var c := Combat.new(Stats.compute(s))
	c.hero_hp = 1.0
	var events: Array[Dictionary] = []
	c._heal(10.0, events)
	assert_near(c.hero_hp, 1.0 + 10.0 * Balance.training_mult(40), 0.001)
	var enemy := {"boss": false, "trial": false, "fury": false, "lifted": 0.0, "vuln": 0.0, "vuln_time": 0.0, "stagger": 0.0, "hp": 1.0, "max_hp": 1.0}
	assert_near(c._exposed(enemy), 1.0, 0.0001)
	enemy["boss"] = true
	assert_near(c._exposed(enemy), Balance.training_mult(40), 0.0001)


## Two drills from before there were six keep their levels.
func test_an_older_save_keeps_its_levels() -> void:
	var s := PlayerState.from_dict({"training": {"power": 7, "vitality": 3}})
	assert_eq([s.training["power"], s.training["vitality"], s.training["courage"]], [7, 3, 0])
