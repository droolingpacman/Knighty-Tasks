extends TestCase
## The monsters of the promotion Trials (Promotion.MONSTERS).

const KNIGHT := 38.0 ## His height in art pixels.


func _tall(kind: String) -> float:
	var info: Dictionary = EnemySprite.all()[kind]
	return info["feet"] + 1 - info["top"]


func test_every_rank_has_a_monster_of_its_own_that_is_drawn() -> void:
	assert_eq(Promotion.MONSTERS.size(), Promotion.RANKS.size())
	var seen := []
	for b in Biomes.LIST:
		seen.append_array(b["enemies"] + [b["boss"]])
	for rank in range(1, Promotion.RANKS.size()):
		var kind := Promotion.monster(rank)
		if kind == "rival": # still to be drawn
			continue
		assert_false(kind in seen, "%s fights elsewhere too" % kind)
		seen.append(kind)
		assert_true(BattleView.ENTRANCES.has(Promotion.MONSTERS[rank][2]), "%s: how it comes in" % kind)
		assert_true(EnemySprite.all().has(kind), kind)
		assert_true(EnemySprite.all()[kind]["strike"].has("special"), "%s has a special attack" % kind)


func test_the_monsters_grow_up_the_ranks() -> void:
	var last := 0.0
	for rank in range(1, Promotion.RANKS.size()):
		if Promotion.monster(rank) == "rival":
			continue
		var tall := _tall(Promotion.monster(rank))
		assert_true(tall > last * 0.95, "%s is smaller than the one before" % Promotion.monster(rank))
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
