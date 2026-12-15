extends Control
## Root of the app: the battle view on top, menu tabs on the bottom.
## (The usual layout for portrait idle games.)

const BG_COLOR := Color("14161a")
const PANEL_COLOR := Color("1d2026")
const TEXT_COLOR := Color("d8d4c8")
const ACCENT_COLOR := Color("8e1b1b")

const BATTLE_HEIGHT := 520.0


func _ready() -> void:
	var background := ColorRect.new()
	background.color = BG_COLOR
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)

	var battle := BattleView.new()
	battle.custom_minimum_size = Vector2(0, BATTLE_HEIGHT)
	layout.add_child(battle)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tabs_position = TabContainer.POSITION_BOTTOM
	tabs.add_theme_font_size_override("font_size", 30)
	tabs.add_theme_color_override("font_selected_color", TEXT_COLOR)
	tabs.add_theme_color_override("font_unselected_color", TEXT_COLOR.darkened(0.4))
	layout.add_child(tabs)

	tabs.add_child(_placeholder_tab("Today", "Your daily checklist will live here.\n\n(Milestone 1)"))
	tabs.add_child(_placeholder_tab("Journal", "A calendar of everything you've done.\n\n(Milestone 1)"))
	tabs.add_child(_placeholder_tab("Hero", "Upgrades, gear and skills.\n\n(Milestone 3+)"))


func _placeholder_tab(tab_name: String, message: String) -> Control:
	var panel := PanelContainer.new()
	panel.name = tab_name
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = ACCENT_COLOR
	style.border_width_top = 4
	panel.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	panel.add_child(label)
	return panel
