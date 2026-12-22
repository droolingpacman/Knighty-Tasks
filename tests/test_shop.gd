extends TestCase
## The Shop: prices, the free pull each day, and how it's saved.

const TODAY := "2026-12-22"


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	return r


func test_prices_by_banner() -> void:
	assert_eq(Shop.currency("weapon"), "stars")
	assert_eq(Shop.currency(Shop.SKILL), "scrolls")
	var s := PlayerState.new()
	s.currencies["scrolls"] = Shop.cost(Shop.SKILL, 10) - 3
	assert_eq(Shop.missing(s, Shop.SKILL, 10), 3)
	assert_eq(Shop.pull(s, Shop.SKILL, 10, _rng()), [], "not enough")
	assert_eq(s.summons["skill"]["pulls"], 0)
	s.currencies["stars"] = 12
	assert_eq(Shop.pull(s, "armor", 10, _rng()).size(), 10)
	assert_eq(s.currencies["stars"], 12 - Shop.cost("armor", 10))


func test_one_free_pull_a_day_on_any_banner() -> void:
	var s := PlayerState.new()
	assert_true(Shop.free_ready(s, TODAY), "a new player has one")
	assert_eq(Shop.pull_free(s, "accessory", TODAY, _rng()).size(), 1)
	assert_eq(s.summons["accessory"]["pulls"], 1, "it counts toward the summon level")
	assert_eq(Shop.pull_free(s, Shop.SKILL, TODAY, _rng()), [], "one for all banners")
	assert_true(Shop.free_ready(s, "2026-12-23"), "back the next day")
	assert_false(Shop.free_ready(s, "2026-12-21"), "but not by setting the clock back")


func test_a_free_pull_dated_far_ahead_does_not_lock_it() -> void:
	var s := PlayerState.new()
	s.free_pull_day = "2031-01-01" # taken while the phone's clock was wrong
	assert_true(Shop.free_ready(s, TODAY))


func test_free_pull_day_is_saved() -> void:
	var s := PlayerState.new()
	Shop.pull_free(s, "weapon", TODAY, _rng())
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	assert_eq(PlayerState.from_dict(d).free_pull_day, TODAY)
	d.erase("free_pull_day") # a save from before the Shop
	d["summons"]["weapon"] = {"pulls": 320, "pity": 41}
	var old := PlayerState.from_dict(d)
	assert_true(Shop.free_ready(old, TODAY))
	assert_eq(old.summons["weapon"], {"pulls": 320, "pity": 41}, "summon progress carries over")
	d["free_pull_day"] = "soon"
	assert_eq(PlayerState.from_dict(d).free_pull_day, "", "a broken value reads as never")


func test_skill_odds_stop_at_the_top_skill_grade() -> void:
	for level in range(1, Balance.SUMMON_LEVEL_PULLS.size() + 1):
		var odds := Shop.odds(Shop.SKILL, level)
		assert_eq(odds.size(), SkillDB.MAX_GRADE + 1)
		var total := 0.0
		for v in odds:
			total += v
		assert_near(total, 100.0, 0.001, "level %d" % level)
	assert_eq(Shop.pity_grade(Shop.SKILL, 10), SkillDB.MAX_GRADE)
	assert_eq(Shop.pity_grade("weapon", 10), Balance.pity_grade(10))
