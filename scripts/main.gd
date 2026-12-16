extends Control
## Root of the app: currency bar, the battle on top, menu tabs on the bottom.
## (The usual layout for portrait idle games.)

const BATTLE_HEIGHT := 520.0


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
	tabs.tabs_position = TabContainer.POSITION_BOTTOM
	tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	layout.add_child(tabs)
	tabs.add_theme_font_size_override("font_size", 36) # Jacquard 12 is drawn on a 12 px grid: 36 keeps it crisp
	tabs.add_child(_padded("Today", TodayPanel.new()))
	tabs.add_child(_padded("Journal", JournalPanel.new()))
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

	Game.offline_reward.connect(_show_offline_reward)


## Wraps a tab's content in a margin so it doesn't touch the screen edges.
func _padded(tab_name: String, content: Control) -> Control:
	var m := MarginContainer.new()
	m.name = tab_name
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.add_child(content)
	return m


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
