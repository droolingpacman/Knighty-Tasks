extends Control
## Root of the app: currency bar, the battle on top, the menu pages below it and the tab bar at the bottom.
## (The usual layout for portrait idle games.) With no tab open, the lower part is the home pane
## (HomePanel: the skill slots to tap) and the battle has more than half the
## screen; opening a tab slides the menu up a little past half, for the room a page needs. Tapping
## the open tab's button again comes back home. The expand button in a page's header hands the whole
## battle to the menu; a slim strip then keeps the stage in view, and the same
## button brings the battle back. The camp takes that space too, and so does
## the Shop inside it.

const BATTLE_HEIGHT := 440.0 ## The least the battle gets.
const MENU_SHARE := 0.57 ## Of the canvas height: an open menu with the tab bar.
const HOME_SHARE := 0.38 ## The same for the home pane.
const FADE := 0.35 ## Seconds the camp or its shop takes to come out of the dark.
const SLIDE := 0.16 ## Seconds the menu takes to slide between the two.
const CAMP := 4 ## Pages in Tabs: the last of the tabs...
const HOME := 5 ## ...the home pane...
const SHOP := 6 ## ...and the Shop, inside the camp. These two have no button, so the tabs keep their numbers.

var _battle: BattleView
var _tabs: TabContainer
var _nav: NavBar
var _shop: ShopPanel
var _camp: CampScreen
var _expanded := false ## The menus have the battle's space.
var _curtain := ColorRect.new() ## The dark the camp and its shop fade in from.
var _lift: Tween
var _page := HOME ## The page last on show.
var _slide: Tween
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
	add_to_group("menu_host") # PageHeader's expand button calls toggle_expanded, Begin Trial go_home
	layout.add_child(_build_strip())

	var tabs := TabContainer.new()
	_tabs = tabs
	tabs.name = "Tabs"
	layout.add_child(tabs)
	tabs.add_child(_padded("Ledger", LedgerPanel.new()))
	var hero := SubTabs.new()
	hero.add_page("Growth", GrowthPanel.new(), "growth")
	hero.add_page("Level", LevelPanel.new(), "level")
	hero.add_page("Promotion", PromotionPanel.new(), "promotion")
	hero.add_page("Look", LookPanel.new())
	tabs.add_child(_padded("Self", hero))
	tabs.add_child(_padded("Gear", GearPanel.new()))
	var skills := SubTabs.new()
	skills.add_page("Skills", SkillsPanel.new(), "skills")
	skills.add_page("Techniques", TechniquesPanel.new(), "techniques")
	tabs.add_child(_padded("Skills", skills))
	_camp = CampScreen.new()
	tabs.add_child(_camp)
	var home := HomePanel.new()
	tabs.add_child(_padded("Home", home))
	_shop = ShopPanel.new()
	tabs.add_child(_padded("Shop", _shop))
	tabs.current_tab = HOME

	var nav := NavBar.new()
	_nav = nav
	nav.name = "Nav"
	layout.add_child(nav)
	nav.setup(tabs, ["ledger", "self", "gear", "skills", "camp"], ["ledger", "self", "gear", "skills_tab", "shop"], HOME, {SHOP: CAMP})
	tabs.tab_changed.connect(func(_i): _on_page())
	_on_page()
	home.open_skills.connect(func():
		nav.open(3)
		skills.show_page(0))

	_camp.shop_entered.connect(nav.open.bind(SHOP))
	_shop.left.connect(nav.open.bind(CAMP))
	_battle.owl.pressed.connect(func():
		nav.open(CAMP) # he arrives (_on_page)
		_camp.ask_when_seated())

	_curtain.color = Color.BLACK
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	add_child(Guide.new(self, _battle, top, nav)) # over everything else

	get_viewport().size_changed.connect(_fit_menus)
	_fit_menus()
	Game.offline_reward.connect(_show_offline_reward)
	# In the top bar, the hero's portrait opens Self › Level and the rank crest Self › Promotion.
	top.portrait_pressed.connect(func():
		nav.open(1)
		hero.show_page(1))
	top.crest_pressed.connect(func():
		nav.open(1)
		hero.show_page(2))
	get_tree().quit_on_go_back = false # set here, not in project.godot, so an update pack brings it
	get_tree().root.go_back_requested.connect(_on_back)
	Boot.healthy = Game.state != null and Game.journal != null and Game.combat != null # last: everything above worked


## Android's back button or edge swipe. (With the on-screen keyboard up, Android closes that instead and never asks.)
func _on_back() -> void:
	if not go_back():
		Game.notification(NOTIFICATION_WM_CLOSE_REQUEST) # saves, as any other way out does
		get_tree().quit()


## One step back, closing whatever is on top. false: only the battle is left.
func go_back() -> bool:
	var popups := get_viewport().get_embedded_subwindows()
	if not popups.is_empty():
		var top: Window = popups.back()
		top.notification(NOTIFICATION_WM_CLOSE_REQUEST) # as if declined
		top.hide() # at once: it would wait for the frame's end, and a second press could find it still open
	elif _camp.is_visible_in_tree() and _camp.talk.is_talking():
		_camp.talk.step_back()
	elif _tabs.current_tab == SHOP:
		if not _shop.close_results():
			_nav.open(CAMP)
	elif not _nav.at_home():
		_nav.open(HOME)
	else:
		return false
	return true


## Closes every pop-up and the menu, for a fight worth the whole view.
func go_home() -> void:
	while go_back():
		pass


## The next thing to tap on a way (VesperFavors.way): the tab (for the Shop, then its door in the
## camp), then its sub-page, then the thing itself.
## null while it can't be seen.
func guide_step(way: Dictionary) -> Control:
	if way["page"] == "Battle":
		return _battle.challenge_button() if _battle.visible else null
	var page: Node = _tabs.get_node(way["page"])
	if way["page"] == "Shop" and _tabs.current_tab != SHOP:
		return _camp.door if _tabs.current_tab == CAMP else _nav.find_child("Camp", true, false)
	if _tabs.get_current_tab_control() != page:
		return _nav.find_child(way["page"], true, false)
	var content: Control = page.get_child(0).get_child(0) # inside _padded's scroll and margin
	return content.guide_target(way["sub"], way["what"]) if way["sub"] >= 0 else content.guide_target(way["what"])


func shopkeeper() -> Shopkeeper:
	return _shop.keeper


## The lower part's height for the canvas, without the tab bar. The battle gets the rest.
static func menu_height(canvas_height: float, home := false) -> float:
	return roundf(canvas_height * (HOME_SHARE if home else MENU_SHARE)) - NavBar.HEIGHT


func _fit_menus() -> void:
	if _slide:
		_slide.kill()
	_tabs.custom_minimum_size.y = menu_height(get_viewport_rect().size.y, _nav.at_home())


## A tab opened or closed: the menu slides to its height, and AUTO shows with the home pane's skill slots.
func _on_page() -> void:
	_battle.show_auto(_nav.at_home())
	var from := _page
	_page = _tabs.current_tab
	if _nav.at_home():
		_expanded = false
	_share_space()
	Sound.at_camp = _in_camp()
	if _page == CAMP and from != SHOP and from != CAMP: # from the shop he's still by the fire
		_camp.arrive()
	if _slide:
		_slide.kill()
	if _in_camp() and from != _page:
		_raise_curtain()
	elif not _in_camp():
		if _lift:
			_lift.kill()
		_curtain.modulate.a = 0.0
	if _in_camp() or from in [CAMP, SHOP]: # the whole screen changes at once, not by a slide
		_fit_menus()
		return
	_slide = create_tween()
	_slide.tween_property(_tabs, "custom_minimum_size:y", menu_height(get_viewport_rect().size.y, _nav.at_home()),
		SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The camp and the shop in it have the whole screen between the bars.
func _in_camp() -> bool:
	return _tabs.current_tab in [CAMP, SHOP]


func _raise_curtain() -> void:
	if _lift:
		_lift.kill()
	_curtain.modulate.a = 1.0
	_lift = create_tween()
	_lift.tween_callback(func(): # once the page has its size
		_curtain.position = _tabs.global_position
		_curtain.size = _tabs.size)
	_lift.tween_property(_curtain, "modulate:a", 0.0, FADE)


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
	_expanded = on
	_share_space()


func toggle_expanded() -> void:
	set_expanded(not _expanded)


## Gives the battle's space to the menu or the camp, or back. The camp and its shop need no strip to tell of the fight.
func _share_space() -> void:
	var camp := _in_camp()
	_battle.visible = not _expanded and not camp
	_strip.visible = _expanded and not camp
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL if _expanded or camp else Control.SIZE_FILL
	get_tree().call_group("page_headers", "show_expanded", _expanded)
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
