extends TestCase
## Offline earnings: paid at a cold start and on coming back to a game frozen in the background.


func test_a_short_absence_pays_nothing() -> void:
	var s := PlayerState.new()
	assert_true(Offline.collect(s, Offline.MIN_SECONDS).is_empty())
	assert_eq(s.gold, PlayerState.new().gold)


func test_time_away_pays_gold_and_exp() -> void:
	var s := PlayerState.new()
	var gold_before := s.gold
	var st := Stats.compute(s)
	var paid := Offline.collect(s, 3600.0)
	assert_eq(paid["gold"], Combat.offline_gold(st, s.stage, 3600.0, Promotion.offline_hours(s.rank)))
	assert_eq(s.gold, gold_before + paid["gold"])
	assert_true(paid["exp"] > 0.0)
	assert_eq(paid["seconds"], 3600.0)
	assert_eq(paid["from_level"], 1)


func test_payout_stops_at_the_rank_cap() -> void:
	var s := PlayerState.new()
	var cap := Promotion.offline_hours(s.rank) * 3600.0
	var paid := Offline.collect(s, cap * 3.0)
	assert_eq(paid["seconds"], cap)
	assert_eq(paid["gold"], Offline.collect(PlayerState.new(), cap)["gold"])


## Frames a few milliseconds apart never add up to a payout; a frozen stretch is paid once.
func test_a_frozen_stretch_is_counted_once() -> void:
	var o := Offline.new()
	var t := 1_000_000.0
	assert_eq(o.gap(t), 0.0, "the first frame has nothing to measure from")
	for i in 100:
		t += 0.016
		assert_true(o.gap(t) < Offline.MIN_SECONDS)
	t += 7200.0 # two hours in the background
	assert_true(absf(o.gap(t) - 7200.0) < 0.001)
	assert_true(o.gap(t + 0.016) < Offline.MIN_SECONDS, "the next frame doesn't pay again")


func test_a_clock_set_back_pays_nothing() -> void:
	var o := Offline.new()
	o.gap(1_000_000.0)
	assert_eq(o.gap(990_000.0), 0.0)
