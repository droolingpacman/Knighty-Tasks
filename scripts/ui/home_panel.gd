class_name HomePanel
extends VBoxContainer
## The home pane: what shows under the battle when no tab is open (tapping the open tab's
## button again comes back here). The six skill slots, large, to tap and cast. The AUTO
## switch sits just above, in the battle's corner (AutoButton).

signal open_skills ## An empty skill slot was tapped.

const EDGE := 24.0 ## The riveted band along the top.

var skill_row: SkillBar


func _ready() -> void:
	name = "Home"
	add_theme_constant_override("separation", 10)
	var edge := Panel.new()
	edge.custom_minimum_size.y = EDGE
	edge.add_theme_stylebox_override("panel", PageHeader.band())
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)

	skill_row = SkillBar.new(true)
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skill_row.empty_slot_pressed.connect(open_skills.emit)
	add_child(skill_row)
