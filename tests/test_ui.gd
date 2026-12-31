extends TestCase
## Smoke tests for the Skills, Techniques, Promotion and Shop screens: build
## them against a throwaway save, press their buttons and make sure nothing
## errors and the state changes the way the button says.
##
## Panels are loaded at runtime because they use the Game autoload.

var _game: Node
var _saved_state: PlayerState
var _nodes: Array[Node] = []


func _setup() -> PlayerState:
	_game = Engine.get_main_loop().root.get_node("Game")
	_saved_state = _game.state
	var s := PlayerState.new_game()
	s.rank = 5
	s.best_stage = 80
	s.currencies["scrolls"] = 400
	_game.state = s
	_game.stats_changed()
	return s


func _teardown() -> void:
	for n in _nodes:
		n.free()
	_nodes.clear()
	_game.state = _saved_state
	_game.stats_changed()


func _panel(path: String) -> Control:
	var p: Control = load(path).new()
	Engine.get_main_loop().root.add_child(p)
	_nodes.append(p)
	return p


func _buttons(node: Node, text: String) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(b): return b.text == text)


func test_skills_panel_equips_and_levels() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "rend")
	for i in 5:
		SkillBook.add_skill(s, "lunge")
	var p := _panel("res://scripts/ui/skills_panel.gd")
	p.refresh()
	assert_eq(_buttons(p, "Level all").size(), 1)
	_buttons(p, "Level all")[0].pressed.emit()
	assert_true(s.skills["lunge"]["level"] > 1, "Level all levels lunge")
	_buttons(p, "Equip best")[0].pressed.emit()
	assert_eq(s.skill_slots[0], "rend", "best grade goes first")
	_teardown()


func test_level_all_is_dark_with_nothing_to_level() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/skills_panel.gd")
	assert_true(_buttons(p, "Level all")[0].disabled)
	for i in 5:
		SkillBook.add_skill(s, "lunge")
	p.refresh()
	assert_false(_buttons(p, "Level all")[0].disabled)
	_teardown()


func test_a_locked_slot_says_which_rank_opens_it() -> void:
	var s := _setup()
	s.rank = 0
	var p: SkillsPanel = _panel("res://scripts/ui/skills_panel.gd")
	p._slots._process(0.0)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = p._slots.rect_of(2).get_center()
	p._slots._gui_input(tap)
	assert_true(p._hint.visible and p._hint.text.contains("Vanguard"), p._hint.text)
	p._choosing_slot = true
	p._news = ""
	p._slots._gui_input(tap)
	assert_eq(p._news, "", "it says nothing while a slot is being chosen")
	_teardown()


func test_the_skills_page_edits_the_set_on_show() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "rend")
	s.skill_slots = ["lunge", "", "", "", "", ""]
	s.boss_slots = ["lunge", "", "", "", "", ""]
	var p: SkillsPanel = _panel("res://scripts/ui/skills_panel.gd")
	_buttons(p, "Bosses")[0].pressed.emit()
	assert_true(p._sets[1].button_pressed and not p._sets[0].button_pressed)
	p._select("rend")
	p._equip.pressed.emit()
	assert_eq(s.boss_slots[1], "rend")
	assert_eq(s.skill_slots[1], "", "(Farming is left alone)")
	p._select("rend")
	assert_true(p._dialog.subtitle.text.ends_with("In Bosses"), p._dialog.subtitle.text)
	p._slots._process(0.0)
	assert_eq(p._slots._ids[1], "rend", "its slots show the Bosses set")
	p._dialog.hide()
	_buttons(p, "Farming")[0].pressed.emit()
	assert_eq(p._grid_tiles["rend"].badge.text, "")
	p._slots._process(0.0)
	assert_eq(p._slots._ids[1], "")
	_teardown()


## The next rank is the card, so the list under it goes on from there; the earned ones follow, the latest first.
func test_the_ladder_starts_with_what_is_still_to_come() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	for rank in [0, 5, Promotion.RANKS.size() - 2, Promotion.RANKS.size() - 1]:
		s.rank = rank
		p.refresh()
		var shown := []
		for c in p._ladder.get_children():
			for r in p._ladder_rows.size():
				if p._ladder_rows[r]["panel"] == c and c.visible:
					shown.append(r)
		assert_eq(shown, range(rank + 2, Promotion.RANKS.size()) + range(rank, -1, -1), "at rank %d" % rank)
		assert_eq(p._trial_button.visible, not Promotion.is_max(rank))
	_teardown()


## How a fight would go, and what to do about it, is for the player to find out.
func test_the_promotion_page_gives_no_odds_or_advice() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	for strong in [false, true]:
		s.growth["atk"] = 10000000 if strong else 0
		s.growth["hp"] = 10000000 if strong else 0
		var odds_now: int = Promotion.forecast(s, s.rank + 1)["verdict"]
		assert_eq(odds_now, Promotion.YES if strong else Promotion.NO)
		p.refresh()
		var said := ""
		for l in p.find_children("*", "Label", true, false):
			if l.is_visible_in_tree():
				said += l.text + "\n"
		assert_true(said.contains("Level %d advised" % Promotion.recommended_level(s.rank + 1)))
		for odds in ["Yours", "winnable", "Not yet", "close fight", "Winning takes", Advice.next(s)["text"]]:
			assert_false(said.contains(odds), odds)
	_teardown()


func test_no_trial_can_start_once_a_boss_is_there() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	assert_false(p._trial_button.disabled)
	_game.combat.boss_active = true
	_game.combat_events.emit([{"type": "boss_spawned", "enemy": 0}])
	assert_true(p._trial_button.disabled)
	_game.combat.boss_active = false
	_game.combat_events.emit([{"type": "boss_failed", "reason": "time"}])
	assert_false(p._trial_button.disabled, "at rank %d" % s.rank)
	_teardown()


func test_a_trial_monster_is_a_dark_shape_until_its_stage() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	assert_eq(p._picture.rank, s.rank + 1)
	assert_true(p._picture.shown)
	assert_true(p._stage["check"].visible)
	s.best_stage = Promotion.required_stage(s.rank + 1) - 1
	p.refresh()
	assert_false(p._picture.shown or p._stage["check"].visible)
	assert_true(p._trial_button.disabled)
	_teardown()


func test_a_skill_not_owned_opens_its_own_pop_up() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "lunge")
	var p: SkillsPanel = _panel("res://scripts/ui/skills_panel.gd")
	p._select("lunge")
	assert_eq(p._dialog.heading.text, "Lunge")
	p._dialog.hide()
	assert_false(s.skills.has("cleave"))
	p._select("cleave") # this used to open Lunge's pop-up again
	assert_true(p._dialog.visible)
	assert_eq(p._dialog.heading.text, "Cleave", "the tapped skill, not the last one opened")
	assert_true(p._dialog.subtitle.text.contains("Not owned"))
	assert_eq(p._detail_numbers.text, SkillDB.numbers("cleave", 1), "its numbers at Lv 1")
	assert_false(p._equip.visible or p._level_up.visible or p._fuse.visible, "nothing to do with it yet")
	p._dialog.hide()
	_teardown()


func test_skills_panel_fuses_spares() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "lunge")
	s.skills["lunge"]["level"] = SkillDB.MAX_LEVEL
	s.skills["lunge"]["count"] = 12
	var p := _panel("res://scripts/ui/skills_panel.gd")
	p._select("lunge")
	var fuse: Array = _buttons(p, "Fuse 5 → Iron")
	assert_eq(fuse.size(), 1, "maxed skill shows a Fuse button")
	fuse[0].pressed.emit()
	assert_eq(s.skills["lunge"]["count"], 7)
	_buttons(p, "Fuse spares")[0].pressed.emit()
	assert_eq(s.skills["lunge"]["count"], 2)
	assert_false(p._fuse_all.visible, "nothing left to fuse: the button goes")
	p._dialog.hide()
	_teardown()


func test_skill_details_pop_up_when_a_skill_is_tapped() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "lunge")
	var p := _panel("res://scripts/ui/skills_panel.gd")
	p.refresh()
	assert_false(p._dialog.visible, "no details until a skill is tapped")
	p._grid_tiles["lunge"].pressed.emit()
	assert_true(p._dialog.visible, "tapping a skill opens its details")
	assert_eq(p._dialog.heading.text, SkillDB.info("lunge")["name"])
	assert_true(p._grid_tiles["lunge"].selected)
	s.skill_slots[0] = ""
	p.refresh()
	p._equip.pressed.emit()
	assert_eq(s.skill_slots[0], "lunge")
	assert_false(p._dialog.visible, "equipping closes the pop-up")
	assert_false(p._grid_tiles["lunge"].selected, "and clears the selection")
	_teardown()


func test_tapping_outside_a_pop_up_closes_it() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "lunge")
	Armory.add_item(s, "weapon", 0)
	for path in ["res://scripts/ui/skills_panel.gd", "res://scripts/ui/gear_panel.gd"]:
		var p := _panel(path)
		if p is SkillsPanel:
			p._select("lunge")
		else:
			p._select_rank(0)
		var d: DetailDialog = p._dialog
		assert_true(d.visible and d.scrim.visible, "the pop-up opens over a dimmed backdrop")
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		d.scrim.gui_input.emit(tap)
		assert_false(d.visible, "tapping the backdrop closes it")
		assert_false(d.scrim.visible, "and hides the backdrop")
	_teardown()


func test_full_slots_close_the_pop_up_to_pick_one() -> void:
	var s := _setup()
	for id in ["lunge", "rend"]:
		SkillBook.add_skill(s, id)
	s.rank = 0 # One open slot.
	SkillBook.equip(s, 0, "rend")
	var p := _panel("res://scripts/ui/skills_panel.gd")
	p._select("lunge")
	p._equip.pressed.emit()
	assert_false(p._dialog.visible, "the pop-up gets out of the way")
	assert_true(p._choosing_slot, "and the slots wait for a tap")
	p._on_slot(0)
	assert_eq(s.skill_slots[0], "lunge", "the tapped slot is replaced")
	_teardown()


func test_techniques_panel_buys() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/techniques_panel.gd")
	p.refresh()
	var buy: Array = _buttons(p, str(Techniques.cost(s, "sharpen")))
	assert_true(buy.size() >= 1, "a buy button shows the cost")
	buy[0].pressed.emit()
	var spent := 0
	for id in s.techniques:
		spent += s.techniques[id]
	assert_eq(spent, 1)
	assert_true(s.currencies["scrolls"] < 400)
	_teardown()


func test_a_phone_shows_one_path_and_a_wide_screen_all_three() -> void:
	_setup()
	var p := _panel("res://scripts/ui/techniques_panel.gd")
	p.show_path("oak")
	var shown := func(): return p._columns.keys().filter(func(path): return p._columns[path].visible)
	assert_eq(shown.call(), ["oak"])
	assert_true(p._tabs.visible)
	p._set_wide(true)
	assert_eq(shown.call(), ["steel", "ember", "oak"])
	assert_false(p._tabs.visible)
	_teardown()


func test_a_form_is_picked_in_its_pop_up_for_the_set_on_show() -> void:
	var s := _setup()
	s.rank = 2
	var p := _panel("res://scripts/ui/techniques_panel.gd")
	p.show_set(true)
	p._slots[0]["button"].pressed.emit()
	assert_true(p._picker.visible)
	p._picker.find_child("kindled", true, false).pressed.emit()
	assert_false(p._picker.visible)
	assert_eq([Forms.picked(s, 0, true), Forms.picked(s, 0)], ["kindled", ""])
	assert_eq(p._slots[0]["name"].text, "Kindled")
	p._slots[1]["button"].pressed.emit()
	assert_true(p._picker.visible, "a closed row can be read")
	assert_eq(p._picker.find_child("echo", true, false), null, "but not picked from")
	p._picker.hide()
	_teardown()


func test_training_panel_buys() -> void:
	var s := _setup()
	s.currencies["hearts"] = 100
	var p := _panel("res://scripts/ui/training_panel.gd")
	p.guide_target("courage").pressed.emit()
	assert_eq(s.training["courage"], 1)
	assert_eq(s.currencies["hearts"], 100 - Balance.training_cost("hearts", 0))
	_teardown()


func test_promotion_panel_requests_trial() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	p.refresh()
	var begin: Array = _buttons(p, "Begin Trial")
	assert_eq(begin.size(), 1)
	assert_false(begin[0].disabled, "stage requirement is met")
	begin[0].pressed.emit()
	assert_true(begin[0].disabled, "button locks while the monster comes")
	var events: Array[Dictionary] = _game.combat.step(0.1, s, RandomNumberGenerator.new())
	assert_true(_game.combat.trial_active, "next spawn is the monster")
	assert_true(events.any(func(e): return e["type"] == "trial_spawned"))
	_game.combat.trial_active = false
	_game.combat.enemies.clear()
	_teardown()


func _shop() -> ShopPanel:
	var p: ShopPanel = _panel("res://scripts/ui/shop_panel.gd")
	p._greet() # deferred to the next frame in the game
	return p


func test_shop_sells_skill_pulls() -> void:
	var s := _setup()
	s.free_pull_day = DayKey.today()
	var p := _shop()
	p._cards["skill"]["buttons"][10].pressed.emit()
	assert_eq(s.currencies["scrolls"], 400 - 10 * SkillBook.SUMMON_COST)
	assert_eq(s.summons["skill"]["pulls"], 10)
	assert_true(p._results.visible, "the results take the counter")
	assert_false(p._wares.visible)
	assert_eq(p._tiles.get_child_count(), 10)
	p._again.pressed.emit()
	assert_eq(s.summons["skill"]["pulls"], 20, "Again repeats the pull")
	assert_eq(p._again.theme_type_variation, &"AccentButton")
	s.currencies["scrolls"] = 0
	_game.stats_changed()
	assert_eq(p._again.theme_type_variation, &"", "plain once it can't be paid for")
	assert_eq(p._tiles.get_child_count(), 10, "only the newest pull shows")
	p.close_results()
	assert_true(p._wares.visible, "back to the wares")
	_teardown()


func test_shop_free_pull_then_vesper_says_what_is_missing() -> void:
	var s := _setup()
	s.currencies["stars"] = 0
	var p := _shop()
	var x1: Button = p._cards["weapon"]["buttons"][1]
	assert_eq(x1.get_child(0).get_node("Count").text, "Free pull")
	assert_true(p.keeper.speech.text in VesperLines.LINES["first_visit"], "a new face hears about it")
	x1.pressed.emit()
	assert_eq(s.summons["weapon"]["pulls"], 1)
	assert_eq(s.currencies["stars"], 0)
	p.close_results()
	assert_eq(x1.get_child(0).get_node("Pay/Price").text, "1", "the next one has a price")
	x1.pressed.emit()
	assert_eq(s.summons["weapon"]["pulls"], 1, "no Stars, no pull")
	assert_true(p.keeper.speech.text.contains("1 Star"), "she says how many are missing: " + p.keeper.speech.text)
	assert_false(p._results.visible)
	_teardown()


func test_vesper_stands_above_her_wares_or_beside_them_on_a_wide_screen() -> void:
	_setup()
	var p := _shop()
	for width in [688.0, 1400.0, 688.0]: # unfolding and folding again
		p.size = Vector2(width, 1000)
		p._arrange()
		assert_eq(p._body.vertical, width < ShopPanel.WIDE)
	for height in [200.0, 300.0, 700.0, 1400.0]:
		p.keeper.size = Vector2(688, height)
		assert_true(p.keeper._her_place().end.y >= height, "on the counter, not in the air")
		assert_true(p.keeper._her_place().end.x <= 688.0)
	_teardown()


## On the Fold's inner screen she used to grow whenever a pull's results, narrower than the wares, took their place.
func test_a_pull_leaves_vesper_where_she_stands() -> void:
	var s := _setup()
	s.currencies["stars"] = 999
	var p := ShopPanel.new()
	p.theme = UITheme.build()
	Engine.get_main_loop().root.add_child(p)
	_nodes.append(p)
	for width in [ShopPanel.WIDE, 1240.0, 1480.0]:
		p.size = Vector2(width, 1000)
		p._arrange()
		var seen := {}
		for pulls in [0, 2454]: # the shortest and the longest line under a bar
			for banner in Shop.BANNERS:
				s.summons[banner]["pulls"] = pulls
			p.refresh()
			for count in [0, 1, 10, 30]: # 0: the wares
				p.close_results()
				if count > 0:
					p._show_results("weapon", Shop.pull(s, "weapon", count, _game.rng))
				for box in [p, p._body]:
					box.notification(Container.NOTIFICATION_SORT_CHILDREN)
				seen[p.keeper.size] = true
		assert_eq(seen.size(), 1, "one size at %d px, not %s" % [width, seen.keys()])
	_teardown()


## The first pull after folding the phone used to move her: the wares' height was still the opened screen's.
func test_folding_the_phone_leaves_nothing_for_a_pull_to_move() -> void:
	var s := _setup()
	s.currencies["stars"] = 999
	var p := ShopPanel.new()
	p.theme = UITheme.build()
	Engine.get_main_loop().root.add_child(p)
	_nodes.append(p)
	for out in [false, true]: # folded with the wares out, and with a pull's results out
		p.size = Vector2(1240, 1070)
		p._show_results("weapon", Shop.pull(s, "weapon", 1, _game.rng))
		if not out:
			p.close_results()
		p.size = Vector2(680, 1470)
		var held := p._side.custom_minimum_size
		assert_eq(held.y, p._wares.get_combined_minimum_size().y, "the wares' height on this screen")
		p._show_results("weapon", Shop.pull(s, "weapon", 1, _game.rng))
		assert_eq(p._side.custom_minimum_size, held, "a pull changes nothing")
		p.close_results()
		assert_eq(p._side.custom_minimum_size, held, "nor does putting it away")
	_teardown()


func test_shop_icons_follow_the_best_item_unlocked() -> void:
	var s := _setup()
	var p := _shop()
	Armory.add_item(s, "weapon", 9, false)
	Armory.add_item(s, "amulet", 8, false)
	_game.gear_changed()
	assert_eq(p._cards["weapon"]["icon"].texture, GearDB.icon("weapon", 9), "unlocked is enough, worn or not")
	assert_eq(p._cards["accessory"]["icon"].texture, GearDB.icon("amulet", 8), "rings and amulets share a banner")
	_teardown()


func test_the_x30_pull_is_crimson_only_when_it_can_be_paid() -> void:
	var s := _setup()
	var p := _shop()
	var x30: Button = p._cards["weapon"]["buttons"][30]
	for stars in [Shop.cost("weapon", 30), 0]:
		s.currencies["stars"] = stars
		_game.stats_changed()
		assert_eq(x30.theme_type_variation == &"AccentButton", stars > 0)
	_teardown()


func test_the_portrait_and_the_crest_open_their_pages() -> void:
	_setup()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(main)
	_nodes.append(main)
	var top: TopBar = main.find_children("*", "TopBar", true, false)[0]
	top.portrait_pressed.emit()
	assert_true(main.find_children("*", "LevelPanel", true, false)[0].is_visible_in_tree())
	top.crest_pressed.emit()
	assert_true(main.find_children("*", "PromotionPanel", true, false)[0].is_visible_in_tree())
	_teardown()


func test_no_page_is_wider_than_a_phone() -> void:
	_setup()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(main)
	_nodes.append(main)
	for tab in ["Self", "Gear", "Skills", "Ledger"]:
		var page: Control = main._tabs.get_node(tab).get_child(0)
		var need := page.get_combined_minimum_size().x
		assert_true(need <= 720.0, "%s needs %d px of a phone's 720" % [tab, need])
	_teardown()


func test_shop_fits_without_scrolling() -> void:
	_setup()
	for height in [1080.0, 1400.0]: # the page on a 16:9 phone and on the Fold's cover
		var scroll := ScrollContainer.new()
		scroll.size = Vector2(720, height)
		scroll.theme = UITheme.build()
		var p := ShopPanel.new()
		scroll.add_child(p)
		Engine.get_main_loop().root.add_child(scroll)
		_nodes.append(scroll)
		p._show_wares()
		var need := p.get_combined_minimum_size().y + ShopPanel.BOTTOM
		assert_true(need <= height, "%d px of page in %d" % [need, height])
	_teardown()


func test_shopkeeper_animations() -> void:
	assert_eq(Shopkeeper.frame_at("idle", 0.0), 0)
	assert_eq(Shopkeeper.frame_at("idle", 16.0 / Shopkeeper.ANIMS["idle"][2]), 0, "idle loops")
	assert_eq(Shopkeeper.frame_at("happy", 60.0), 7, "the smile holds")


func test_tapping_vesper_gets_a_new_line_each_time() -> void:
	var s := _setup()
	var p := _shop()
	var heard := {}
	for i in 40:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		p.keeper.gui_input.emit(tap)
		assert_false(heard.has(p.keeper.speech.text), "repeated: " + p.keeper.speech.text)
		heard[p.keeper.speech.text] = true
	assert_eq(s.vesper["marks"]["rank"], s.rank, "her news was among them")
	_teardown()


func test_a_hidden_shop_keeps_her_news() -> void:
	var s := _setup()
	var holder := Control.new()
	holder.visible = false
	Engine.get_main_loop().root.add_child(holder)
	_nodes.append(holder)
	var p: ShopPanel = load("res://scripts/ui/shop_panel.gd").new()
	holder.add_child(p)
	p._greet()
	assert_eq(s.vesper["last_visit"], "", "nobody came in yet")
	holder.visible = true
	assert_true(p.keeper.speech.text in VesperLines.LINES["first_visit"], p.keeper.speech.text)
	assert_eq(s.vesper["last_visit"], DayKey.today(), "she greets when the page opens")
	_teardown()


func test_every_rank_has_a_crest() -> void:
	for r in Promotion.RANKS.size():
		var crest := Promotion.crest(r)
		assert_true(crest != null, Promotion.name_of(r))
		assert_eq(crest.get_size(), Vector2(56, 56))


func test_top_bar_crest_follows_the_rank() -> void:
	var s := _setup()
	var bar := _panel("res://scripts/ui/top_bar.gd")
	assert_eq(bar._crest.texture_normal, Promotion.crest(s.rank))
	s.rank += 1
	bar._process(0.0)
	assert_eq(bar._crest.texture_normal, Promotion.crest(s.rank))
	assert_eq(TopBar.CREST, Promotion.crest(s.rank).get_size() * 2.0, "a whole multiple, so its pixels stay sharp")
	var opened := [false]
	bar.crest_pressed.connect(func(): opened[0] = true)
	bar._crest.pressed.emit()
	assert_true(opened[0], "tapping it asks for Self › Promotion")
	_teardown()


func test_an_enemy_winds_up_strikes_and_falls() -> void:
	_setup()
	var view: Control = load("res://scripts/battle/battle_view.gd").new()
	view.size = Vector2(720, 520)
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	var c: Combat = _game.combat
	var boss := c._make_enemy("goblin_king", 1000.0, 1.0, 0.0, true)
	boss["x"] = Combat.ATTACK_RANGE
	c.enemies.assign([boss])
	view._sync_enemies()
	view._sync_enemies()
	var sprite: EnemySprite = view._enemy_sprites[boss["id"]]
	assert_eq(sprite.frame_coords, Vector2i(0, 0), "it stands")
	boss["attack_cd"] = 0.001
	view._sync_enemies()
	assert_eq(sprite.frame_coords.y, sprite.info["rows"].find("attack"), "then winds up")
	boss["attack_cd"] = 1.0
	view._on_events([{"type": "hero_hit", "enemy": boss["id"], "dmg": 1.0, "special": true}])
	view._sync_enemies()
	assert_eq(sprite.frame_coords, Vector2i(int(sprite.info["strike"]["special"]), sprite.info["rows"].find("special")),
		"the blow shows its strike frame")
	c.enemies.clear()
	view._on_events([{"type": "kill", "enemy": boss["id"], "gold": 0.0, "boss": true}])
	assert_true(view._fallen.has(sprite), "killed, it lies on the road")
	var fell_at := sprite.position.x
	c.distance += 10.0
	view._sync_enemies()
	assert_eq(sprite.position.x, fell_at - 10.0 * BattleView.PIXEL_SCALE, "and the road carries it off")
	sprite.modulate.a = 0.0
	view._sync_enemies()
	assert_true(view._fallen.is_empty(), "until it has faded")
	_teardown()


func test_enemies_stand_still_and_lunge_when_they_strike() -> void:
	_setup()
	var view: Control = load("res://scripts/battle/battle_view.gd").new()
	view.size = Vector2(720, 520)
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	var c: Combat = _game.combat
	var ghoul := c._make_enemy("ghoul", 1000.0, 1.0, 0.0, false)
	ghoul["x"] = Combat.ATTACK_RANGE
	c.enemies.assign([ghoul])
	view._sync_enemies()
	view._time = 0.5 # a walking ghoul would be on another frame by now
	view._sync_enemies()
	var sprite: Sprite2D = view._enemy_sprites[ghoul["id"]]
	assert_eq(sprite.frame, 0, "a standing ghoul doesn't walk in place")
	var stood_at := sprite.position.x
	view._on_events([{"type": "hero_hit", "enemy": ghoul["id"], "dmg": 1.0}])
	for t in Engine.get_main_loop().get_processed_tweens():
		t.custom_step(BattleView.ENEMY_LUNGE_IN)
	view._sync_enemies()
	assert_true(sprite.position.x < stood_at, "it lunges at the knight")
	assert_true(view._recoil > 0.0, "the knight is knocked back")
	for t in Engine.get_main_loop().get_processed_tweens():
		t.custom_step(1.0)
	view._sync_enemies()
	assert_eq(sprite.position.x, stood_at, "and steps back")
	assert_eq(view._recoil, 0.0)
	c.enemies.clear()
	_teardown()


func test_battle_view_handles_every_event() -> void:
	var s := _setup()
	var view: Control = load("res://scripts/battle/battle_view.gd").new()
	view.size = Vector2(720, 520)
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	var c: Combat = _game.combat
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# Bring the monster and a run's chest on screen so hit, kill and chest events have sprites.
	c.request_trial()
	for i in 60: # the run under way fades out first
		if c.trial_active:
			break
		c.step(0.05, s, rng)
	var monster_id: int = c.enemies[0]["id"]
	c._spawn_chest([])
	var chest_id: int = c.enemies[-1]["id"]
	view._sync_enemies()
	view._process(0.05)
	view._on_events([
		{"type": "skill", "id": "rend"},
		{"type": "hit", "enemy": monster_id, "dmg": 10.0, "crit": false, "skill": true},
		{"type": "skill", "id": "battle_cry"},
		{"type": "skill", "id": "cleave"},
		{"type": "heal", "amount": 25.0},
		{"type": "hero_hit", "enemy": monster_id, "dmg": 5.0},
		{"type": "trial_spawned", "enemy": monster_id, "rank": 6},
		{"type": "kill", "enemy": monster_id, "gold": 0.0, "boss": false},
		{"type": "promoted", "rank": 6},
		{"type": "trial_failed", "reason": "time"},
		{"type": "trial_failed", "reason": "defeat"},
		{"type": "buff_end", "id": "battle_cry"},
		{"type": "stage_clear", "stage": 4, "reward": {"ingots": 1}},
		{"type": "stage_clear", "stage": 10, "reward": {"ingots": 1, "stars": 5, "scrolls": 3}},
		{"type": "stage_clear", "stage": 11, "reward": {}},
		{"type": "boss_spawned"},
		{"type": "boss_failed", "reason": "time"},
		{"type": "hero_died"},
		{"type": "hero_revived"},
		{"type": "chest_spawned", "enemy": chest_id},
		{"type": "chest_opened", "enemy": chest_id, "gold": 12.0, "exp": 6.0},
		{"type": "run_reset"},
	])
	# Statuses, ticks and passives (on the chest's spot, now open: nothing to draw them on is fine too).
	view._on_events([
		{"type": "skill", "id": "heavy_blow", "passive": true},
		{"type": "skill", "id": "thrown_dagger"},
		{"type": "skill", "id": "lunge"},
		{"type": "dash", "enemy": chest_id, "ground": 40.0},
		{"type": "status", "enemy": chest_id, "status": "knockback", "time": 0.0},
		{"type": "status", "enemy": chest_id, "status": "bleed", "time": 3.0},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "dot": "burn"},
		{"type": "hp_cost", "amount": 9.0},
		{"type": "skill", "id": "whirlwind"},
		{"type": "skill", "id": "shoulder_bash"},
		{"type": "raise", "id": "rend", "time": 0.4},
		{"type": "skill", "id": "rend", "raised": true},
		{"type": "status", "enemy": chest_id, "status": "flinch", "time": 0.0},
		{"type": "hero_hit", "enemy": chest_id, "dmg": 5.0, "parried": true},
		{"type": "skill", "id": "battle_tempo", "passive": true},
		{"type": "skill", "id": "full_moon", "passive": true},
		{"type": "raise", "id": "moon_flurry", "time": 0.5, "moonlit": true},
		{"type": "skill", "id": "moon_flurry", "raised": true, "moonlit": true},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "cut": 6, "last": true, "id": "moon_flurry"},
		{"type": "hit", "enemy": -1, "dmg": 3.0, "crit": false, "skill": true, "cut": 5, "last": false, "id": "moon_flurry"},
		{"type": "skill", "id": "breakthrough"},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "rush": 1, "id": "breakthrough"},
		{"type": "skill", "id": "cinder_step"},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "rush": 1, "id": "cinder_step"},
		{"type": "cinders", "id": "cinder_step", "count": 1},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "blast": true},
		{"type": "skill", "id": "ember_wave"},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "wave": 1, "id": "ember_wave"},
		{"type": "skill", "id": "bloodrite", "value": 0.6},
		{"type": "skill", "id": "cinderbrand", "passive": true},
		{"type": "raise", "id": "heartfire", "time": 0.4},
		{"type": "skill", "id": "heartfire", "raised": true},
		{"type": "raise", "id": "void_rend", "time": 0.6},
		{"type": "skill", "id": "void_rend", "raised": true},
		{"type": "collapse", "id": "void_rend", "x": 40.0, "enemy": chest_id},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "collapse": true, "low": true},
		{"type": "collapse", "id": "void_rend", "x": 40.0, "enemy": -1},
		{"type": "skill", "id": "black_sun"},
		{"type": "sunfall", "id": "black_sun", "enemies": [chest_id]},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true},
		{"type": "sunfall", "id": "black_sun", "enemies": []},
		{"type": "ember", "enemy": chest_id, "early": true},
		{"type": "hit", "enemy": chest_id, "dmg": 3.0, "crit": false, "skill": true, "burst": true},
	])
	assert_eq(view._opened.size(), 1, "(the open chest stays on the road)")
	c.runs += 1
	view._process(0.05)
	assert_true(view._opened.is_empty(), "(and goes with the next run)")
	c.trial_active = false
	c.enemies.clear()
	_teardown()


func test_every_skill_has_an_effect_and_a_sound() -> void:
	for id in SkillDB.SKILLS:
		assert_true(BattleView.SKILL_FX.has(id), id)
		assert_true(BattleView.SKILL_FX[id]["at"] in ["target", "hits", "feet", "hero", "front", "throw", "moon", "road", "way", "sky"], id)
		var tex: Texture2D = load(BattleView.SKILL_FX_DIR % id)
		assert_true(tex != null, "%s has a sheet" % id)
		assert_eq(tex.get_width() % tex.get_height(), 0, "%s: a row of square frames" % id)
		assert_true(FileAccess.file_exists("res://assets/audio/sfx/skill_%s.wav" % id), "%s has a sound" % id)


func test_big_hits_stop_and_shake_then_recover() -> void:
	var s := _setup()
	var view: Control = load("res://scripts/battle/battle_view.gd").new()
	view.size = Vector2(720, 520)
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	var c: Combat = _game.combat
	var ghoul := c._make_enemy("ghoul", 1e9, 1.0, 0.0, false)
	ghoul["x"] = Combat.ATTACK_RANGE
	c.enemies.assign([ghoul])
	view._sync_enemies()
	view._on_events([
		{"type": "skill", "id": "void_rend"},
		{"type": "hit", "enemy": ghoul["id"], "dmg": 10.0, "crit": false, "skill": true},
		{"type": "hit", "enemy": ghoul["id"], "dmg": 10.0, "crit": false, "skill": true},
	])
	assert_true(Engine.time_scale < 1.0, "a hit-stop")
	view._exit_tree()
	view._hit_stop(0.0)
	assert_eq(Engine.time_scale, 1.0, "(none of no length, which would never end)")
	view._hit_stop(0.1)
	assert_true(view._trauma > 0.0, "and a shake")
	view._on_events([{"type": "skill", "id": "rend"},
		{"type": "hit", "enemy": ghoul["id"], "dmg": 10.0, "crit": false, "skill": true}])
	# The stop began mid-frame: this frame's delta is still at full speed, and must not use it up.
	view._sync_feel(1.0 / 60.0)
	assert_true(Engine.time_scale < 1.0, "the stop outlasts the frame it began in")
	assert_true(view._trauma > 0.4, "and so does the shake")
	for i in 200: # three seconds of frames, each measured at the speed the last one left
		view._sync_feel(view._frame_scale / 60.0)
	assert_eq(Engine.time_scale, 1.0, "the game runs at full speed again")
	assert_eq(view._trauma, 0.0)
	assert_eq(view._world.position, Vector2.ZERO, "the world is back in place")
	view._hit_stop(1.0)
	_nodes.erase(view)
	view.free() # leaving mid-stop also restores the speed
	assert_eq(Engine.time_scale, 1.0)
	c.enemies.clear()
	_teardown()


func test_tapping_a_skill_icon_casts_it() -> void:
	_setup()
	var bar := SkillBar.new()
	Engine.get_main_loop().root.add_child(bar)
	_nodes.append(bar)
	bar.size = Vector2(680, 112)
	var c: Combat = _game.combat
	c._use_set(false) # another test may have left a boss fight
	var saved_skills := c.skills
	var state: PlayerState = _game.state
	state.skill_slots = ["rend", "heavy_blow", "", "", "", ""]
	c.skills = [{"id": "rend", "level": 1, "cd": 0.0}, {"id": "heavy_blow", "level": 1, "cd": 0.0}]
	var ghoul := c._make_enemy("ghoul", 1e9, 1.0, 0.0, false)
	ghoul["x"] = Combat.ATTACK_RANGE
	c.enemies.assign([ghoul])
	bar._process(0.0)
	assert_eq(bar.id_at(bar.rect_of(1).get_center()), "heavy_blow", "the second slot")
	assert_false(bar.tap_skill("heavy_blow"), "a passive takes no tap")
	assert_true(bar.tap_skill("rend"), "a ready skill casts")
	var events := c.step(0.01, _game.state, _game.rng)
	assert_true(events.any(func(e): return e["type"] == "raise" and e["id"] == "rend"), "on the next step")
	assert_false(bar.tap_skill("rend"), "then it's on cooldown")
	c.enemies.clear()
	c.skills = saved_skills
	_teardown()


func test_heals_from_crits_float_as_one_number() -> void:
	_setup()
	var view: Control = load("res://scripts/battle/battle_view.gd").new()
	view.size = Vector2(720, 520)
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	var before: int = view._fx.get_child_count()
	view._on_events([{"type": "heal", "amount": 5.0, "quiet": true}, {"type": "heal", "amount": 7.0, "quiet": true}])
	assert_eq(view._heal_sum, 12.0)
	assert_eq(view._fx.get_child_count(), before, "nothing floats yet")
	view._float_heal_sum()
	assert_eq(view._fx.get_child_count(), before + 1, "one number")
	assert_eq(view._heal_sum, 0.0)
	_teardown()


func test_settings_dialog_changes_reminders() -> void:
	var s := _setup()
	var host := _panel("res://scripts/ui/sub_tabs.gd")
	var d: AcceptDialog = load("res://scripts/ui/settings_dialog.gd").open(host)
	var toggles := d.find_children("*", "CheckButton", true, false)
	var evening: Array = toggles.filter(func(t): return t.text == "Evening reminder")
	assert_eq(evening.size(), 1)
	assert_true(evening[0].button_pressed)
	evening[0].button_pressed = false
	assert_false(s.settings["remind_evening"])
	var hour: OptionButton = d.find_children("*", "OptionButton", true, false)[0]
	hour.select(Reminders.HOURS.find(22))
	hour.item_selected.emit(hour.selected)
	assert_eq(s.settings["remind_hour"], 22)
	_teardown()


func test_battery_saver_caps_the_frame_rate() -> void:
	var s := _setup()
	var before := Engine.max_fps
	var d: AcceptDialog = load("res://scripts/ui/settings_dialog.gd").open(_panel("res://scripts/ui/sub_tabs.gd"))
	var saver: CheckButton = d.find_children("*", "CheckButton", true, false).filter(func(t): return t.text == "Battery saver")[0]
	assert_false(saver.button_pressed, "off until asked for")
	saver.button_pressed = true
	assert_eq(Engine.max_fps, 60)
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(back.settings["battery_saver"], "saved")
	saver.button_pressed = false
	assert_eq(Engine.max_fps, 0, "the screen's own pace again")
	var old := s.to_dict()
	old["settings"].erase("battery_saver")
	assert_false(PlayerState.from_dict(old).settings["battery_saver"], "a save from before the switch")
	Engine.max_fps = before
	_teardown()


## Last Light from the talk to the battle's scroll and Past pages, paid once.
func test_last_light_is_answered_once_and_read_later() -> void:
	var s := _setup()
	var journal: Journal = _game.journal
	var today := DayKey.today()
	_game.journal = Journal.new()
	Fireside.draft = {}
	Vesper.clock = {"day": today, "hour": 18}
	var button: Button = _panel("res://scripts/battle/fireside_button.gd")
	assert_false(button.visible, "the owl's there for that")
	var talk: FiresideTalk = _panel("res://scripts/ui/fireside_talk.gd")
	talk.start(today)
	_tap_on(talk)
	for q in Fireside.QUESTIONS:
		assert_eq(talk.step, "ask")
		assert_true(talk._about.text.begins_with(q[1]), "the question's own name is in sight")
		assert_eq(talk.row.get_children().map(func(b): return b.text), q[2])
		assert_true(talk.finish.disabled)
		talk.row.get_child(1).pressed.emit()
		assert_eq(talk.step, "reply")
		talk.back.pressed.emit()
		assert_eq(talk.step, "ask", "a pick can be changed")
		talk.row.get_child(3).pressed.emit()
		_tap_on(talk)
	assert_eq(talk.step, "note")
	talk.put_off()
	assert_false(talk.is_talking())
	assert_true(_game.journal.firesides.is_empty(), "nothing's saved or paid yet")
	talk.start(today)
	_tap_on(talk)
	assert_eq(talk.step, "note", "everything picked was kept")
	assert_false(talk.finish.disabled)
	talk.note.text = "A fine day."
	var stars: int = s.currencies["stars"]
	talk.finish.pressed.emit()
	assert_eq(s.currencies["stars"], stars + Fireside.reward()["stars"])
	for q in Fireside.QUESTIONS:
		assert_eq(int(_game.journal.firesides[today][q[0]]), 4, q[0])
	assert_eq(_game.journal.firesides[today]["note"], "A fine day.")
	assert_near(_game.combat.stats["gold_find"], Stats.compute(s)["gold_find"] * 1.1, 0.0001)
	assert_false(_game.finish_fireside(today, {}, ""), "once a day")
	assert_eq(s.currencies["stars"], stars + Fireside.reward()["stars"])
	button.refresh()
	assert_true(button.visible and button._time.text != "", "the rest left")
	assert_true(load("res://scripts/ui/fireside_dialog.gd").open_latest(button) != null)
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	assert_true(pages._fireside.visible)
	pages._selected = DayKey.shift(today, -1)
	pages.refresh()
	assert_false(pages._fireside.visible)
	s.rested_until = 0
	button.refresh()
	assert_false(button.visible, "done and worn off")
	Vesper.clock = {}
	_game.journal = journal
	_game.save_journal()
	_teardown()


## Two taps: the first ends the typing.
func _tap_on(talk: FiresideTalk) -> void:
	talk.go_on()
	assert_eq(talk.speech.visible_ratio, 1.0)
	talk.go_on()


## Old cells left in beside the new ones would stretch the pop-up a little on every tap.
func test_tapping_a_day_leaves_past_pages_its_size() -> void:
	_setup()
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	var cells: int = pages._grid.get_child_count()
	var rows: int = pages._day_list.get_child_count()
	pages.refresh()
	assert_eq(pages._grid.get_child_count(), cells)
	assert_eq(pages._day_list.get_child_count(), rows)
	_teardown()


func test_a_day_of_past_pages_is_read_first_and_edited_with_the_quill() -> void:
	_setup()
	var journal: Journal = _game.journal
	_game.journal = Journal.new()
	var day := DayKey.shift(DayKey.today(), -3)
	var dishes: String = _game.journal.add_task("Dishes", "chores", 0, day)
	var walk: String = _game.journal.add_task("Walk", "health", 0, day)
	_game.journal.set_done(dishes, day, true, DayKey.today())
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	pages._selected = day
	pages.refresh()
	var remove := func() -> Array:
		return pages.find_children("*", "Button", true, false).filter(func(b): return b.tooltip_text == "Remove" and not b.is_queued_for_deletion())
	assert_eq(remove.call().size(), 0, "nothing to take out by accident")
	pages._add.get_popup().id_pressed.emit(0)
	assert_true(_game.journal.is_done(walk, day), "one tap in the list adds it")
	assert_true(pages._add.disabled, "nothing left to add")
	pages._edit.pressed.emit()
	var crosses: Array = remove.call()
	assert_eq(crosses.size(), 2)
	crosses[0].pressed.emit()
	assert_false(_game.journal.is_done(dishes, day))
	assert_true(pages._editing, "still open for the next one")
	_game.log_task(walk, day, false)
	assert_false(pages._edit.visible or pages._editing, "an empty day has nothing to edit")
	_game.journal = journal
	_game.save_journal()
	_teardown()


func test_past_pages_stop_at_this_month() -> void:
	_setup()
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	assert_true(pages._next.disabled)
	pages._shift_month(-1)
	assert_false(pages._next.disabled)
	_teardown()


func test_past_pages_left_open_go_on_to_the_new_day() -> void:
	_setup()
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	pages._today = DayKey.shift(DayKey.today(), -1)
	var cell: Button = pages._day_cell(DayKey.today(), 1, pages._today)
	assert_eq(cell.disabled, Wardrobe.theme(DayKey.today()) == "", "a day to come, by the old date")
	cell.free()
	pages._process(0.0)
	assert_eq(pages._today, DayKey.today())
	_teardown()


func test_past_pages_mark_the_holidays() -> void:
	_setup()
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	var marks := func(day: String, today: String) -> int:
		var cell: Button = pages._day_cell(day, 1, today)
		var found := cell.find_children("*", "TextureRect", true, false).size()
		cell.free()
		return found
	assert_eq(marks.call("2025-12-25", "2026-01-01"), 2, "a border and its picture")
	assert_eq(marks.call("2025-12-26", "2026-01-01"), 1, "a border around it")
	assert_eq(marks.call("2025-12-11", "2026-01-01"), 0)
	assert_eq(marks.call("2025-04-01", "2026-01-01"), 2, "nobody dresses for this one")
	assert_eq(marks.call("2025-12-25", "2025-12-01"), 2, "one to come too")
	pages._selected = "2025-10-31"
	pages.refresh()
	assert_true(pages._event.visible and pages._event_icon.visible)
	assert_eq(pages._event.text, "Halloween")
	pages._selected = "2025-10-30"
	pages.refresh()
	assert_eq(pages._event.text, "Around Halloween")
	assert_false(pages._event_icon.visible)
	pages._selected = "2025-10-20"
	pages.refresh()
	assert_false(pages._event.visible or pages._event_icon.visible)
	var journal: Journal = _game.journal
	_game.journal = Journal.new()
	_game.journal.add_task("Dishes", "chores", 0, DayKey.today())
	pages._selected = "2199-12-25"
	pages.refresh()
	assert_true(pages._add.disabled, "nothing can be logged on a day to come")
	_game.journal = journal
	_teardown()


## A phone's clock that was once ahead leaves tasks on days to come.
func test_a_task_logged_ahead_can_be_reached() -> void:
	_setup()
	var journal: Journal = _game.journal
	_game.journal = Journal.new()
	var day := DayKey.shift(DayKey.today(), 40)
	var id: String = _game.journal.add_task("Dishes", "chores", 0, DayKey.today())
	_game.journal.logs[day] = [id]
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	assert_false(pages._next.disabled)
	var cell: Button = pages._day_cell(day, 1, DayKey.today())
	assert_false(cell.disabled)
	cell.free()
	_game.journal = journal
	_teardown()


func test_the_ledger_goes_to_a_file_and_back() -> void:
	_setup()
	var journal: Journal = _game.journal
	var path := "user://test_ledger_backup.json"
	_game.journal = SampleTasks.journal(DayKey.today())
	var pages: Control = _panel("res://scripts/ui/journal_panel.gd")
	pages.save_to(path)
	_game.journal = Journal.new()
	pages.confirm_restore("not a backup", "no")
	assert_eq(pages.find_children("*", "ConfirmationDialog", true, false).size(), 0)
	pages.confirm_restore(SaveFile.import_text(path), "no")
	assert_true(_game.journal.tasks.is_empty(), "asks first")
	pages.find_children("*", "ConfirmationDialog", true, false)[0].confirmed.emit()
	assert_eq(_game.journal.tasks.size(), 7)
	_game.journal.chests[DayKey.today()] = true
	assert_true(_game.restore_journal(SaveFile.import_text(path)))
	assert_true(_game.journal.chests.has(DayKey.today()), "today's chest can't pay again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_game.journal = journal
	_game.save_journal()
	_teardown()


func test_region_map_moves_the_knight() -> void:
	var s := _setup() # best stage 80: lands up to the Bone Wastes are open
	s.stage = 80
	var host := _panel("res://scripts/ui/sub_tabs.gd")
	var d: AcceptDialog = load("res://scripts/ui/region_map.gd").open(host)
	var banners := d.find_children("*", "LandBanner", true, false)
	assert_eq(banners.size(), Biomes.LIST.size(), "(a banner per land)")
	var locked := banners.filter(func(b): return b.locked).map(func(b): return b.land)
	var open := banners.filter(func(b): return not b.locked).map(func(b): return b.land)
	assert_true(locked.has(Biomes.LIST.size() - 1), "(the last land is still locked)")
	assert_true(open.has(0) and open.has(Biomes.index_for_stage(80)))
	# The current land's stages are shown; the first land's open on a tap.
	assert_eq(_buttons(d, Biomes.zone(80)).filter(func(b): return b.button_pressed).size(), 1, "(current stage marked)")
	for b in _buttons(d, "X"):
		assert_eq(b.icon != null, b.disabled, "(only what's locked has a padlock)")
	for b: LandBanner in banners:
		assert_true(b._arrow.is_inside_tree(), "(freed with its banner)")
		assert_eq(b._arrow.visible, not b.locked)
	assert_false(banners[0].opened)
	banners[0].pressed.emit()
	assert_true(banners[0].opened, "(its arrow turns)")
	var third := _buttons(d, "III")
	assert_true(third.size() >= 1, "(cleared stages of the first land)")
	third[0].pressed.emit()
	assert_eq(s.stage, 2, "(moved to 1-3)")
	assert_eq(s.best_stage, 80)
	assert_true(d.is_queued_for_deletion(), "(the map closes)")
	_teardown()


func test_stage_bar_boss_button() -> void:
	var s := _setup()
	s.stage = 3
	s.waves = 4
	var bar: StageBar = _panel("res://scripts/battle/stage_bar.gd")
	var c := Combat.new(Stats.compute(s))
	bar.show_progress(s, c)
	assert_eq(bar.boss_button.text, "Challenge", "(the boss can be called at any time)")
	assert_eq(bar.filled, 4, "(a notch for each wave cleared)")
	assert_false(bar.boss_button.disabled)
	assert_eq(bar.boss_button.size.y, StageBar.HEIGHT, "(a tap above or below its plate doesn't open the map)")
	bar.boss_button.pressed.connect(func(): c.request_boss())
	bar.boss_button.pressed.emit()
	bar.show_progress(s, c)
	assert_eq(bar.boss_button.text, "Coming…")
	assert_true(bar.boss_button.disabled)
	c.step(0.1, s, RandomNumberGenerator.new())
	bar.show_progress(s, c)
	assert_true(c.boss_active)
	assert_true(bar.boss_button.text.begins_with("BOSS"), bar.boss_button.text)
	_teardown()


func test_nav_bar_switches_pages() -> void:
	_setup()
	var host := _panel("res://scripts/ui/sub_tabs.gd")
	var tabs := TabContainer.new()
	host.add_child(tabs)
	for page in ["Ledger", "Self", "Gear"]:
		var c := Control.new()
		c.name = page
		tabs.add_child(c)
	var nav = load("res://scripts/ui/nav_bar.gd").new()
	host.add_child(nav)
	nav.setup(tabs, ["ledger", "self", "gear"])
	assert_false(tabs.tabs_visible, "the TabContainer's own small tabs are hidden")
	var gear: Array = _buttons(nav, "Gear")
	assert_eq(gear.size(), 1)
	assert_true(gear[0].get_node("Icon").texture != null, "each tab has an icon")
	assert_true(nav.custom_minimum_size.y >= 84, "tabs are at least 48dp tall")
	gear[0].pressed.emit()
	assert_eq(tabs.current_tab, 2)
	assert_true(gear[0].button_pressed)
	assert_false(_buttons(nav, "Ledger")[0].button_pressed)
	tabs.current_tab = 1 # switching from code lights the right tab too
	assert_true(_buttons(nav, "Self")[0].button_pressed)
	_buttons(nav, "Self")[0].pressed.emit()
	assert_eq(tabs.current_tab, 1, "with no home page a tab stays open")
	_teardown()


func test_tapping_the_open_tab_again_goes_home() -> void:
	_setup()
	var host := _panel("res://scripts/ui/sub_tabs.gd")
	var tabs := TabContainer.new()
	host.add_child(tabs)
	for page in ["Ledger", "Self", "Home"]:
		var c := Control.new()
		c.name = page
		tabs.add_child(c)
	tabs.current_tab = 2
	var nav = load("res://scripts/ui/nav_bar.gd").new()
	host.add_child(nav)
	nav.setup(tabs, ["ledger", "self"], [], 2)
	assert_eq(_buttons(nav, "Home").size(), 0, "home has no button")
	assert_true(nav.at_home())
	assert_false(_buttons(nav, "Ledger")[0].button_pressed, "no tab lit at home")
	_buttons(nav, "Self")[0].pressed.emit()
	assert_eq(tabs.current_tab, 1)
	assert_true(_buttons(nav, "Self")[0].button_pressed)
	_buttons(nav, "Self")[0].pressed.emit()
	assert_eq(tabs.current_tab, 2, "a second tap closes it")
	assert_false(_buttons(nav, "Self")[0].button_pressed)
	nav.open(0)
	nav.open(0)
	assert_eq(tabs.current_tab, 0, "opening from code never closes")
	_teardown()


func test_top_bar_menu_opens_the_journal_and_settings() -> void:
	_setup()
	var bar := _panel("res://scripts/ui/top_bar.gd")
	var button: Button = bar.find_child("Menu", true, false)
	assert_true(button != null, "the menu button sits in the top bar")
	button.pressed.emit()
	assert_true(bar.menu.visible, "the menu opens")
	assert_eq(bar.menu.item_count, 2)
	bar.menu.id_pressed.emit(0)
	var dialogs := bar.find_children("*", "JournalDialog", true, false)
	assert_eq(dialogs.size(), 1)
	assert_eq(dialogs[0].find_children("*", "JournalPanel", true, false).size(), 1)
	dialogs[0].free()
	bar.menu.id_pressed.emit(1)
	assert_eq(bar.find_children("*", "SettingsDialog", true, false).size(), 1)
	_teardown()


func test_tapping_the_menu_button_while_open_closes_the_menu() -> void:
	_setup()
	var bar := _panel("res://scripts/ui/top_bar.gd")
	var button: Button = bar.find_child("Menu", true, false)
	button.button_down.emit()
	button.pressed.emit()
	assert_true(bar.menu.visible)
	bar.menu.hide() # the tap's press closes the popup...
	button.button_down.emit()
	button.pressed.emit() # ...and its release must not reopen it
	assert_false(bar.menu.visible, "the same tap doesn't reopen it")
	bar._menu_closed_at -= 1000
	button.button_down.emit()
	button.pressed.emit()
	assert_true(bar.menu.visible, "opens again")
	button.button_down.emit() # the popup may close only after the button's press, on a slow tap too
	bar.menu.hide()
	button.pressed.emit()
	assert_false(bar.menu.visible, "nor when the popup closes after the press")
	bar._menu_closed_at -= 1000 # a later tap opens it again
	button.button_down.emit()
	button.pressed.emit()
	assert_true(bar.menu.visible)
	_teardown()


func test_top_bar_shows_the_hero_level() -> void:
	var s := _setup()
	s.hero_level = 42
	s.hero_exp = Balance.exp_to_next(42) * 0.25
	var bar := _panel("res://scripts/ui/top_bar.gd")
	bar._process(0.0)
	assert_eq(bar.find_children("*", "Label", true, false).filter(
		func(l): return l.text == "Lv 42").size(), 1, "the portrait shows the level")
	var exp_bar: ProgressBar = bar.find_child("ExpBar", true, false)
	assert_near(exp_bar.value, 0.25, 0.001)
	var opened := [false]
	bar.portrait_pressed.connect(func(): opened[0] = true)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	bar.portrait._gui_input(tap)
	assert_true(opened[0], "tapping the portrait asks for Self › Stats")
	_teardown()


func test_text_never_goes_below_the_minimum_size() -> void:
	var l := UITheme.label("tiny", 12)
	var b := UITheme.button("tiny", 14)
	assert_eq(l.get_theme_font_size("font_size"), UITheme.MIN_FONT)
	assert_eq(b.get_theme_font_size("font_size"), UITheme.MIN_FONT)
	l.free()
	b.free()


func test_growth_rows_preview_the_upgrade() -> void:
	var s := _setup()
	s.gold = 1e9
	var panel := _panel("res://scripts/ui/growth_panel.gd")
	panel.refresh()
	var row: Dictionary = panel._rows["atk"]
	var p := Growth.preview(s, "growth", "atk", 1, "atk")
	assert_eq(row["preview"].text, Stats.change_text("atk", p[0], p[1]))
	assert_eq(panel._summary["atk"].text, Stats.text("atk", Stats.compute(s)["atk"]))
	panel._set_amount(10)
	assert_true(row["buy"].text.ends_with("+10"), "the button shows how many levels it buys")
	row["buy"].pressed.emit()
	assert_eq(s.growth["atk"], 10)
	_teardown()


func test_gear_details_pop_up_when_an_item_is_tapped() -> void:
	var s := _setup()
	Armory.add_item(s, "weapon", 0)
	Armory.add_item(s, "weapon", 1, false)
	var p: GearPanel = _panel("res://scripts/ui/gear_panel.gd")
	assert_false(p._dialog.visible, "no details until an item is tapped")
	p._cells[1].pressed.emit()
	assert_true(p._dialog.visible, "tapping an item opens its details")
	assert_eq(p._dialog.heading.text, GearDB.item_name("weapon", 1))
	assert_true(p._cells[1].selected)
	p._equip.pressed.emit()
	assert_eq(s.equipped["weapon"], 1)
	assert_false(p._dialog.visible, "equipping closes the pop-up")
	p._cells[2].pressed.emit()
	assert_false(p._equip.visible, "a locked item has no actions")
	assert_true(p._d_effect.text.begins_with("When equipped: "), p._d_effect.text)
	p._dialog.hide()
	_teardown()


func test_gear_buttons_are_dark_with_nothing_to_do() -> void:
	var s := _setup()
	Armory.add_item(s, "weapon", 0)
	Armory.equip_best(s)
	var p: GearPanel = _panel("res://scripts/ui/gear_panel.gd")
	assert_true(p._best_button.disabled, "he wears the best")
	assert_true(p._merge_all_button.disabled, "nothing to merge")
	Armory.add_item(s, "weapon", 1, false)
	s.items[GearDB.item_id("weapon", 0)]["count"] = Balance.MERGE_COST
	_game.gear_changed()
	assert_false(p._best_button.disabled)
	assert_false(p._merge_all_button.disabled)
	p._cells[1].pressed.emit()
	assert_true(p._d_effect.text.begins_with("When equipped: "), p._d_effect.text)
	p._dialog.hide()
	p._best_button.pressed.emit()
	assert_eq(s.equipped["weapon"], 1)
	assert_true(p._best_button.disabled)
	p._cells[1].pressed.emit()
	assert_true(p._d_effect.text.begins_with("Equipped: "), p._d_effect.text)
	p._dialog.hide()
	_teardown()


func test_gear_tile_shows_copies_level_and_dot() -> void:
	var s := _setup()
	Armory.add_item(s, "weapon", 0)
	s.items[GearDB.item_id("weapon", 0)]["count"] = Balance.MERGE_COST
	s.items[GearDB.item_id("weapon", 0)]["level"] = 3
	var cell = load("res://scripts/ui/item_cell.gd").new()
	_nodes.append(cell)
	cell.show_item(s, "weapon", 0)
	assert_eq(cell.bar_label.text, "%d/%d" % [Balance.MERGE_COST, Balance.MERGE_COST])
	assert_eq(cell.corner.text, "+3")
	assert_eq(cell.badge.text, "E")
	assert_true(cell.dot.visible, "a full bar can merge")
	cell.show_item(s, "weapon", 1)
	assert_eq(cell.bar_label.text, "", "locked items have no bar")
	_teardown()


func test_skill_tiles_have_names_and_copy_bars() -> void:
	var s := _setup()
	SkillBook.add_skill(s, "lunge")
	var panel := _panel("res://scripts/ui/skills_panel.gd")
	panel.refresh()
	var tile: CollectionTile = panel._grid_tiles["lunge"]
	assert_eq(tile.name_label.text, SkillDB.info("lunge")["name"])
	assert_eq(tile.corner.text, "Lv %d" % s.skills["lunge"]["level"])
	assert_true(tile.bar_label.text.ends_with("/%d" % SkillDB.level_cost(s.skills["lunge"]["level"])))
	_teardown()


func test_lists_scroll_from_anywhere_but_sliders_and_inner_buttons_keep_touches() -> void:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	scroll.add_child(box)
	var row := Button.new()
	var inner := Button.new()
	row.add_child(inner)
	var panel := PanelContainer.new()
	var slider := HSlider.new()
	for c in [row, panel, slider]:
		box.add_child(c)
	var outside := Button.new()
	TouchScroll.prepare(scroll)
	TouchScroll._pass_touches(outside)
	assert_eq(row.mouse_filter, Control.MOUSE_FILTER_PASS, "a button in a list passes touches to it")
	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_PASS, "so does a panel")
	assert_eq(inner.mouse_filter, Control.MOUSE_FILTER_STOP, "a button inside a button keeps its touches")
	assert_eq(slider.mouse_filter, Control.MOUSE_FILTER_STOP, "a slider keeps its drags")
	assert_eq(outside.mouse_filter, Control.MOUSE_FILTER_STOP, "controls outside lists are left alone")
	assert_eq(scroll.scroll_deadzone, TouchScroll.DEADZONE, "a wobbly tap is not a scroll")
	scroll.free()
	outside.free()


func test_developer_mode_offers_cheats() -> void:
	var s := _setup()
	var d := SettingsDialog.new()
	Engine.get_main_loop().root.add_child(d)
	d._setup()
	assert_false(d._cheats.visible, "no cheats until developer mode is on")
	_buttons(d, "Developer mode")[0].button_pressed = true
	assert_true(s.settings["dev_mode"])
	assert_true(d._cheats.visible, "developer mode shows the Cheats button")
	d.free()
	_teardown()


func test_the_battle_draws_its_land_with_every_art_pixel_one_width() -> void:
	var s := _setup()
	var view := BattleView.new()
	Engine.get_main_loop().root.add_child(view)
	view._sync_biome(0.0)
	assert_eq(view._layers, Biomes.layers(Biomes.for_stage(s.stage)["id"]))
	assert_true(view.material != null)
	assert_eq(view.texture_filter, CanvasItem.TEXTURE_FILTER_PARENT_NODE, "(a filter would blur the fighters, its children)")
	view.free()
	_teardown()


func test_hold_repeat_taps_once_and_repeats_while_held() -> void:
	var b := UITheme.button("Buy")
	Engine.get_main_loop().root.add_child(b)
	_nodes.append(b)
	var count := [0]
	UITheme.hold_repeat(b, func(): count[0] += 1)
	b.pressed.emit()
	assert_eq(count[0], 1, "a tap runs once")
	b.set_meta("held", true) # as after the hold timer has fired
	b.pressed.emit()
	assert_eq(count[0], 1, "letting go of a hold isn't an extra tap")


func test_expand_gives_the_menu_the_battle_space() -> void:
	_setup()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(main)
	_nodes.append(main)
	var battle: Control = main.find_children("*", "BattleView", true, false)[0]
	var strip: Control = main.find_child("BattleStrip", true, false)
	assert_true(battle.visible)
	main.find_child("Bigger menu", true, false).pressed.emit()
	assert_false(battle.visible)
	assert_true(strip.visible)
	main.find_child("Bigger menu", true, false).pressed.emit()
	assert_true(battle.visible)
	assert_false(strip.visible)
	var nav = main.find_child("Nav", true, false)
	assert_eq(nav._dots.size(), 5, "every tab can show a red dot")
	_teardown()


func test_the_game_opens_on_the_home_pane() -> void:
	_setup()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(main)
	_nodes.append(main)
	var nav = main.find_child("Nav", true, false)
	var tabs: TabContainer = main.find_child("Tabs", true, false)
	assert_true(nav.at_home())
	var auto: AutoButton = main.find_children("*", "AutoButton", true, false)[0]
	assert_true(auto.visible, "AUTO shows over the skill slots")
	var home: HomePanel = main.find_children("*", "HomePanel", true, false)[0]
	home.open_skills.emit()
	assert_eq(tabs.current_tab, 3, "an empty slot opens Skills")
	assert_true(auto.is_visible_in_tree(), "and AUTO stays over the menu")
	main.toggle_expanded()
	assert_false(main._battle.visible)
	_buttons(nav, "Skills")[0].pressed.emit()
	assert_true(nav.at_home())
	assert_true(main._battle.visible, "closing a full-height menu brings the battle back")
	assert_eq(home.find_children("*", "LedgerPanel", true, false).size(), 0, "tasks live in the Ledger tab only")
	_teardown()


func test_home_slots() -> void:
	var s := _setup()
	var home: HomePanel = _panel("res://scripts/ui/home_panel.gd")
	home.size = Vector2(696, 540)
	var row := home.skill_row
	row.size = Vector2(680, 340)
	var c: Combat = _game.combat
	var saved := c.skills
	s.skill_slots = ["rend", "", "", "", "", ""]
	c.skills = [{"id": "rend", "level": 1, "cd": 0.0}]
	row._process(0.0)
	assert_eq(row.icon, 96.0, "crisp tiles at three pixels per art pixel")
	assert_eq(row.id_at(row.rect_of(0).get_center()), "rend")
	assert_eq(row.rect_of(3).position.x, row.rect_of(0).position.x, "two rows of three on a phone")
	assert_true(row.rect_of(5).end.y + SkillBar.NAME_H <= 340.0, "the names fit too")
	assert_eq(SkillBar.large_columns(1460.0), 6, "one row on a wide screen")
	assert_eq(SkillBar.rank_for_slot(3), 5, "a locked slot names the rank that opens it")
	var empties := [0]
	row.empty_slot_pressed.connect(func(): empties[0] += 1)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = row.rect_of(1).get_center()
	row._gui_input(tap)
	assert_eq(empties[0], 1, "an open empty slot asks for Skills")
	tap.position = row.rect_of(5).get_center() # locked at rank 5
	row._gui_input(tap)
	assert_eq(empties[0], 1, "a locked slot does nothing")
	var chosen := []
	row.slot_chosen.connect(func(i): chosen.append(i))
	row.choosing = true
	row._gui_input(tap)
	tap.position = row.rect_of(0).get_center()
	row._gui_input(tap)
	assert_eq(chosen, [0], "while choosing, a tap picks an open slot instead of casting")
	c.skills = saved
	_teardown()


## The icons over the battle: the lantern bottom left, AUTO bottom right, the buffs top right, clear of the rest at any size.
func test_the_floating_icons_keep_their_corners() -> void:
	var s := _setup()
	s.errand = 0
	s.rested_until = int(Time.get_unix_time_from_system()) + 3600
	Offline.gather(s, 3600.0)
	var journal: Journal = _game.journal
	_game.journal = Journal.new()
	_game.journal.add_fireside(DayKey.today(), {"mood": 4}, "")
	var view := BattleView.new()
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	view.favor_button.refresh()
	for at in [Vector2(720, 424), Vector2(720, 900), Vector2(1500, 900)]:
		view.size = at
		view._process(0.0)
		var lantern := view.favor_button.get_rect()
		var auto := view._auto.get_rect()
		var buffs := view.buffs.get_rect()
		assert_true(view.favor_button.visible and view.buffs.get_child(0).visible and view.spoils.visible)
		assert_true(lantern.position.x < 20.0 and lantern.end.y > at.y - 20.0, "bottom left")
		assert_true(auto.end.x > at.x - 20.0 and auto.end.y > at.y - 20.0, "bottom right")
		assert_true(buffs.end.x > at.x - 20.0 and buffs.position.y >= view._stage_bar.get_rect().end.y, "under the stage bar")
		assert_true(buffs.position.x > at.x * 0.75, "beside a boss's HP bar")
		assert_false(buffs.intersects(auto) or lantern.intersects(auto))
		var sack := view.spoils.get_rect()
		assert_true(absf(sack.get_center().x - at.x / 2.0) <= 1.0, "the sack in the middle")
		assert_true(sack.position.y >= view._stage_bar.get_rect().end.y and sack.end.y <= view._ground_y() - BattleView.HEADS, "in the open sky")
		assert_false(sack.intersects(auto) or sack.intersects(buffs) or sack.intersects(lantern))
		assert_eq(view.spoils.roomy, at.y > 424, "smaller with a menu open")
		assert_true(lantern.end.x < view._hero_x() - 24.0 * BattleView.PIXEL_SCALE * 0.5, "not on the knight")
	_game.journal = journal
	_teardown()


## The sack shows only while something waits, says when it's full, and one tap pays it all, once.
func test_the_sack_pays_with_one_tap() -> void:
	var s := _setup()
	var sack: SpoilsButton = _panel("res://scripts/battle/spoils_button.gd")
	var told := []
	sack.collected.connect(func(paid, _from, _sky, _roomy): told.append(paid))
	assert_false(sack.visible)
	Offline.gather(s, 3600.0)
	_game.changed.emit()
	assert_true(sack.visible and sack.arriving)
	sack.drop()
	assert_false(sack.disabled, "it can be caught as it falls")
	for i in 120:
		sack.step(1.0 / 60.0)
	assert_true(sack._words.visible and sack._hint.visible and sack._fall < 0.0, "landed")
	assert_eq(sack._words.text, "1h of loot")
	Offline.gather(s, 99 * 3600.0)
	_game.changed.emit()
	assert_true(sack.arriving, "more comes in the same way")
	assert_true(sack._words.text.ends_with("(full)"), sack._words.text)
	sack.drop()
	var gold := s.gold
	var waiting: float = s.spoils["gold"]
	sack.pressed.emit()
	sack.pressed.emit()
	assert_eq(s.gold, gold + waiting)
	assert_eq(told.size(), 1)
	assert_eq(told[0]["gold"], waiting)
	assert_false(sack.visible)
	_teardown()


## The Gold counter leaves out what's still flying to it.
func test_the_gold_counter_waits_for_the_coins() -> void:
	var s := _setup()
	s.gold = 500.0
	var chip: CurrencyChip = CurrencyChip.new("gold")
	Engine.get_main_loop().root.add_child(chip)
	_nodes.append(chip)
	chip.held = 200.0
	assert_eq(chip.amount.text, Stats.short(300.0))
	chip.held = 0.0
	assert_eq(chip.amount.text, Stats.short(500.0))
	_teardown()


## A boss fight and a Trial have the sky to themselves; the sack is back after them.
func test_the_sack_waits_out_a_fight() -> void:
	var s := _setup()
	Offline.gather(s, 3600.0)
	var combat: Combat = _game.combat
	_game.combat = Combat.new(Stats.compute(s))
	var view := BattleView.new()
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	view.size = Vector2(720, 700)
	view._process(0.0)
	assert_true(view.spoils.visible)
	for fight in ["boss_active", "trial_active"]:
		_game.combat.set(fight, true)
		view._sync_spoils(0.0)
		assert_false(view.spoils.visible, fight)
		_game.combat.set(fight, false)
		view._sync_spoils(0.0)
		assert_true(view.spoils.visible)
	_game.combat = combat
	_teardown()


## Alistair brings every sack, whatever the hour, with a menu open or not, and flying along or not; it's there to tap once let go. If a boss
## comes in the middle, nothing is lost and it still gets home, or back to the knight.
func test_alistair_brings_the_sack() -> void:
	_game = Engine.get_main_loop().root.get_node("Game")
	var journal: Journal = _game.journal
	_game.journal = Journal.new() # Last Light still waits at 8 PM
	for case in [[7, 700, false], [14, 700, false], [14, 424, false], [20, 700, false], [20, 424, false], [2, 700, false], [7, 700, true], [20, 700, true]]:
		var s := _setup()
		var combat: Combat = _game.combat
		_game.combat = Combat.new(Stats.compute(s))
		Vesper.clock = {"day": "2026-10-06", "hour": case[0]}
		s.alistair["met"] = true
		var view := BattleView.new()
		Engine.get_main_loop().root.add_child(view)
		_nodes.append(view)
		view.size = Vector2(720, case[1])
		var knight := Vector2(view._hero_x(), view._ground_y())
		var run := func(seconds):
			for i in int(seconds * 20.0):
				view.owl.step(0.05, knight, 720.0)
				view._sync_spoils(0.05)
				assert_false(view.owl.visible and view.courier.is_out(), "one owl at a time: %s" % [case])
		run.call(4.0)
		var along: bool = case[0] == 20
		assert_eq(view.owl.visible, along)
		Offline.gather(s, 8 * 3600.0)
		_game.changed.emit()
		run.call(0.2)
		assert_true(view.courier.is_out(), str(case))
		assert_eq(view.courier._state, "fetching" if along else "carrying")
		if case[2]:
			run.call(1.5)
			_game.combat.boss_active = true
			run.call(3.0)
			assert_true(not view.spoils.visible and not view.courier.is_out() and view.owl.visible == along)
			_game.combat.boss_active = false
			run.call(0.1)
			assert_true(view.spoils.visible and view.spoils._words.visible, "waiting after the fight")
		else:
			run.call(3.6)
			assert_eq(view.courier.says.speaking(), case[1] == 700, "a line only where there's room")
			run.call(5.0)
		assert_true(not view.courier.is_out() and view.owl.visible == along, "home, or beside him again: %s" % [case])
		assert_true(view.spoils.visible and not view.spoils.disabled and view.spoils._words.visible)
		_game.combat = combat
		_teardown()
	Vesper.clock = {}
	_game.journal = journal


## A menu opened while it speaks: the sack goes up to where the words are, so they make way.
func test_alistairs_words_make_way_for_the_sack() -> void:
	var s := _setup()
	var combat: Combat = _game.combat
	_game.combat = Combat.new(Stats.compute(s))
	Vesper.clock = {"day": "2026-10-06", "hour": 14}
	s.alistair["met"] = true
	Offline.gather(s, 7200.0)
	var view := BattleView.new()
	Engine.get_main_loop().root.add_child(view)
	_nodes.append(view)
	view.size = Vector2(720, 700)
	for i in 35:
		view._sync_spoils(0.1)
	assert_true(view.courier.says.visible)
	view.size = Vector2(720, 424)
	view._sync_spoils(0.1)
	assert_false(view.spoils.roomy or view.courier.says.visible)
	assert_true(view.spoils.visible and not view.spoils.disabled)
	Vesper.clock = {}
	_game.combat = combat
	_teardown()


## A damaged save may keep the Gold and lose the time: it can still be collected.
func test_a_sack_that_lost_its_time_still_shows() -> void:
	var s := _setup()
	s.spoils["gold"] = 500.0
	var sack: SpoilsButton = _panel("res://scripts/battle/spoils_button.gd")
	assert_true(sack.visible and sack.arriving)
	_teardown()


func test_auto_button_follows_and_sets_the_setting() -> void:
	var s := _setup()
	var b := AutoButton.new()
	Engine.get_main_loop().root.add_child(b)
	_nodes.append(b)
	b._process(0.0)
	assert_true(b.button_pressed, "on by default")
	b.button_pressed = false
	assert_false(s.settings["auto_skills"], "a tap turns AUTO off")
	s.settings["auto_skills"] = true
	b._process(0.0)
	assert_true(b.button_pressed, "it follows a change made elsewhere")
	_teardown()


func test_the_pages_show_what_they_spend() -> void:
	_setup()
	var expected := {"top_bar": ["gold", "ingots", "scrolls", "stars"], "training_panel": ["crystals", "hearts"], # each in one place
		"growth_panel": [], "gear_panel": [], "techniques_panel": [], "shop_panel": []}
	for page in expected:
		var p := _panel("res://scripts/ui/%s.gd" % page)
		var keys: Array = p.find_children("*", "CurrencyChip", true, false).map(func(c): return c.key)
		keys.sort()
		assert_eq(keys, expected[page], page)
	_teardown()


## All four counters fit beside the portrait, crest and menu on a phone, however much there is, and never widen the bar.
func test_the_counters_fit_the_top_bar() -> void:
	var s := _setup()
	var bar: TopBar = _panel("res://scripts/ui/top_bar.gd")
	bar.theme = UITheme.build()
	for amounts in [[5.0, 40], [44.4e3, 44400], [44.4e15, 444400]]:
		s.gold = amounts[0]
		for key in ["stars", "ingots", "scrolls"]:
			s.currencies[key] = amounts[1]
		_game.changed.emit()
		for width in [720.0, 1500.0]:
			bar.custom_minimum_size.x = width
			_settle(bar) # as wide as it has to be
			var need: float = bar._chips.get_combined_minimum_size().x
			assert_eq(bar.size.x, width, "the bar stays as wide as the screen")
			assert_true(need <= bar._strip.size.x, "%s: %d px of counters, room for %d" % [amounts, need, bar._strip.size.x])
	_teardown()


func test_boss_button_fits_inside_the_stage_bar() -> void:
	var s := _setup()
	var bar: StageBar = _panel("res://scripts/battle/stage_bar.gd")
	bar.theme = UITheme.build() # the game's real button plates and font
	var c := Combat.new(Stats.compute(s))
	for st in ["open", "asked", "fight"]: # Challenge, Coming…, the countdown
		if st == "asked":
			c.request_boss()
		if st == "fight":
			c.step(0.1, s, RandomNumberGenerator.new())
			assert_true(c.boss_active)
		bar.show_progress(s, c)
		var need: Vector2 = bar.boss_button.get_combined_minimum_size()
		assert_true(need.y <= StageBar.BOSS_SIZE.y, "boss button %d px tall, room for %d" % [need.y, StageBar.BOSS_SIZE.y])
		assert_true(need.x <= StageBar.BOSS_SIZE.x, "boss button %d px wide, room for %d" % [need.x, StageBar.BOSS_SIZE.x])
	_teardown()


func test_level_panel_spends_and_resets() -> void:
	var s := _setup()
	s.hero_level = 4
	var p := _panel("res://scripts/ui/level_panel.gd")
	p.refresh()
	var plus := _buttons(p, "+1")
	assert_eq(plus.size(), 3)
	plus[0].pressed.emit()
	assert_eq(s.attributes["might"], 1)
	_buttons(p, "Reset points")[0].pressed.emit()
	assert_eq(HeroLevel.points_spent(s), 0)
	_teardown()


## Lays a free-standing control out as a few frames would: sort its containers, let wrapping
## labels re-measure at their new width (drawing does that in the game), then fit its size.
func _settle(c: Control) -> void:
	for _frame in 3:
		for box in [c] + c.find_children("*", "Container", true, false):
			box.notification(Container.NOTIFICATION_SORT_CHILDREN)
		for l in c.find_children("*", "Label", true, false):
			l.update_minimum_size()
		c.reset_size()
