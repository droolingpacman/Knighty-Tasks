extends TestCase
## The shape of the year: how enemies toughen by stage, what promotions give, and what a late boss tests.


## ln of how much tougher `stage` is than the one before.
func _step(stage: int) -> float:
	return Balance.enemy_hp_log(stage) - Balance.enemy_hp_log(stage - 1)


func test_stages_toughen_more_slowly_as_they_go() -> void:
	for stage in range(2, Balance.BREATHER[0]):
		assert_true(_step(stage) < _step(stage - 1), "stage %d" % stage)
		assert_true(_step(stage) > 0.0)


func test_the_breather_is_easier_than_the_stages_around_it() -> void:
	var before := _step(Balance.BREATHER[0])
	var inside := _step(Balance.BREATHER[0] + 5)
	var after := _step(Balance.BREATHER[1] + 5)
	assert_true(inside < before * 0.9 and inside < after * 0.9, "%.3f, %.3f, %.3f" % [before, inside, after])
	assert_true(inside > 0.0, "(still tougher each time)")
	assert_eq(Balance.BREATHER[0], Promotion.required_stage(12), "from Lord Commander")
	assert_eq(Balance.BREATHER[1], Promotion.required_stage(14), "to Grave Knight")


func test_every_promotion_at_least_doubles_him() -> void:
	for rank in range(1, Promotion.RANKS.size()):
		assert_true(Promotion.rank_multiplier(rank) >= 2.0, Promotion.name_of(rank))
		assert_true(Promotion.rank_multiplier(rank) < 3.0, Promotion.name_of(rank))
