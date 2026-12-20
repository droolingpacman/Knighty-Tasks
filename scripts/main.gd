extends Control
## Root of the app: currency bar, the battle on top, the menu pages below it and the tab bar at the bottom.
## (The usual layout for portrait idle games.) The menus and the tab bar take the bottom half of the
## screen and the battle the rest. With no tab open the bottom half is the home pane (HomePanel: the
## skills to tap, and today's next tasks); tapping the open tab's button again comes back to it. The
## expand button in the battle's corner hands the battle's space to the menus; a slim strip then keeps
## the stage in view and brings the battle back.

const BATTLE_HEIGHT := BattleView.SCENE_HEIGHT ## The least the battle gets.
const MENU_SHARE := 0.5 ## Of the canvas height: the menus with the tab bar.
const CORNER_BUTTON := Vector2(68, 68)
const HOME := 5 ## The home pane's page in Tabs: last, so the tabs keep their numbers.

var _battle: BattleView
var _tabs: TabContainer
var _nav: NavBar
var _offline_dialog: AcceptDialog ## The Welcome back screen while it's open.
var _offline_shown: Array[float] = [0.0, 0.0, 0.0] ## Gold, EXP and seconds it shows.
var _strip: PanelContainer
var _strip_stage: Label


func _ready() -> void:
	ScreenFit.install(get_window())
	theme = UITheme.build()
	TouchScroll.install(get_tree())

	var background := ColorRect.new()
	background.color = UITheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)

	var top := TopBar.new()
	layout.add_child(top)

	_battle = BattleView.new()
	_battle.custom_minimum_size = Vector2(0, BATTLE_HEIGHT)
	_battle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle.clip_contents = true
	layout.add_child(_battle)
	var expand := UITheme.icon_button("expand", "Bigger menu", CORNER_BUTTON, set_expanded.bind(true))
	_battle.add_child(expand)
	expand.size = CORNER_BUTTON
	expand.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 10)
	layout.add_child(_build_strip())

	var tabs := TabContainer.new()
	_tabs = tabs
	tabs.name = "Tabs"
	layout.add_child(tabs)
	tabs.add_child(_padded("Today", TodayPanel.new()))
	var hero := SubTabs.new()
	hero.add_page("Growth", GrowthPanel.new(), "growth")
	hero.add_page("Level", LevelPanel.new(), "level")
	hero.add_page("Promotion", PromotionPanel.new(), "promotion")
	hero.add_page("Look", LookPanel.new())
	tabs.add_child(_padded("Hero", hero))
	tabs.add_child(_padded("Gear", GearPanel.new()))
	var skills := SubTabs.new()
	skills.add_page("Skills", SkillsPanel.new(), "skills")
	skills.add_page("Techniques", TechniquesPanel.new(), "techniques")
	tabs.add_child(_padded("Skills", skills))
	tabs.add_child(_padded("Summon", SummonPanel.new()))
	var home := HomePanel.new()
	tabs.add_child(_padded("Home", home))
	tabs.current_tab = HOME

	var nav := NavBar.new()
	_nav = nav
	nav.name = "Nav"
	layout.add_child(nav)
	nav.setup(tabs, ["today", "hero", "gear", "skills", "summon"], ["today", "hero", "gear", "skills_tab", "summon"], HOME)
	tabs.tab_changed.connect(func(_i): _sync_skill_bar())
	_sync_skill_bar()
	home.open_today.connect(nav.open.bind(0))
	home.open_skills.connect(func():
		nav.open(3)
		skills.show_page(0))

	get_viewport().size_changed.connect(_fit_menus)
	_fit_menus()
	Game.offline_reward.connect(_show_offline_reward)
	# The hero's portrait in the top bar opens Hero › Level.
	top.portrait_pressed.connect(func():
		nav.open(1)
		hero.show_page(1))


## The menu pages' height for the canvas: with the tab bar, half of it. The battle gets the rest.
static func menu_height(canvas_height: float) -> float:
	return roundf(canvas_height * MENU_SHARE) - NavBar.HEIGHT


func _fit_menus() -> void:
	_tabs.custom_minimum_size.y = menu_height(get_viewport_rect().size.y)


## The battle's own small skill row shows only while a menu is open: on the home pane the large
## slots are there instead.
func _sync_skill_bar() -> void:
	_battle.show_skill_bar(not _nav.at_home())


## The slim bar shown in the battle's place while the menu is expanded.
func _build_strip() -> Control:
	_strip = PanelContainer.new()
	_strip.name = "BattleStrip"
	_strip.visible = false
	_strip.add_theme_stylebox_override("panel", UITheme.piece("topbar", 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_strip.add_child(row)
	_strip_stage = UITheme.outlined_label("", 24)
	_strip_stage.add_theme_constant_override("outline_size", 6)
	_strip_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip_stage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_strip_stage)
	row.add_child(UITheme.icon_button("collapse", "Show battle", CORNER_BUTTON, set_expanded.bind(false)))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_refresh_strip)
	_strip.add_child(timer)
	return _strip


## true: the menus take the battle's space (the fight carries on unseen).
func set_expanded(on: bool) -> void:
	_battle.visible = not on
	_strip.visible = on
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL if on else Control.SIZE_FILL
	_refresh_strip()


func _refresh_strip() -> void:
	if _strip.visible:
		_strip_stage.text = "Stage %s  ·  the fight goes on" % Balance.stage_name(Game.state.stage)


## Wraps a tab's content in a margin so it doesn't touch the screen edges, and in a
## scroll so a page taller than a short screen scrolls instead of pushing the tab bar
## off the bottom. Pages that fit fill the space and keep their own inner lists.
func _padded(tab_name: String, content: Control) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.add_child(content)
	scroll.add_child(m)
	return scroll


## The Welcome back screen. Earnings paid while it's still open (away again before tapping Collect)
## are added to the one on screen rather than stacking a second.
func _show_offline_reward(gold: float, exp_gain: float, seconds: float) -> void:
	if is_instance_valid(_offline_dialog):
		_offline_dialog.queue_free()
	else:
		_offline_shown = [0.0, 0.0, 0.0]
	_offline_shown = [_offline_shown[0] + gold, _offline_shown[1] + exp_gain, _offline_shown[2] + seconds]
	var d := AcceptDialog.new()
	_offline_dialog = d
	var h := int(_offline_shown[2]) / 3600
	var m := (int(_offline_shown[2]) % 3600) / 60
	UITheme.frame_dialog(d, "Welcome back",
		"Your knight fought on while you were away (%dh %dm).\n\n+%s Gold\n+%s EXP" % [h, m,
		Stats.short(_offline_shown[0]), Stats.short(_offline_shown[1])])
	d.ok_button_text = "Collect"
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()
