extends TestCase
## The monsters of the promotion Trials (Promotion.MONSTERS).

const KNIGHT := 38.0 ## His height in art pixels.


func _tall(kind: String) -> float:
	var info: Dictionary = EnemySprite.all()[kind]
	return info["feet"] + info["shadow"][2] + 1 - info["top"]


func test_every_rank_has_a_monster_of_its_own_that_is_drawn() -> void:
	assert_eq(Promotion.MONSTERS.size(), Promotion.RANKS.size())
	var seen := []
	for b in Biomes.LIST:
		seen.append_array(b["enemies"] + [b["boss"]])
	for rank in range(1, Promotion.RANKS.size()):
		var kind := Promotion.monster(rank)
		assert_false(kind in seen, "%s fights elsewhere too" % kind)
		seen.append(kind)
		assert_true(BattleView.ENTRANCES.has(Promotion.MONSTERS[rank][2]), "%s: how it comes in" % kind)
		assert_true(EnemySprite.all().has(kind), kind)
		assert_true(EnemySprite.all()[kind]["strike"].has("special"), "%s has a special attack" % kind)


func test_the_monsters_grow_up_the_ranks() -> void:
	var last := 0.0
	for rank in range(1, Promotion.RANKS.size()):
		var tall := _tall(Promotion.monster(rank))
		assert_true(tall > last * 0.9, "%s is smaller than the one before" % Promotion.monster(rank))
		last = maxf(last, tall)
	assert_true(_tall(Promotion.monster(1)) > KNIGHT * 1.3, "the first is bigger than an enemy")
	assert_true(last >= KNIGHT * 4.0, "the last looms")


func test_a_trial_monster_has_a_special_attack_that_leaves_its_average() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	s.best_stage = Promotion.required_stage(1)
	c._spawn_trial(s, [])
	var e: Dictionary = c.enemies[-1]
	assert_eq(e["kind"], Promotion.monster(1))
	var sum := 0.0
	var specials := 0
	for i in Combat.SPECIAL_EVERY:
		specials += int(Combat.is_special(e))
		sum += Combat._blow_mult(e)
		e["blows"] += 1
	assert_eq(specials, 1)
	assert_near(sum / Combat.SPECIAL_EVERY, 1.0, 0.001)


func test_sparring_with_any_monster_promotes_nobody() -> void:
	var s := PlayerState.new()
	var c := Combat.new(Stats.compute(s))
	c.request_sparring(17)
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 3000:
		for e in c.step(1.0 / 30.0, s, rng):
			seen[e["type"]] = true
			if e["type"] == "trial_spawned":
				assert_eq(c.enemies[-1]["kind"], "world_eater")
		if seen.has("trial_spawned") and not c.trial_active:
			break
	assert_true(seen.has("trial_spawned"))
	assert_false(c.trial_active, "the fight ends")
	assert_false(seen.has("trial_failed"), "and it's a fair one")
	assert_eq(s.rank, 0)
	c.request_trial()
	c.step(1.0 / 30.0, s, rng)
	assert_false(c.trial_active, "the real one still has to be earned")


func test_the_monsters_stand_on_the_road() -> void:
	# PixelLab draws a beast's far feet higher than its near ones; a sheet's "feet" row has to allow for that (TRIALS'
	# "depth" in characters.py), or it seems to float.
	for rank in range(1, Promotion.RANKS.size()):
		var kind := Promotion.monster(rank)
		var info: Dictionary = EnemySprite.all()[kind]
		var sheet: Image = load(EnemySprite.SHEET % kind).get_image()
		var side := sheet.get_width() / int(info["cols"])
		for anim in ["walk", "attack", "special"]:
			for column in int(info["cols"]):
				var cell := sheet.get_region(Rect2i(column * side, info["rows"].find(anim) * side, side, side))
				var lowest := cell.get_used_rect().end.y - 1
				assert_true(lowest >= info["feet"] - 2, "%s, %s frame %d: %d rows over the road" % [kind, anim, column, info["feet"] - lowest])


func test_sparring_is_won_whatever_the_gear() -> void:
	# Late rings make a rare crit worth hundreds of blows. Sized by the average blow, the monster outlasted a knight whose crits
	# didn't come.
	for geared in [false, true]:
		var s := PlayerState.new()
		if geared:
			Cheats.unlock_all_gear(s)
			for slot in s.equipped:
				s.equipped[slot] = Balance.RANKS - 1
		for luck in 20:
			var c := Combat.new(Stats.compute(s))
			c.request_sparring(1)
			var rng := RandomNumberGenerator.new()
			rng.seed = luck
			var from := -1
			var won := -1
			for i in 2000:
				for e in c.step(1.0 / 30.0, s, rng):
					if e["type"] == "trial_spawned":
						from = i
					elif e["type"] == "kill" and from >= 0:
						won = i - from
				if from >= 0 and not c.trial_active:
					break
			assert_true(won > 5 * 30, "geared %s, luck %d: beaten, and not before it can be seen (%d frames)" % [geared, luck, won])


func test_every_monster_has_a_name_a_frame_and_a_card() -> void:
	var seen := []
	for rank in range(1, Promotion.RANKS.size()):
		var kind := Promotion.monster(rank)
		var name := Promotion.monster_name(rank)
		assert_false(name in seen, name)
		seen.append(name)
		var card := Promotion.monster_card(rank)
		assert_true(card[0] != "")
		assert_eq(name, card[0] if card[1] == "" else "%s, %s" % card)
		assert_true(UITheme.outlined_label(name, 22).get_minimum_size().x <= BossBar.BAR.x + 2.0 * BossBar.FRAME_END, "%s fits over its bar" % name)
		var frame: Texture2D = load(BossBar.FRAME % kind)
		assert_eq(frame.get_size(), (BossBar.BAR / BattleView.PIXEL_SCALE) + Vector2(BossBar.HOLE.x * 2.0, BossBar.HOLE.y * 2.0))
		var hole := frame.get_image().get_region(Rect2i(Vector2i(BossBar.HOLE), Vector2i(BossBar.BAR / BattleView.PIXEL_SCALE)))
		assert_true(hole.is_invisible(), "%s: the bar shows through" % kind)


func test_every_twist_says_what_it_does() -> void:
	for kind in Promotion.TWISTS:
		var twist: Dictionary = Promotion.TWISTS[kind]
		assert_true(twist["text"].length() <= 50, twist["text"])
	for word in BattleView.TWIST_WORDS:
		assert_true(Promotion.TWISTS.values().any(func(t): return t["kind"] == word), word)
