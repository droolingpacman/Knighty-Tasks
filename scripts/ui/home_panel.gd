class_name HomePanel
extends VBoxContainer
## The home pane: what shows under the battle when no tab is open (tapping the open tab's
## button again comes back here). The six skill slots to tap and cast, and under them the
## day's chest progress with the next few tasks (a compact TodayPanel). The AUTO switch sits
## just above, in the battle's corner (AutoButton).

signal open_skills ## An empty skill slot was tapped.
signal open_today ## "All tasks" was tapped.

var skill_row: SkillBar
var today: TodayPanel


func _ready() -> void:
	name = "Home"
	add_theme_constant_override("separation", 14)
	var top := Control.new()
	top.custom_minimum_size.y = 2 # with the separation, the space above the skills
	add_child(top)

	skill_row = SkillBar.new()
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_row.empty_slot_pressed.connect(open_skills.emit)
	add_child(skill_row)

	today = TodayPanel.new(true)
	today.size_flags_vertical = Control.SIZE_EXPAND_FILL
	today.show_all_pressed.connect(open_today.emit)
	add_child(today)
