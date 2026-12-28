extends TestCase
## Self › Look (scripts/ui/look_panel.gd): what a tap puts on him, and what it leaves alone.

var _game: Node
var _saved: Array
var _panel: LookPanel


func _setup() -> void:
	var root: Window = Engine.get_main_loop().root
	_game = root.get_node("Game")
	_saved = [_game.state, _game.journal]
	_game.state = PlayerState.new_game()
	_game.journal = Journal.new()
	_panel = LookPanel.new()
	root.add_child(_panel)


func _teardown() -> void:
	_panel.free()
	_game.state = _saved[0]
	_game.journal = _saved[1]


func test_a_tap_picks_every_choice() -> void:
	_setup()
	var look: Dictionary = _game.state.appearance
	for opt in HeroLook.options():
		var picks: Array = _panel._picks[opt[0]]
		assert_eq(picks.size(), opt[2].size(), opt[0])
		for i in picks.size():
			picks[i].pressed.emit()
			assert_eq(HeroLook.picked(look, opt[0]), i, opt[0])
			assert_true(picks[i].selected, "%s %d is marked" % [opt[0], i])
			assert_eq(_panel._values[opt[0]].text, opt[2][i])
	_teardown()


func test_every_choice_shows_a_color_or_a_word() -> void:
	for opt in HeroLook.options():
		if opt[0] == "hair_style":
			continue
		for i in opt[2].size():
			assert_true(not HeroLook.shades(opt[0], i).is_empty() or LookPanel.WORDS.has(opt[2][i]), "%s: %s" % [opt[0], opt[2][i]])


func test_a_locked_outfit_shows_its_goal_and_stays_off() -> void:
	_setup()
	_panel._outfits["grave_crown"].pressed.emit()
	assert_eq(_game.state.appearance["outfit"], "")
	assert_eq(_panel._goal_name.text, "Grave Crown")
	assert_eq(_panel._goal_count.text, "0/1000")
	_panel._outfits[""].pressed.emit()
	assert_eq(_panel._goal_name.text, "Next: Wayfarer's Hood")
	_teardown()


func test_only_armor_he_owns_and_the_coat_while_he_wears_it() -> void:
	_setup()
	_panel.show_group("clothes")
	assert_false(_panel._worn["armor_9"].visible)
	assert_false(_panel._slabs["coat"].visible)
	_panel._worn[HeroLook.WORN_COAT].pressed.emit()
	assert_eq(_game.state.appearance["worn"], HeroLook.WORN_COAT)
	assert_true(_panel._slabs["coat"].visible)
	_teardown()


func test_it_says_when_an_outfit_hides_a_choice() -> void:
	_setup()
	_game.state.appearance["outfit"] = "void_shroud"
	_panel.refresh()
	assert_true(_panel._notes["hair_style"].visible)
	assert_true(_panel._notes["scarf"].visible)
	_game.state.appearance["outfit"] = "bone_mask"
	_panel.refresh()
	assert_false(_panel._notes["hair_style"].visible)
	assert_false(_panel._notes["scarf"].visible)
	_teardown()
