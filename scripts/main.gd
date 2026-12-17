extends Control
## Root of the app: currency bar, the battle on top, the menu pages below it and the tab bar at the bottom.
## (The usual layout for portrait idle games.)

const BATTLE_HEIGHT := 460.0


func _ready() -> void:
	theme = UITheme.build()

	var background := ColorRect.new()
	background.color = UITheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)

	layout.add_child(TopBar.new())

	var battle := BattleView.new()
	battle.custom_minimum_size = Vector2(0, BATTLE_HEIGHT)
	battle.clip_contents = true
	layout.add_child(battle)

	var tabs := TabContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)
	tabs.add_child(_padded("Today", TodayPanel.new()))
	var hero := SubTabs.new()
	hero.add_page("Growth", GrowthPanel.new())
	hero.add_page("Promotion", PromotionPanel.new())
	hero.add_page("Look", LookPanel.new())
	tabs.add_child(_padded("Hero", hero))
	tabs.add_child(_padded("Gear", GearPanel.new()))
	var skills := SubTabs.new()
	skills.add_page("Skills", SkillsPanel.new())
	skills.add_page("Techniques", TechniquesPanel.new())
	tabs.add_child(_padded("Skills", skills))
	tabs.add_child(_padded("Summon", SummonPanel.new()))

	var nav := NavBar.new()
	nav.name = "Nav"
	layout.add_child(nav)
	nav.setup(tabs, ["today", "hero", "gear", "skills", "summon"])

	Game.offline_reward.connect(_show_offline_reward)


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


func _show_offline_reward(gold: float, seconds: float) -> void:
	var d := AcceptDialog.new()
	var h := int(seconds) / 3600
	var m := (int(seconds) % 3600) / 60
	UITheme.frame_dialog(d, "Welcome back",
		"Your knight fought on while you were away (%dh %dm).\n\n+%s Gold" % [h, m, Stats.short(gold)])
	d.ok_button_text = "Collect"
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()
