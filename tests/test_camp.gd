extends TestCase
## The camp: its light and seasons (Camp), the page (CampScreen) and the way in and out of the Shop.

const HOME := 5
const CAMP := 4
const SHOP := 6

var _game: Node
var _saved: Array
var _main: Control
var _nav: Control
var _camp: Control


func _setup() -> PlayerState:
	_game = Engine.get_main_loop().root.get_node("Game")
	_saved = [_game.state, _game.journal]
	_game.state = PlayerState.new_game()
	_game.journal = Journal.new()
	_main = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(_main)
	_nav = _main.find_child("Nav", true, false)
	_camp = _main.find_children("*", "CampScreen", true, false)[0]
	return _game.state


func _teardown() -> void:
	_nav.open(HOME)
	_main.free()
	Vesper.clock = {}
	_game.state = _saved[0]
	_game.journal = _saved[1]
	_game.changed.emit()


func test_the_hours() -> void:
	var at := []
	for hour in [0, 4, 5, 7, 8, 16, 17, 19, 20, 23]:
		at.append(Camp.time_of(hour))
	assert_eq(at, ["night", "night", "dusk", "dusk", "day", "day", "dusk", "dusk", "night", "night"])


func test_snow_and_decorations() -> void:
	assert_true(Camp.snows("2026-12-01", "keep"))
	assert_true(Camp.snows("2027-02-28", "keep"))
	assert_false(Camp.snows("2027-03-01", "keep"))
	assert_true(Camp.snows("2026-07-06", "frostpass"), "always in Frostfang")
	assert_eq(Camp.decoration("2026-10-31"), "pumpkin")
	assert_eq(Camp.decoration("2026-11-01"), "")
	assert_eq(Camp.decoration("2026-12-25"), "fir")


func test_every_land_has_a_horizon() -> void:
	for land in Biomes.LIST:
		assert_eq(Vector2i(Camp.far_layer(land["id"]).get_size()), Vector2i(320, 137), land["id"])
		assert_true(Camp.night_sky(land["id"]) != null)


func test_he_can_sit_in_everything_he_wears() -> void:
	var sitting := SeatedHero.new()
	var look := HeroLook.default_look()
	for outfit: String in [""] + Outfits.LIST.map(func(o): return o["id"]):
		look["outfit"] = outfit
		for grade in range(-1, Balance.GRADES.size()):
			sitting.apply_look(look, 3, grade)
			for slot: String in ["body", "legs", "face", "hair"]:
				var sprite: Sprite2D = sitting._layers[slot]
				assert_true(sprite.visible and sprite.texture != null, "%s, armor %d: %s" % [outfit, grade, slot])
	sitting.free()


func test_the_camp_takes_the_battles_space() -> void:
	_setup()
	var battle: Control = _main.find_children("*", "BattleView", true, false)[0]
	var sound: Node = Engine.get_main_loop().root.get_node("Sound")
	_nav.open(CAMP)
	assert_false(battle.visible)
	assert_true(sound.at_camp)
	assert_true(_camp.scene.walking(), "he walks up")
	_camp.scene.skip()
	assert_false(_camp.scene.walking())
	assert_true(_camp.scene.knight.visible)
	_nav.open(HOME)
	assert_true(battle.visible)
	assert_false(sound.at_camp)
	_teardown()


func test_the_shop_is_inside_the_camp() -> void:
	_setup()
	assert_eq(_nav.find_child("Shop", true, false), null, "no button of its own")
	_nav.open(CAMP)
	_camp.scene.skip()
	_camp.door.pressed.emit()
	var tabs: TabContainer = _main.find_child("Tabs", true, false)
	assert_eq(tabs.current_tab, SHOP)
	assert_false(_main.find_children("*", "BattleView", true, false)[0].visible, "the shop has the whole screen too")
	assert_true(_nav.find_child("Camp", true, false).button_pressed, "still at the camp")
	_main.find_children("*", "ShopPanel", true, false)[0].find_child("Back", true, false).pressed.emit()
	assert_eq(tabs.current_tab, CAMP)
	assert_false(_camp.scene.walking(), "he never left the fire")
	_teardown()


func test_a_wider_menu_stays_wide_after_the_camp() -> void:
	_setup()
	var battle: Control = _main.find_children("*", "BattleView", true, false)[0]
	_nav.open(0)
	_main.toggle_expanded()
	assert_false(battle.visible)
	_nav.open(CAMP)
	_nav.open(0)
	assert_false(battle.visible)
	_main.toggle_expanded()
	assert_true(battle.visible)
	_teardown()


func test_the_owl_in_the_battle_leads_to_last_light() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	_main.find_children("*", "OwlEscort", true, false)[0].pressed.emit()
	assert_eq(_main.find_child("Tabs", true, false).current_tab, CAMP)
	assert_true(_camp.last_light.visible)
	assert_false(_camp.talk.is_talking(), "he sits down first")
	_camp.scene.skip()
	assert_true(_camp.scene.owl.is_sitting())
	assert_eq(_camp.talk.step, "hello")
	assert_false(_camp.last_light.visible, "it's in the way of the talk")
	_teardown()


func test_the_owl_of_the_battle_waits_for_it_to_be_seen() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	var battle: Control = _main.find_children("*", "BattleView", true, false)[0]
	_nav.open(CAMP)
	for i in 50:
		battle._process(0.1)
	assert_false(battle.owl.visible or battle.owl._called, "no hoot from a battle nobody sees")
	_nav.open(HOME)
	for i in 50:
		battle._process(0.1)
	assert_true(battle.owl.visible and battle.owl._called)
	_teardown()


## Once it flew down it's at the camp for the evening, Last Light done or not; over the battle it's only seen bringing loot, and goes home after.
func test_the_owl_stays_at_the_camp_for_the_evening() -> void:
	var s := _setup()
	var combat: Combat = _game.combat
	_game.combat = Combat.new(Stats.compute(s))
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	var battle: Control = _main.find_children("*", "BattleView", true, false)[0]
	var knight := Vector2(190, 500)
	battle.owl.refresh()
	for i in 50:
		battle.owl.step(0.1, knight, 720.0)
	assert_true(battle.owl.visible, "along with him until then")
	_nav.open(CAMP)
	_camp.scene.skip()
	_nav.open(HOME)
	assert_true(Fireside.is_open(_game.journal, DayKey.today(), 18), "Last Light still waits")
	battle.size = Vector2(720, 700)
	for i in 50:
		assert_false(battle.owl.visible, "not even seen leaving")
		battle.owl.step(0.1, knight, 720.0)
	Offline.gather(s, 7200.0)
	_game.changed.emit()
	battle._sync_spoils(0.1)
	assert_eq(battle.courier._state, "carrying")
	for i in 100:
		battle.owl.step(0.1, knight, 720.0)
		battle._sync_spoils(0.1)
	assert_false(battle.owl.visible or battle.courier.is_out(), "home to the camp")
	_nav.open(CAMP)
	assert_true(_camp.scene.owl.is_sitting())
	_nav.open(HOME)
	Vesper.clock["day"] = DayKey.shift(DayKey.today(), 1)
	battle.owl.refresh()
	assert_true(battle.owl.is_wanted(), "with him again the next evening")
	_game.combat = combat
	_teardown()


func test_the_talk_waits_for_the_owl_to_land() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	_nav.open(CAMP)
	_camp.arrive()
	_camp.ask_when_seated()
	_camp.scene._step_knight(CampScene.WALK_SECONDS + 0.1)
	assert_false(_camp.scene.walking())
	assert_false(_camp.talk.is_talking(), "it's still on its way")
	for i in 60:
		_camp.scene._step_owl(0.1)
	assert_true(_camp.scene.owl.is_sitting())
	assert_true(_camp.talk.is_talking())
	_teardown()


func test_last_light_does_not_begin_over_another_pop_up() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	var other := AcceptDialog.new()
	_main.add_child(other)
	other.popup_centered()
	_camp._asked = true
	_camp._on_seated()
	assert_false(_camp.talk.is_talking())
	_nav.open(CAMP)
	_camp.arrive()
	_camp.ask_when_seated()
	_camp.scene.skip()
	assert_false(_camp.talk.is_talking())
	assert_false(_camp._asked, "the camp's own button is there for it")
	_teardown()


func test_the_owl_comes_at_five_and_goes_at_midnight() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 16}
	_nav.open(CAMP)
	_camp.scene.skip()
	_camp.scene._step_owl(5.0)
	assert_true(_camp.scene.owl.is_away())
	assert_eq(_camp.scene._lit["perch"].visible, true, "its perch is there all day")
	Vesper.clock["hour"] = 17
	_camp.refresh()
	for i in 60:
		_camp.scene._step_owl(0.1)
	assert_true(_camp.scene.owl.is_sitting(), "it flew down as the player sat there")
	_camp.owl_spot.pressed.emit()
	assert_true(_camp.talk.is_talking())
	Vesper.clock = {"day": DayKey.shift(DayKey.today(), 1), "hour": 0}
	_camp.refresh()
	assert_true(_camp.scene.owl_wanted, "not in the middle of a talk")
	_camp.talk.put_off()
	for i in 60:
		_camp.scene._step_owl(0.1)
	assert_true(_camp.scene.owl.is_away())
	_teardown()


## Later visits find it on its perch, in a game opened again too; the next evening it flies down once more.
func test_the_owl_flies_down_once_an_evening() -> void:
	var s := _setup()
	var day := DayKey.today()
	Vesper.clock = {"day": day, "hour": 18}
	_nav.open(CAMP)
	assert_true(_camp.scene.owl.is_away(), "the first visit")
	_camp.scene._step_owl(1.0)
	_camp.scene._step_owl(0.1)
	assert_false(_camp.scene.owl.is_away() or _camp.scene.owl.is_sitting(), "on its way down")
	_nav.open(HOME)
	Vesper.clock["hour"] = 21
	_nav.open(CAMP)
	assert_true(_camp.scene.owl.is_sitting(), "it was seen coming")
	_camp.ask_when_seated()
	_camp.scene.skip()
	assert_true(_camp.talk.is_talking(), "Last Light begins with it there")
	_nav.open(HOME)
	assert_eq(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).alistair["perched"], day)
	Vesper.clock = {"day": DayKey.shift(day, 1), "hour": 12}
	_nav.open(CAMP)
	assert_true(_camp.scene.owl.is_away(), "not by day")
	_nav.open(HOME)
	Vesper.clock["hour"] = 17
	_nav.open(CAMP)
	assert_true(_camp.scene.owl.is_away(), "a new evening")
	_nav.open(HOME)
	_teardown()


## To the camp in the middle of a delivery: one owl, and the sack is brought once the battle is back.
func test_a_delivery_nobody_sees_is_made_again() -> void:
	var s := _setup()
	var combat: Combat = _game.combat
	_game.combat = Combat.new(Stats.compute(s))
	Vesper.clock = {"day": DayKey.today(), "hour": 14}
	Offline.gather(s, 7200.0)
	_game.changed.emit()
	var battle: Control = _main.find_children("*", "BattleView", true, false)[0]
	battle.size = Vector2(720, 700)
	battle._sync_spoils(0.1)
	assert_eq(battle.courier._state, "carrying")
	_nav.open(CAMP)
	assert_false(battle.courier.is_out())
	assert_true(battle.spoils.arriving and battle.spoils.disabled, "still to come")
	_nav.open(HOME)
	battle.size = Vector2(720, 700)
	for i in 100:
		battle._sync_spoils(0.1)
	assert_false(battle.courier.is_out() or battle.spoils.disabled, "brought")
	assert_true(battle.spoils.visible)
	_game.combat = combat
	_teardown()


func test_leaving_the_camp_puts_the_talk_off() -> void:
	_setup()
	Fireside.draft = {}
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	_nav.open(CAMP)
	_camp.scene.skip()
	_camp.last_light.pressed.emit()
	_camp.talk.step = "ask"
	_camp.talk.pick(2)
	_nav.open(HOME)
	assert_false(_camp.talk.is_talking())
	_nav.open(CAMP)
	_camp.scene.skip()
	assert_true(_camp.last_light.visible)
	_camp.last_light.pressed.emit()
	assert_eq(_camp.talk.answers, {"mood": 2})
	assert_eq(_camp.talk._i, 1, "on with the next question")
	Fireside.draft = {}
	_teardown()


## Arriving twice would roll twice, and lose the day's one cat before it's seen.
func test_the_owl_brings_him_to_the_camp_once() -> void:
	var s := _setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	var owl: Button = _main.find_children("*", "OwlEscort", true, false)[0]
	var cats := 0
	for i in 40:
		s.cat_day = ""
		_nav.open(HOME)
		owl.pressed.emit()
		assert_eq(_camp.scene.has_cat(), s.cat_day != "", "the day's cat is there to be seen")
		cats += int(_camp.scene.has_cat())
	assert_true(cats > 0)
	assert_true(_camp._asked, "and Last Light opens once he sits")
	_teardown()


func test_a_talk_put_off_can_be_finished_after_midnight() -> void:
	_setup()
	var evening := DayKey.today()
	var at := {"day": evening, "hour": 23}
	Fireside.draft = {}
	Vesper.clock = at
	_nav.open(CAMP)
	_camp.scene.skip()
	_camp.last_light.pressed.emit()
	_camp.talk.step = "ask"
	_camp.talk.pick(2)
	_camp.talk.put_off()
	Vesper.clock = {"day": DayKey.shift(evening, 1), "hour": 1}
	_camp.refresh()
	assert_true(_camp.last_light.visible and _camp.scene.owl_wanted, "it waits")
	_camp.last_light.pressed.emit()
	assert_eq(_camp.talk.day, evening, "still that evening's")
	assert_eq(_camp.talk.answers, {"mood": 2})
	_camp.talk.put_off()
	Vesper.clock = {"day": DayKey.shift(evening, 1), "hour": Fireside.MORNING}
	_camp.refresh()
	assert_false(_camp.scene.owl_wanted, "gone by morning")
	Fireside.draft = {}
	_teardown()


func test_no_clothes_have_holes_as_he_sits() -> void:
	var rig := HeroLook.rig()
	var cell := int(rig.shown("sit", 0)["cell"])
	var area := Rect2i(Vector2i(cell % rig.cols, cell / rig.cols) * rig.frame, Vector2i.ONE * rig.frame)
	for grade in range(-1, Balance.GRADES.size()):
		var whole := Image.create(rig.frame, rig.frame, false, Image.FORMAT_RGBA8)
		var worn := HeroLook.sheets(HeroLook.default_look(), grade)
		for slot: String in worn:
			if worn[slot] != "" and slot != "arc":
				var sheet: Image = load(rig.sheet(worn[slot])).get_image()
				sheet.convert(Image.FORMAT_RGBA8)
				whole.blend_rect(sheet, area, Vector2i.ZERO)
		assert_true(_enclosed(whole) <= 10, # The most is the gap between Moonsteel's crescent and his hair.
			 "armor %d: %d see-through pixels inside" % [grade, _enclosed(whole)])


## How many empty pixels of a picture can't be reached from its edge.
func _enclosed(image: Image) -> int:
	var area := Rect2i(Vector2i.ZERO, image.get_size())
	var open := {Vector2i.ZERO: true}
	var todo := [Vector2i.ZERO]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if area.has_point(next) and not open.has(next) and image.get_pixelv(next).a == 0.0:
				open[next] = true
				todo.append(next)
	var empty := 0
	for y in area.size.y:
		for x in area.size.x:
			empty += int(image.get_pixel(x, y).a == 0.0)
	return empty - open.size()


func test_the_weapon_he_has_stands_by_him() -> void:
	var state := _setup()
	_nav.open(CAMP)
	var weapon: Sprite2D = _camp.scene._weapon
	assert_eq(weapon.frame, maxi(state.equipped["weapon"], 0))
	Cheats.unlock_all_gear(state)
	state.equipped["weapon"] = Balance.RANKS - 1
	_game.gear_changed()
	assert_eq(weapon.frame, Balance.RANKS - 1, "it changes with the one he equips")
	state.equipped["weapon"] = -1
	_camp.scene.dress()
	assert_eq(weapon.frame, 0)
	_teardown()


func test_every_weapon_has_its_place_at_the_camp() -> void:
	for sheet in ["weapons", "weapons_snow"]:
		var im: Image = load("res://assets/sprites/camp/%s.png" % sheet).get_image()
		if im.is_compressed():
			im.decompress()
		var wide := CampScene.WEAPON_COLUMNS
		var cell := im.get_size() / Vector2i(wide, ceili(float(Balance.RANKS) / wide))
		for rank in Balance.RANKS:
			var one := im.get_region(Rect2i(Vector2i(rank % wide, rank / wide) * cell, cell))
			var used := one.get_used_rect()
			assert_true(used.size.y > 15, "%s %d is there" % [sheet, rank])
			assert_true(Rect2i(Vector2i.ONE, cell - Vector2i(2, 2)).encloses(used), "%s %d fits: %s" % [sheet, rank, used])


func test_vesper_passes_inside_the_door() -> void:
	_setup()
	_nav.open(CAMP)
	var scene: CampScene = _camp.scene
	var door := Rect2(CampScene.SHOP.position + CampScene.DOOR, Vector2(CampScene.ROOM_WIDTH, 39))
	for left in [true, false]:
		scene._vesper_time = 0.0
		scene._vesper_leaves_left = left
		var seen := 0
		for i in 200:
			scene._step_vesper(0.1)
			if scene._vesper_time < 0.0:
				break
			seen += 1
			assert_true(door.encloses(Rect2(scene._vesper.position, scene._vesper.region_rect.size)), "only in the doorway")
		assert_true(seen > 50, "she stays a while")
		assert_true(scene._vesper_time < 0.0, "and goes")
		assert_false(scene._vesper.visible)
	_teardown()


func test_alistair_brings_the_book() -> void:
	var s := _setup()
	var bar: Control = _main.find_children("*", "TopBar", true, false)[0]
	bar._fill_menu()
	assert_eq(bar.menu.item_count, 1, "only Settings")
	s.began = DayKey.shift(DayKey.today(), -7)
	Vesper.clock = {"day": DayKey.today(), "hour": 11}
	assert_true(Alerts.all(s, _game.journal, DayKey.today(), 11)["camp"], "a dot leads there")
	_nav.open(CAMP)
	var run := func(seconds):
		for i in int(seconds * 20.0):
			_camp._process(0.05)
			_camp.scene._process(0.05)
	run.call(0.5)
	assert_true(_camp.scene.has_book(), "by day too")
	assert_false(Alistair.has_book(s, _game.journal))
	run.call(6.0)
	assert_eq(_camp.talk.step, "book")
	assert_true(Alistair.has_book(s, _game.journal), "the player has it from its first word")
	assert_false(_camp.last_light.visible)
	for i in 6: # three lines, two taps each
		_camp.talk.go_on()
	assert_eq(_camp.talk.step, "")
	assert_eq(_camp.find_children("*", "JournalDialog", true, false).size(), 1, "Past pages opens")
	assert_true(Fireside.draft.is_empty())
	_camp.find_children("*", "JournalDialog", true, false)[0].free()
	bar._fill_menu()
	assert_eq(bar.menu.item_count, 2)
	run.call(3.0)
	assert_false(_camp.scene.has_book())
	assert_true(_camp.scene.owl.is_away(), "off to sleep, by day")
	_teardown()


func test_the_book_waits_for_last_light_and_can_be_cut_short() -> void:
	var s := _setup()
	s.began = DayKey.shift(DayKey.today(), -7)
	Vesper.clock = {"day": DayKey.today(), "hour": 20}
	_nav.open(CAMP)
	_camp.ask_when_seated()
	for i in 100:
		_camp._process(0.05)
		_camp.scene._process(0.05)
	assert_eq(_camp.talk.step, "hello", "he came for Last Light")
	assert_false(_camp.scene.has_book())
	_camp.talk.put_off()
	_camp.talk.hush()
	_camp._process(0.05)
	assert_true(_camp.scene.has_book(), "then the book")
	_camp.scene.skip()
	_camp.scene._process(0.05)
	assert_eq(_camp.talk.step, "book", "a tap ends the flight")
	assert_true(_main.go_back())
	assert_eq(_camp.talk.step, "", "the back button ends the words")
	assert_false(_camp.scene.has_book())
	assert_true(_camp.last_light.visible)
	Fireside.draft = {}
	_teardown()
