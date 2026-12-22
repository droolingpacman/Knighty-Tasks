extends Control
## Root of the app: currency bar, the battle on top, the menu pages below it and the tab bar at the bottom.
## (The usual layout for portrait idle games.) With no tab open, the lower part is the home pane
## (HomePanel: the skill slots to tap) and the battle has more than half the
## screen; opening a tab slides the menu up a little past half, for the room a page needs. Tapping
## the open tab's button again comes back home. The expand button in a page's header hands the whole
## battle to the menu; a slim strip then keeps the stage in view, and the same
## button brings the battle back.

const BATTLE_HEIGHT := 440.0 ## The least the battle gets.
const MENU_SHARE := 0.57 ## Of the canvas height: an open menu with the tab bar.
const HOME_SHARE := 0.38 ## The same for the home pane.
const SLIDE := 0.16 ## Seconds the menu takes to slide between the two.
## The top bar's counters on each page (in Tabs order): what the page spends. Today shows them all,
## as tasks pay every kind.
const PAGE_COUNTERS := [["gold", "stars", "ingots", "scrolls", "hearts", "crystals"],
	["gold", "hearts", "crystals"], ["gold", "stars", "ingots"], ["gold", "scrolls"],
	["gold", "stars", "scrolls"], ["gold", "stars", "scrolls"]]
const HOME := 5 ## The home pane's page in Tabs: last, so the tabs keep their numbers.

var _battle: BattleView
var _tabs: TabContainer
var _nav: NavBar
var _slide: Tween
var _top: TopBar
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
	add_to_group("menu_host") # PageHeader's expand button calls toggle_expanded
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
	tabs.tab_changed.connect(func(_i): _on_page())
	_top = top
	_on_page()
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


## The lower part's height for the canvas, without the tab bar. The battle gets the rest.
static func menu_height(canvas_height: float, home := false) -> float:
	return roundf(canvas_height * (HOME_SHARE if home else MENU_SHARE)) - NavBar.HEIGHT


func _fit_menus() -> void:
	if _slide:
		_slide.kill()
	_tabs.custom_minimum_size.y = menu_height(get_viewport_rect().size.y, _nav.at_home())


## A tab opened or closed: the menu slides to its height, the top bar shows what the page spends,
## and AUTO shows with the home pane's skill slots.
func _on_page() -> void:
	_battle.show_auto(_nav.at_home())
	_top.show_counters(PAGE_COUNTERS[_tabs.current_tab])
	if _nav.at_home() and _strip.visible:
		set_expanded(false)
	if _slide:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_tabs, "custom_minimum_size:y", menu_height(get_viewport_rect().size.y, _nav.at_home()),
		SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The slim bar shown in the battle's place while the menu is expanded.
func _build_strip() -> Control:
	_strip = PanelContainer.new()
	_strip.name = "BattleStrip"
	_strip.visible = false
	_strip.add_theme_stylebox_override("panel", UITheme.piece("topbar", 8))
	_strip_stage = UITheme.label("", 22, UITheme.DIM)
	_strip_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip.add_child(_strip_stage)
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
	get_tree().call_group("page_headers", "show_expanded", on)
	_refresh_strip()


func toggle_expanded() -> void:
	set_expanded(_battle.visible)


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
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, int(UITheme.PAGE_SIDE))
	m.add_theme_constant_override("margin_bottom", 12) # no top margin: the page's header strip starts there
	m.add_child(content)
	scroll.add_child(m)
	return scroll


## The Welcome back screen. Earnings paid while it's still open (away again before tapping Collect)
## are added to the one on screen rather than stacking a second.
func _show_offline_reward(gold: float, exp_gain: float, seconds: float) -> void:
	if is_instance_valid(_offline_dialog):
		_offline_dialog.hide() # or it still counts as the open exclusive pop-up when the new one shows
		_offline_dialog.queue_free()
	else:
		_offline_shown = [0.0, 0.0, 0.0]
	_offline_shown = [_offline_shown[0] + gold, _offline_shown[1] + exp_gain, _offline_shown[2] + seconds]
	var d := AcceptDialog.new()
	_offline_dialog = d
	var h := int(_offline_shown[2]) / 3600
	var m := (int(_offline_shown[2]) % 3600) / 60
	d.ok_button_text = "Collect"
	var box := UITheme.frame_dialog(d, "Welcome back",
		"While you were away, your knight fought on for %dh %dm." % [h, m])
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", UITheme.row(18, UITheme.GOLD, 0.07))
	box.add_child(slab)
	var loot := HBoxContainer.new()
	loot.alignment = BoxContainer.ALIGNMENT_CENTER
	loot.add_theme_constant_override("separation", 48)
	slab.add_child(loot)
	for entry in [["coin", "+%s Gold" % Stats.short(_offline_shown[0]), UITheme.GOLD],
			["exp", "+%s EXP" % Stats.short(_offline_shown[1]), UITheme.EXP]]:
		var part := HBoxContainer.new()
		part.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/sprites/icons/%s.png" % entry[0])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(36, 36)
		part.add_child(icon)
		part.add_child(UITheme.label(entry[1], 28, entry[2]))
		loot.add_child(part)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()
