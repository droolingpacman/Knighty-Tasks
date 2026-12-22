extends Control
## Root of the app: currency bar, the battle on top, the menu pages below it and the tab bar at the bottom.
## (The usual layout for portrait idle games.) The expand button in the battle's corner hands the
## battle's space to the menus; a slim strip then keeps the stage in view and brings the battle back.

## The battle's height on a 1280 px tall canvas; a taller screen gives it this share of the extra.
const BATTLE_HEIGHT := 502.0
const BATTLE_SHARE := 1.0 / 3.0
const CORNER_BUTTON := Vector2(68, 68)
const EXPAND_TOUCH := Vector2(84, 84) ## 48dp; only a small plate in its corner shows.
const EXPAND_PLATE := Vector2(44, 44)
const PAGE_MARGIN := 8

var _battle: BattleView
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
	_battle.clip_contents = true
	layout.add_child(_battle)
	_battle.add_child(_build_expand())
	layout.add_child(_build_strip())

	var tabs := TabContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	tabs.add_child(_padded("Shop", ShopPanel.new()))

	var nav := NavBar.new()
	nav.name = "Nav"
	layout.add_child(nav)
	nav.setup(tabs, ["today", "hero", "gear", "skills", "shop"], ["today", "hero", "gear", "skills_tab", "shop"])

	get_viewport().size_changed.connect(_fit_battle)
	_fit_battle()
	Game.offline_reward.connect(_show_offline_reward)
	# In the top bar, the hero's portrait opens Hero › Level and the rank crest Hero › Promotion.
	top.portrait_pressed.connect(func():
		nav._pick(1)
		hero.show_page(1))
	top.crest_pressed.connect(func():
		nav._pick(1)
		hero.show_page(2))


## The battle's height for the canvas: taller screens (ScreenFit) share their extra height
## between the battle and the menus.
static func battle_height(canvas_height: float) -> float:
	return roundf(BATTLE_HEIGHT + maxf(0.0, canvas_height - ScreenFit.BASE.y) * BATTLE_SHARE)


func _fit_battle() -> void:
	_battle.custom_minimum_size.y = battle_height(get_viewport_rect().size.y)


## The button in the battle's bottom-left corner that gives the menu its space: a small plate, so it
## hides little of the fight, inside a full-size touch area.
func _build_expand() -> Button:
	var b := Button.new()
	b.name = "Bigger menu"
	b.tooltip_text = "Bigger menu"
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.size = EXPAND_TOUCH
	b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	b.pressed.connect(func(): Sound.play("click"); set_expanded(true))
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BG, 0.8), UITheme.BORDER, 1, 6, 6))
	plate.size = EXPAND_PLATE
	b.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 6)
	var icon := TextureRect.new()
	icon.texture = UITheme.nav_icon("expand", 2)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	return b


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
		m.add_theme_constant_override("margin_" + side, PAGE_MARGIN)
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
