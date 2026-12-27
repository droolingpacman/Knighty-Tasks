extends TestCase


func test_base_stats() -> void:
	var st := Stats.compute(PlayerState.new())
	assert_eq(st["atk"], Balance.BASE_ATK)
	assert_eq(st["hp"], Balance.BASE_HP)
	assert_eq(st["crit_rate"], Balance.BASE_CRIT_RATE)


func test_growth_buys_until_out_of_gold() -> void:
	var s := PlayerState.new()
	s.gold = Balance.growth_cost("atk", 0) + Balance.growth_cost("atk", 1)
	assert_eq(Growth.buy(s, "atk", 10), 2)
	assert_eq(s.growth["atk"], 2)
	assert_eq(s.gold, 0.0)
	assert_eq(Stats.compute(s)["atk"], Balance.BASE_ATK + 2 * Balance.ATK_PER_LEVEL)


func test_growth_cap() -> void:
	var s := PlayerState.new()
	s.gold = 1e300
	s.growth["crit_rate"] = Balance.growth_max_level("crit_rate") - 1
	assert_eq(Growth.buy(s, "crit_rate", 5), 1)
	assert_true(Growth.is_maxed(s, "crit_rate"))


func test_equipped_and_owned_weapon_effects() -> void:
	var s := PlayerState.new()
	Armory.add_item(s, "weapon", 0) # equipped
	var eff := Balance.item_effect(0, 0)
	var expected := Balance.BASE_ATK * (1.0 + (eff + eff * Balance.OWNED_EFFECT_RATIO) / 100.0)
	assert_true(is_equal_approx(Stats.compute(s)["atk"], expected))


func test_short_numbers() -> void:
	assert_eq(Stats.short(999), "999")
	assert_eq(Stats.short(1234), "1.23K")
	assert_eq(Stats.short(45600), "45.6K")
	assert_eq(Stats.short(5e9), "5.00B")


func test_save_round_trip() -> void:
	var s := PlayerState.new()
	s.gold = 123.5
	s.currencies["stars"] = 7
	s.growth["hp"] = 3
	Armory.add_item(s, "ring", 9)
	s.stage = 12
	s.appearance["coat"] = 2
	var json := JSON.stringify(s.to_dict())
	var back := PlayerState.from_dict(JSON.parse_string(json))
	assert_eq(back.gold, 123.5)
	assert_eq(back.currencies["stars"], 7)
	assert_eq(back.growth["hp"], 3)
	assert_eq(back.equipped["ring"], 9)
	assert_true(back.items.has("ring_9"))
	assert_eq(back.stage, 12)
	assert_eq(back.appearance["coat"], 2)
	assert_eq(typeof(back.growth["hp"]), TYPE_INT, "(ints survive JSON)")


func test_stat_text() -> void:
	assert_eq(Stats.text("atk", 2140.0), "2.14K")
	assert_eq(Stats.text("crit_rate", 0.082), "8.2%")
	assert_eq(Stats.text("crit_dmg", 8.54), "854%")
	assert_eq(Stats.text("crit_dmg", 1495.65), "149K%", "long percentages are shortened")
	assert_eq(Stats.text("atk_speed", 1.0), "1.00/s")
	assert_eq(Stats.text("gold_find", 4.67), "+367%")
	assert_eq(Stats.change_text("atk", 2140.0, 2990.0), "2.14K → 2.99K")
	assert_eq(Stats.change_text("atk_speed", 1.0, 1.005), "1.00/s (+0.5%)", "tiny steps show the gain")


func test_growth_preview_leaves_the_state_alone() -> void:
	var s := PlayerState.new()
	var p := Growth.preview(s, "growth", "atk", 10, "atk")
	assert_eq(p[0], Stats.compute(s)["atk"])
	assert_eq(p[1], Balance.BASE_ATK + Balance.ATK_PER_LEVEL * 10)
	assert_eq(s.growth["atk"], 0, "the preview undoes its trial levels")
	var t := Growth.preview(s, "attributes", "might", 1, "atk")
	assert_true(t[1] > t[0])
	assert_eq(s.attributes["might"], 0)
