extends TestCase
## The cat by the road (CatCameo): how often it turns up, and its little scenes.

const PX := 3.0
const HERO_X := 180.0
const WIDTH := 720.0
const TODAY := "2026-12-16"

var _cats: Array[Node] = []


func _cat(scene: String, which := "tux") -> CatCameo:
	var rng := RandomNumberGenerator.new()
	var c := CatCameo.make(rng, which, scene)
	c.scale = Vector2(PX, PX)
	Engine.get_main_loop().root.add_child(c)
	_cats.append(c)
	c.world_x = 150.0 # well ahead of the knight at distance 0
	return c


func _teardown() -> void:
	for c in _cats:
		c.free()
	_cats.clear()


## Runs the knight toward the cat for `seconds`, as Combat would scroll the road.
func _run(c: CatCameo, from: float, seconds: float, speed := 25.0) -> float:
	var d := from
	var t := 0.0
	while t < seconds and not c.gone:
		d += speed * 0.05
		c.step(0.05, d, HERO_X, 400.0, WIDTH, PX)
		t += 0.05
	return d


func test_cats_turn_up_now_and_then_and_always_with_the_cheat() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var s := PlayerState.new()
	var hits := 0
	for i in 2000:
		s.cat_day = ""
		if CatCameo.roll(s, TODAY, rng, CatCameo.CHANCE):
			hits += 1
	assert_true(hits > 50 and hits < 115, "about one stage in 25 (%d of 2000)" % hits)
	for i in 20:
		assert_true(CatCameo.roll(s, TODAY, rng, CatCameo.CHANCE, true), "the cheat brings one every time")


func test_one_cat_a_day() -> void:
	var rng := RandomNumberGenerator.new()
	var s := PlayerState.new()
	assert_true(CatCameo.roll(s, TODAY, rng, 0.0, true))
	assert_eq(s.cat_day, "", "the cheat's cats don't count")
	assert_true(CatCameo.roll(s, TODAY, rng, 1.0))
	assert_false(CatCameo.roll(s, TODAY, rng, 1.0), "the day has had its cat")
	assert_true(CatCameo.roll(s, DayKey.shift(TODAY, 1), rng, 1.0), "another tomorrow")


func test_the_day_of_the_last_cat_is_saved() -> void:
	var s := PlayerState.new()
	s.cat_day = TODAY
	assert_eq(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).cat_day, TODAY)
	assert_eq(PlayerState.from_dict({}).cat_day, "", "an older save")
	assert_eq(PlayerState.from_dict({"cat_day": "soon"}).cat_day, "")


## The camp's visits share the day's one cat with the road, and one nobody would see never comes.
func test_the_road_and_the_camp_share_the_days_cat() -> void:
	var game = Engine.get_main_loop().root.get_node("Game")
	var saved = game.state
	game.state = PlayerState.new_game()
	var camp := CampScene.new()
	Engine.get_main_loop().root.add_child(camp)
	var visits := 0
	for i in 60:
		camp.arrive()
		visits += int(camp.has_cat())
	assert_eq(visits, 1, "one visit of the day's 60")
	assert_eq(game.state.cat_day, Vesper.now()["day"])
	var view := BattleView.new()
	view.size = Vector2(WIDTH, 460)
	Engine.get_main_loop().root.add_child(view)
	for i in 300:
		game.state.stage += 1
		view._sync_cat(0.1)
		assert_true(view._cat == null)
	game.state.cat_day = ""
	view.hide()
	for i in 300:
		game.state.stage += 1
		view._sync_cat(0.1)
	assert_eq(game.state.cat_day, "", "none while the battle is out of sight")
	view.free()
	camp.free()
	game.state = saved


func test_make_picks_the_cat_and_scene_asked_for() -> void:
	var c := _cat("groom", "coon")
	assert_eq(c.cat, "coon")
	assert_eq(c.scene, "groom")
	assert_eq(c.hframes, CatCameo.F.size(), "one frame per pose in the sheet")
	_teardown()


func test_cats_wait_until_the_knight_comes_near() -> void:
	var c := _cat("startle")
	c.step(0.05, 0.0, HERO_X, 400.0, WIDTH, PX)
	assert_eq(c.phase, "idle", "far off, it just sits")
	_run(c, 0.0, 8.0)
	assert_true(c.phase in ["react", "leave"] or c.gone, "it reacts as the knight comes near")
	_teardown()


func test_a_startled_cat_bolts_off_screen() -> void:
	var c := _cat("startle")
	_run(c, 0.0, 20.0)
	assert_true(c.gone, "it runs away and is gone")
	assert_true(c.flip_h, "running away from the knight, to the right")
	_teardown()


func test_a_sleeping_cat_stays_asleep_and_scrolls_away() -> void:
	var c := _cat("sleep")
	_run(c, 0.0, 30.0)
	assert_true(c.gone, "the knight runs past it")
	assert_true(c.frame in [CatCameo.F["sleep1"], CatCameo.F["sleep2"]], "it never wakes up")
	_teardown()


func test_a_following_cat_sits_while_the_knight_fights() -> void:
	var c := _cat("follow")
	var d := _run(c, 0.0, 5.0)
	assert_eq(c.phase, "react", "trotting along")
	var x := c.world_x
	c.step(0.05, d, HERO_X, 400.0, WIDTH, PX) # the road stops: a fight
	c.step(0.05, d, HERO_X, 400.0, WIDTH, PX)
	assert_eq(c.world_x, x, "it waits")
	assert_true(c.frame in [CatCameo.F["sit"], CatCameo.F["sit_blink"]])
	_teardown()


func test_every_scene_plays_through_without_errors() -> void:
	for scene in CatCameo.SCENES:
		for which in CatCameo.CATS:
			var c := _cat(scene, which)
			_run(c, 0.0, 40.0)
			assert_true(c.gone, "%s %s ends off screen" % [which, scene])
	_teardown()


func test_the_cheat_brings_a_cat_at_every_stage() -> void:
	var game = Engine.get_main_loop().root.get_node("Game")
	var saved = game.state
	game.state = PlayerState.new_game()
	game.state.settings["dev_cats"] = true
	var view := BattleView.new()
	view.size = Vector2(WIDTH, 460)
	Engine.get_main_loop().root.add_child(view)
	view._sync_cat(0.1)
	assert_true(view._cat != null, "a cat at the start of the stage")
	view._cat.gone = true
	view._sync_cat(0.1)
	assert_true(view._cat == null, "it leaves")
	game.state.stage += 1
	view._sync_cat(0.1)
	assert_true(view._cat != null, "and another at the next stage")
	game.state.settings["dev_cats"] = false
	game.state.stage += 1
	view._cat.gone = true
	view._sync_cat(0.1)
	view.free()
	game.state = saved
