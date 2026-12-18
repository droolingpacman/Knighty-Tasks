class_name LevelBadge
extends PanelContainer
## The hero level over the battle: "Lv 42" and a thin EXP bar toward the next level.
## Tapping it opens Hero › Level (the main screen connects `pressed`).

signal pressed

const WIDTH := 236.0
const BAR := Vector2(132, 14)

var _label: Label
var _bar: ProgressBar
var _level := -1


func _init() -> void:
	add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.03, 0.05, 0.66), UITheme.BORDER, 2, 6, 6))
	custom_minimum_size = Vector2(WIDTH, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_label = UITheme.outlined_label("Lv 1", 22, UITheme.EXP.lightened(0.35))
	_label.custom_minimum_size = Vector2(WIDTH - BAR.x - 30, 0)
	row.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.EXP))
	row.add_child(_bar)
	tooltip_text = "Hero level: kills and tasks give EXP"


## Called every frame by the battle view.
func show_level(state: PlayerState) -> void:
	if state.hero_level != _level:
		_level = state.hero_level
		_label.text = "Lv %d" % _level
	_bar.value = HeroLevel.progress(state)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Sound.play("click")
		pressed.emit()
		accept_event()
