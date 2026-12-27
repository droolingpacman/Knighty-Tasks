extends TestCase
## The shape of the year: how enemies toughen by stage, what promotions give, and what a late boss tests.


## ln of how much tougher `stage` is than the one before.
func _step(stage: int) -> float:
	return Balance.enemy_hp_log(stage) - Balance.enemy_hp_log(stage - 1)


func test_stages_toughen_more_slowly_as_they_go() -> void:
	for stage in range(2, Promotion.RANKS[-1][1]):
		assert_true(_step(stage) < _step(stage - 1), "stage %d" % stage)
		assert_true(_step(stage) > 0.0)


func test_every_promotion_at_least_doubles_him() -> void:
	for rank in range(1, Promotion.RANKS.size()):
		assert_true(Promotion.rank_multiplier(rank) >= 2.0, Promotion.name_of(rank))
		assert_true(Promotion.rank_multiplier(rank) < 3.0, Promotion.name_of(rank))
