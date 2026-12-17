extends TestCase
## Smoke tests for the Skills, Techniques, Promotion and Summon screens: build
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
	assert_true(_buttons(p, "Fuse spares")[0].disabled, "nothing left to fuse")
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


func test_promotion_panel_requests_trial() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/promotion_panel.gd")
	p.refresh()
	var begin: Array = _buttons(p, "⚜ Begin Trial")
	assert_eq(begin.size(), 1)
	assert_false(begin[0].disabled, "stage requirement is met")
	begin[0].pressed.emit()
	assert_true(begin[0].disabled, "button locks while the rival comes")
	var events: Array[Dictionary] = _game.combat.step(0.1, s, RandomNumberGenerator.new())
	assert_true(_game.combat.trial_active, "next spawn is the rival")
	assert_true(events.any(func(e): return e["type"] == "trial_spawned"))
	_game.combat.trial_active = false
	_game.combat.enemies.clear()
	_teardown()


func test_summon_panel_skill_banner() -> void:
	var s := _setup()
	var p := _panel("res://scripts/ui/summon_panel.gd")
	p.refresh()
	var x10: Array = _buttons(p, "x10\n%d" % (10 * SkillBook.SUMMON_COST))
	assert_eq(x10.size(), 1)
	x10[0].pressed.emit()
	assert_eq(s.currencies["scrolls"], 400 - 10 * SkillBook.SUMMON_COST)
	assert_eq(s.summons["skill"]["pulls"], 10)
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
	# Bring a normal enemy and the rival on screen so hit/kill events have sprites.
	c.request_trial()
	c.step(0.05, s, rng)
	view._sync_enemies()
	var rival_id: int = c.enemies[0]["id"]
	view._on_events([
		{"type": "skill", "id": "rend"},
		{"type": "hit", "enemy": rival_id, "dmg": 10.0, "crit": false, "skill": true},
		{"type": "skill", "id": "battle_cry"},
		{"type": "skill", "id": "cleave"},
		{"type": "heal", "amount": 25.0},
		{"type": "hero_hit", "enemy": rival_id, "dmg": 5.0},
		{"type": "trial_spawned", "enemy": rival_id, "rank": 6},
		{"type": "kill", "enemy": rival_id, "gold": 0.0, "boss": false},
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
	])
	c.trial_active = false
	c.enemies.clear()
	_teardown()


func test_settings_dialog_changes_reminders() -> void:
	var s := _setup()
	var host := _panel("res://scripts/ui/sub_tabs.gd")
	var d: AcceptDialog = load("res://scripts/ui/settings_dialog.gd").open(host)
	var toggles := d.find_children("*", "CheckButton", true, false)
	var evening: Array = toggles.filter(func(t): return t.text == "Evening check-in")
	assert_eq(evening.size(), 1)
	assert_true(evening[0].button_pressed)
	evening[0].button_pressed = false
	assert_false(s.settings["remind_evening"])
	var hour: OptionButton = d.find_children("*", "OptionButton", true, false)[0]
	hour.select(Reminders.HOURS.find(22))
	hour.item_selected.emit(hour.selected)
	assert_eq(s.settings["remind_hour"], 22)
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
	assert_eq(_buttons(d, "● " + Biomes.zone(80)).size(), 1, "(current stage marked)")
	banners[0].pressed.emit()
	var third := _buttons(d, "✔ III")
	assert_true(third.size() >= 1, "(cleared stages of the first land)")
	third[0].pressed.emit()
	assert_eq(s.stage, 2, "(moved to 1-3)")
	assert_eq(s.best_stage, 80)
	assert_true(d.is_queued_for_deletion(), "(the map closes)")
	_teardown()


func test_stage_bar_boss_button() -> void:
	var s := _setup()
	s.stage = 3
	s.kills = 4
	var bar: StageBar = _panel("res://scripts/battle/stage_bar.gd")
	var c := Combat.new(Stats.compute(s))
	bar.show_progress(s.stage, s.kills, c, s)
	assert_eq(bar.boss_button.text, "⚔ 4/10")
	assert_true(bar.boss_button.disabled, "(not before the kills are done)")
	s.kills = Balance.KILLS_PER_STAGE
	bar.show_progress(s.stage, s.kills, c, s)
	assert_eq(bar.boss_button.text, "⚔ Challenge")
	assert_false(bar.boss_button.disabled)
	bar.boss_button.pressed.connect(func(): c.request_boss())
	bar.boss_button.pressed.emit()
	bar.show_progress(s.stage, s.kills, c, s)
	assert_eq(bar.boss_button.text, "⚔ Coming…")
	assert_true(bar.boss_button.disabled)
	c.step(0.1, s, RandomNumberGenerator.new())
	bar.show_progress(s.stage, s.kills, c, s)
	assert_true(c.boss_active)
	assert_true(bar.boss_button.text.begins_with("BOSS"), bar.boss_button.text)
	_teardown()
