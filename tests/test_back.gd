extends TestCase
## Android's back button and edge swipe (main.gd's go_back): one step at a time from every page and pop-up.

const HOME := 5
const CAMP := 4
const SHOP := 6

var _game: Node
var _saved: Array
var _main: Control
var _nav: Control
var _tabs: TabContainer
var _root: Window


func _setup() -> PlayerState:
	_root = Engine.get_main_loop().root
	_game = _root.get_node("Game")
	_saved = [_game.state, _game.journal]
	_game.state = PlayerState.new_game()
	_game.journal = Journal.new()
	_main = load("res://scenes/main.tscn").instantiate()
	_root.add_child(_main)
	_nav = _main.find_child("Nav", true, false)
	_tabs = _main.find_child("Tabs", true, false)
	return _game.state


func _teardown() -> void:
	_nav.open(HOME)
	_main.free()
	Vesper.clock = {}
	Fireside.draft = {}
	_game.state = _saved[0]
	_game.journal = _saved[1]
	_game.changed.emit()


## The phone's own signal, as the button and the swipe both send it.
func _back() -> void:
	_root.go_back_requested.emit()


func _panel(type: String) -> Control:
	return _main.find_children("*", type, true, false)[0]


func _open() -> int:
	return _root.get_embedded_subwindows().size()


## Back closes `d` alone: what it opened from stays, and so does the page.
func _closes(d: Window, what: String) -> void:
	var before := _open()
	var page := _tabs.current_tab
	assert_true(d.visible, what + " is open")
	_back()
	assert_false(d.visible, what + " closes")
	assert_eq(_open(), before - 1, what + ": only the one on top")
	assert_eq(_tabs.current_tab, page, what + ": the page stays")


func test_only_the_battle_leaves_the_app() -> void:
	_setup()
	assert_false(_root.get_tree().quit_on_go_back, "or Godot leaves by itself")
	for page in _tabs.get_tab_count(): # a new tab too
		if page in [HOME, SHOP]:
			continue
		_nav.open(page)
		_back()
		assert_true(_nav.at_home(), "page %d" % page)
	assert_false(_main.go_back(), "nothing left to close")
	_teardown()


func test_a_fight_worth_the_view_closes_everything() -> void:
	_setup()
	_nav.open(1)
	CheatsDialog.open(_main)
	_main.go_home()
	assert_true(_nav.at_home(), "Begin Trial and the sparring cheat clear the way")
	assert_true(_main.get_viewport().get_embedded_subwindows().is_empty())
	_teardown()


func test_the_expanded_menu_goes_to_the_battle() -> void:
	_setup()
	_nav.open(0)
	_main.toggle_expanded()
	_back()
	assert_true(_nav.at_home())
	assert_true(_main._battle.visible)
	_teardown()


func test_the_shop_goes_to_the_camp() -> void:
	_setup()
	_nav.open(SHOP)
	var shop := _panel("ShopPanel")
	shop._buy(Shop.SKILL, 1) # today's free one
	assert_true(shop._results.visible)
	_back()
	assert_false(shop._results.visible, "a pull's results first, as Done does")
	assert_eq(_tabs.current_tab, SHOP)
	_back()
	assert_eq(_tabs.current_tab, CAMP)
	_back()
	assert_true(_nav.at_home())
	_teardown()


func test_the_talk_steps_back_and_keeps_its_answers() -> void:
	_setup()
	Vesper.clock = {"day": DayKey.today(), "hour": 18}
	_nav.open(CAMP)
	var talk: FiresideTalk = _panel("FiresideTalk")
	talk.start(DayKey.today())
	_back()
	assert_false(talk.is_talking(), "from the hello, the same as Later")
	assert_eq(_tabs.current_tab, CAMP)
	talk.start(DayKey.today())
	talk._ask(0)
	talk.pick(3)
	talk._ask(1)
	_back()
	assert_eq([talk.step, talk._i], ["ask", 0])
	_back()
	assert_false(talk.is_talking(), "from the first question too")
	assert_eq(Fireside.draft["answers"].size(), 1, "the answer is kept")
	assert_eq(_tabs.current_tab, CAMP)
	_back()
	assert_true(_nav.at_home(), "small talk doesn't hold it up")
	_teardown()


func test_pop_ups_close_first() -> void:
	var s := _setup()
	_nav.open(0)
	var top := _panel("TopBar")
	top._open_menu()
	_closes(top.menu, "the top bar's menu")
	_closes(JournalDialog.open(top), "Past pages")
	_closes(RegionMap.open(_main), "the region map")
	_closes(FavorsDialog.open(_main), "Vesper's Favors")
	_game.journal.firesides[DayKey.today()] = {}
	_closes(FiresideDialog.open_latest(_main), "Last Light's answers")
	_nav.open(SHOP)
	_panel("ShopPanel")._show_odds(Shop.SKILL)
	_closes(_root.get_embedded_subwindows().back(), "the odds")
	_nav.open(3)
	s.skills["rend"] = {"level": 1, "count": 0}
	var skills := _panel("SkillsPanel")
	skills._select("rend")
	_closes(skills._dialog, "a skill's details")
	assert_eq(skills._selected, "")
	var techniques := _panel("TechniquesPanel")
	techniques._picker.open(0, false)
	_closes(techniques._picker, "a row's Forms")
	_nav.open(2)
	var gear := _panel("GearPanel")
	gear._dialog.show_for()
	_closes(gear._dialog, "an item's details")
	_back()
	assert_true(_nav.at_home())
	_teardown()


func test_pop_ups_over_pop_ups_close_one_by_one() -> void:
	_setup()
	var settings := SettingsDialog.open(_main)
	var cheats := CheatsDialog.open(settings)
	var sure := cheats.confirm_reset()
	_closes(sure, "the reset's question")
	_closes(cheats, "cheats")
	settings._hour.show_popup()
	_closes(settings._hour.get_popup(), "a pick list")
	_closes(settings, "settings")
	_teardown()


func test_the_task_editor_cancels() -> void:
	_setup()
	_nav.open(0)
	var editor := TaskEditor.open(_main, "", "Walked the dogs")
	_closes(editor, "the task editor")
	assert_true(_game.journal.tasks.is_empty(), "nothing is added")
	_teardown()


func test_declining_a_restore_changes_nothing() -> void:
	_setup()
	_game.journal.add_task("Mine", "chores", 0, DayKey.today())
	var settings := SettingsDialog.open(_main)
	settings.find_children("*", "BackupBox", true, false)[0].confirm_restore(_backup(), "")
	_closes(_root.get_embedded_subwindows().back(), "the restore's question")
	assert_eq(_game.journal.tasks.size(), 1)
	_closes(settings, "settings")
	_teardown()


func test_the_list_to_add_a_task_from_closes() -> void:
	_setup()
	var past := JournalDialog.open(_main)
	_game.journal.add_task("Dishes", "chores", 0, DayKey.today())
	var pages := past.find_children("*", "JournalPanel", true, false)[0] as JournalPanel
	pages.refresh()
	pages._add.show_popup()
	_closes(pages._add.get_popup(), "the list to add a task from")
	_closes(past, "Past pages")
	_teardown()


func _backup() -> String:
	return JSON.stringify({"save": PlayerState.new_game().to_dict(), "journal": Journal.new().to_dict()})


## What he earned while away waits in the sack over the battle: nothing opens by itself, so there's nothing to close.
func test_coming_back_opens_nothing() -> void:
	var s := _setup()
	var combat: Combat = _game.combat
	_game.combat = Combat.new(Stats.compute(s)) # its own: a frame sends enemies out, and later tests share the other
	Offline.gather(s, 7200.0)
	_game.changed.emit()
	_game._process(0.0)
	assert_eq(_open(), 0)
	assert_true(_main._battle.spoils.visible)
	assert_false(_main.go_back(), "only the battle is left")
	_game.combat = combat
	_teardown()


func test_a_won_trial_opens_its_screen_and_back_closes_it() -> void:
	var s := _setup()
	var rank := 13
	s.rank = rank - 1
	s.best_stage = Promotion.required_stage(rank)
	s.stage = s.best_stage
	var old: Combat = _game.combat
	_game.combat = Combat.new(_game.current_stats())
	_game.combat.request_trial()
	for i in 400:
		_game._process(0.05)
		for e in _game.combat.enemies:
			if e["trial"]:
				e["hp"] = minf(e["hp"], 0.01)
				e["atk"] = 0.0
		if s.rank == rank:
			break
	assert_eq(s.rank, rank, "the trial is won")
	var screen: PromotionScreen = _main.promotion
	screen._process(PromotionScreen.WAIT + PromotionScreen.FIRST_TAP + 0.1)
	assert_true(screen.visible, "its screen is up")
	_back()
	screen._process(0.05)
	assert_eq(screen._gains.modulate.a, 1.0, "back skips to the end")
	assert_true(_nav.at_home(), "and leaves the rest alone")
	_back()
	assert_true(screen._closing != null, "then closes it")
	_game.combat = old
	_teardown()
