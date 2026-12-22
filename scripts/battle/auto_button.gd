class_name AutoButton
extends Button
## The AUTO switch in the battle's bottom right corner, over the home pane's skill slots
## (settings "auto_skills"). On: gold, its gear turning. Off: grey and still, and skills cast
## only when tapped. BattleView shows it wherever the skill slots show.

const SIZE := Vector2(92, 84)
const GEAR := 32.0
const STEP := 0.12 ## Seconds per eighth-turn step, so the pixel gear ticks instead of smearing.

var _gear := TextureRect.new()
var _time := 0.0


func _init() -> void:
	name = "Auto"
	text = "AUTO"
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Skills cast on their own"
	size = SIZE
	custom_minimum_size = SIZE
	theme_type_variation = "OverlayButton"
	_gear.texture = UITheme.nav_icon("settings", 2)
	_gear.size = Vector2(GEAR, GEAR)
	_gear.pivot_offset = _gear.size / 2.0
	_gear.position = Vector2((SIZE.x - GEAR) / 2.0, 10)
	_gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gear)
	toggled.connect(func(on: bool):
		Game.state.settings["auto_skills"] = on
		Sound.play("click"))


func _process(delta: float) -> void:
	var on := bool(Game.state.settings.get("auto_skills", true))
	if on != button_pressed:
		set_pressed_no_signal(on) # changed elsewhere, or another save was loaded
	_gear.modulate = UITheme.GOLD.lightened(0.3) if on else Color(0.6, 0.6, 0.6)
	if on:
		_time += delta
		_gear.rotation = floorf(_time / STEP) * PI / 16.0
