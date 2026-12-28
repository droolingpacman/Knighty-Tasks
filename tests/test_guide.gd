extends TestCase
## The tutorial on screen (scripts/ui/guide.gd): Vesper's words, her light and the way to each favor.

var _game: Node
var _saved: Array
var _main: Control
var _guide: Control


func _setup() -> PlayerState:
	_game = Engine.get_main_loop().root.get_node("Game")
	_saved = [_game.state, _game.journal]
	_game.state = PlayerState.new_game()
	_game.journal = Journal.new()
	_main = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(_main)
	_guide = _main.find_child("Guide", true, false)
	return _game.state


func _teardown() -> void:
	_main.free()
	_game.state = _saved[0]
	_game.journal = _saved[1]
	_game.changed.emit()


func test_every_favor_has_a_target_all_the_way() -> void:
	var s := _setup()
	var nav: Control = _main.find_child("Nav", true, false)
	for i in VesperFavors.count():
		s.errand = i
		nav.open(5) # home
		var way := VesperFavors.way(VesperFavors.STEPS[i], s, _game.journal, DayKey.today())
		var hops := 0
		while hops < 4: # follow her light: tab, sub-page or the shop's door, thing
			var target: Control = _main.guide_step(way)
			assert_true(target != null and target.is_visible_in_tree(), "favor %d, hop %d: %s" % [i, hops, way])
			hops += 1
			if way["page"] == "Battle" or (target.get_parent() != nav and target.name != "ShopDoor" and target.theme_type_variation != "PageTab"):
				break
			(target as Button).pressed.emit()
		assert_true(hops < 4, "favor %d never gets there" % i)
	_teardown()


func test_she_asks_once_then_waits_for_progress() -> void:
	var s := _setup()
	assert_false(_guide.says.speaking(), "not at once")
	_guide._follow(5.0)
	assert_eq(_guide.says.speech.text, VesperFavors.STEPS[0][5])
	assert_eq(s.vesper["favor"], 0)
	_guide.says.stop()
	_guide._follow(5.0)
	assert_false(_guide.says.speaking(), "asked only once")
	assert_true(_guide._point > 0.0, "an early favor's light stays")
	s.growth["atk"] = 1
	_guide._follow(0.1)
	assert_eq(_guide._point, 0.0, "it goes once there's progress")
	_guide.open_favors()
	_guide.find_children("*", "FavorsDialog", true, false)[0].hide()
	assert_true(_guide._point > 0.0, "and comes back after a look at her menu")
	s.growth["atk"] = 5
	_guide._follow(0.1)
	assert_eq(_guide._point, 0.0, "done: the card glows instead")
	_teardown()


func test_a_later_light_goes_by_itself() -> void:
	var s := _setup()
	s.errand = 10
	_guide._follow(5.0)
	assert_true(_guide._point > 0.0)
	_guide._follow(_guide.POINT_SECONDS + 1.0)
	assert_true(_guide._point <= 0.0)
	_teardown()


func test_she_keeps_quiet_during_a_boss_fight() -> void:
	var s := _setup()
	var was: bool = _game.combat.boss_active
	_game.combat.boss_active = true
	_guide._follow(5.0)
	assert_false(_guide.says.speaking())
	assert_eq(s.vesper["favor"], -1, "she'll ask later")
	_game.combat.boss_active = was
	_teardown()


func test_her_menu_shows_the_favor_and_pays_it() -> void:
	var s := _setup()
	var button: Control = _main.find_children("*", "FavorButton", true, false)[0]
	button.refresh()
	assert_true(button.visible)
	assert_false(button._dot.visible, "nothing to claim")
	button.pressed.emit()
	var d: Window = _guide.find_children("*", "FavorsDialog", true, false)[0]
	assert_eq(d.speech.text, VesperTales.line(0, false))
	assert_eq(d.hint.text, VesperFavors.HINTS["growth"], "and where to go")
	assert_false(d._claim.visible)
	assert_true(d.size.y < 700, "a small menu, not %d px tall" % d.size.y)
	assert_true(_main.find_child("Nav", true, false).at_home(), "the page stays as it was")
	s.growth["atk"] = 5
	s.growth["hp"] = 5
	_game.changed.emit()
	assert_true(button._dot.visible, "one to claim")
	assert_true(d._claim.visible)
	assert_eq(d.speech.text, VesperTales.line(0, true), "her thanks")
	assert_false(d.hint.visible)
	d._claim.pressed.emit()
	assert_eq(s.errand, 1)
	assert_true(d.visible, "open while the next can be claimed too")
	d._claim.pressed.emit()
	assert_eq(s.errand, 2)
	assert_false(d.visible, "then it closes, and she asks for the next")
	s.errand = VesperFavors.count()
	button.refresh()
	assert_false(button.visible, "gone after the last")
	_teardown()


func test_her_last_words_come_with_the_last_claim() -> void:
	var s := _setup()
	s.errand = VesperFavors.count() - 1
	s.rank = 6
	_game.claim_favor()
	assert_eq(_guide.says.speech.text, VesperFavors.LAST_WORDS)
	_teardown()


func test_in_the_shop_she_speaks_from_her_counter() -> void:
	_setup()
	_main.find_child("Nav", true, false).open(6)
	_guide._follow(5.0)
	assert_eq(_main.shopkeeper().speech.text, VesperFavors.STEPS[0][5])
	assert_false(_guide.says.speaking(), "not in two places at once")
	_teardown()


func test_her_light_is_part_of_what_it_lights() -> void:
	_setup()
	_guide._follow(5.0)
	_guide._find_target(0.0)
	_guide._light_up(_guide._target)
	var light: Lamplight = _guide._light
	assert_eq(light.get_parent(), _guide._target)
	assert_eq(light.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	_guide._light_up(_guide._target)
	assert_eq(_guide._light, light, "one light, not one a frame")
	_guide._light_up(null)
	light._process(Lamplight.FADE)
	assert_true(light.is_queued_for_deletion(), "it fades and goes")
	_teardown()


func test_light_lands_on_the_plate() -> void:
	var tile := CollectionTile.new(Vector2(100, 100), true)
	assert_eq(Lamplight.plate_of(tile), Rect2(0, 0, 100, 100), "the frame, not the bar and name under it")
	tile.free()
	var item := ItemCell.new()
	item.show_item(PlayerState.new(), "weapon", 0)
	assert_eq(Lamplight.plate_of(item), Rect2(Vector2.ZERO, ItemCell.SIZE).grow(9), "the drawn border's edge, past the tile")
	item.free()
	var tab := Button.new()
	tab.theme_type_variation = "PageTab"
	tab.size = Vector2(116, 58)
	assert_eq(Lamplight.plate_of(tab), Rect2(0, 9, 116, 40), "the small plate, not the tall touch area")
	tab.free()


func test_an_empty_gear_slot_points_to_the_weapons() -> void:
	var s := _setup()
	_main.find_child("Nav", true, false).open(2)
	var ring: Button = _main.find_children("*", "Button", true, false).filter(
		func(b): return b.theme_type_variation == "PageTab" and b.text == "Ring")[0]
	assert_eq(s.equipped["ring"], -1)
	ring.pressed.emit()
	var way := VesperFavors.way(["enhance", "", 3, 1, 1, ""], s, _game.journal, DayKey.today())
	var target: Button = _main.guide_step(way)
	assert_eq(target.text, "Weapon")
	target.pressed.emit()
	assert_true(_main.guide_step(way) is CollectionTile, "then what's worn there")
	_teardown()
