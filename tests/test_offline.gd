extends TestCase
## Offline earnings: worked out at a cold start and on coming back to a game frozen in the background, kept in the save,
## and paid when the player taps the sack.


func _reload(s: PlayerState) -> PlayerState:
	return PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func test_a_short_absence_earns_nothing() -> void:
	var s := PlayerState.new()
	assert_false(Offline.gather(s, Offline.MIN_SECONDS))
	assert_false(Offline.is_waiting(s))
	assert_eq(Offline.collect(s), {})


func test_time_away_waits_until_it_is_collected() -> void:
	var s := PlayerState.new()
	var before := [s.gold, s.hero_exp, s.hero_level]
	var st := Stats.compute(s)
	assert_true(Offline.gather(s, 3600.0))
	assert_eq([s.gold, s.hero_exp, s.hero_level], before, "nothing is paid before the tap")
	var paid := Offline.collect(s)
	assert_eq(paid["gold"], Combat.offline_gold(st, s.stage, 3600.0, INF))
	assert_eq(paid["exp"], Combat.offline_exp(st, s.stage, 3600.0, INF))
	assert_eq(paid["seconds"], 3600.0)
	assert_eq(paid["from_level"], 1)
	assert_eq(s.gold, before[0] + paid["gold"])
	assert_true(s.hero_level > 1 or s.hero_exp > 0.0)
	assert_false(Offline.is_waiting(s))
	assert_eq(Offline.collect(s), {}, "paid once")
	assert_eq(s.gold, before[0] + paid["gold"])


func test_another_absence_adds_to_what_waits() -> void:
	var s := PlayerState.new()
	Offline.gather(s, 3600.0)
	var first: Dictionary = s.spoils.duplicate()
	Offline.gather(s, 3600.0)
	assert_eq(s.spoils["gold"], first["gold"] * 2.0)
	assert_eq(s.spoils["exp"], first["exp"] * 2.0)
	assert_eq(s.spoils["seconds"], 7200.0)


## The rank's cap counts for everything waiting, not for each absence.
func test_the_sack_fills_up() -> void:
	var s := PlayerState.new()
	var cap := Promotion.offline_hours(s.rank) * 3600.0
	Offline.gather(s, cap - 3600.0)
	assert_eq(Offline.room(s), 3600.0)
	Offline.gather(s, cap * 3.0)
	assert_eq(s.spoils["seconds"], cap)
	assert_eq(Offline.room(s), 0.0)
	var full: Dictionary = s.spoils.duplicate()
	assert_false(Offline.gather(s, 3600.0))
	assert_eq(s.spoils, full)
	s.rank = Promotion.OFFLINE_RANKS[0]
	assert_eq(Offline.room(s), 7200.0, "a promotion makes room")
	Offline.collect(s)
	assert_eq(Offline.room(s), Promotion.offline_hours(s.rank) * 3600.0)


func test_what_waits_is_saved() -> void:
	var s := PlayerState.new_game()
	Offline.gather(s, 7200.0)
	var back := _reload(s)
	assert_eq(back.spoils, s.spoils)
	assert_eq(Offline.collect(back)["gold"], s.spoils["gold"])
	assert_false(Offline.is_waiting(_reload(back)), "and that it was paid")


func test_a_save_without_a_sack_or_a_broken_one_loads() -> void:
	var empty := PlayerState.new().spoils
	assert_eq(PlayerState.from_dict({}).spoils, empty)
	assert_eq(PlayerState.from_dict({"spoils": {"gold": -5.0, "exp": "x"}}).spoils, empty)
	assert_eq(PlayerState.from_dict({"spoils": 3}).spoils, empty)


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
