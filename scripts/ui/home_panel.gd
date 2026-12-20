class_name HomePanel
extends VBoxContainer
## The home pane: what the bottom half shows when no tab is open (tapping the open tab's
## button again comes back here). The six skill slots as large tiles to tap and cast, the
## AUTO switch (settings "auto_skills": off, skills cast only when tapped), and under them
## the day's chest progress with the next few tasks (a compact TodayPanel).

signal open_skills ## An empty skill slot was tapped.
signal open_today ## "Show all tasks" was tapped.

var auto_switch: CheckButton
var skill_row: SkillBar
var today: TodayPanel


func _ready() -> void:
	name = "Home"
	add_theme_constant_override("separation", 6)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	add_child(head)
	head.add_child(UITheme.title("Skills", 26))
	var hint := UITheme.label("tap to cast", 22, UITheme.DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(hint)
	auto_switch = CheckButton.new()
	auto_switch.name = "Auto"
	auto_switch.text = "AUTO"
	auto_switch.focus_mode = Control.FOCUS_NONE
	auto_switch.add_theme_font_size_override("font_size", 22)
	auto_switch.button_pressed = bool(Game.state.settings.get("auto_skills", true))
	auto_switch.toggled.connect(set_auto)
	head.add_child(auto_switch)

	skill_row = SkillBar.new(true)
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_row.empty_slot_pressed.connect(open_skills.emit)
	add_child(skill_row)

	today = TodayPanel.new(true)
	today.size_flags_vertical = Control.SIZE_EXPAND_FILL
	today.show_all_pressed.connect(open_today.emit)
	add_child(today)


## The AUTO switch: off, skills wait for a tap. Saved with the game.
func set_auto(on: bool) -> void:
	Game.state.settings["auto_skills"] = on
	if auto_switch.button_pressed != on:
		auto_switch.set_pressed_no_signal(on)
	Sound.play("click")
