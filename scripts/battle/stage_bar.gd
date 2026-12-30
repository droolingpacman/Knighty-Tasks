class_name StageBar
extends Button
## The plate at the top middle of the battle: the stage number over where the knight
## is ("Rotwood Hollow III"), the lap's progress under it, and the boss button. Tapping
## the bar opens the region map.
##
## The progress is a notch for each wave of the lap, filled once it's cleared, and the lap's chest at the end.
## The boss button (crossed swords) reads "Challenge" whenever the boss can be
## called, "Coming…" once asked for, then the fight's countdown.

const HEIGHT := 86.0
const WIDTH := 500.0
const BOSS_SIZE := Vector2(160, 42)
const CHEST := preload("res://assets/sprites/icons/lap_chest.png") ## tools/art/chest.py: closed, open.
const CHEST_SIZE := Vector2(30, 24)
const NOTCH := Vector2(23, 8)
const NOTCH_GAP := 4.0
const NOTCHES_AT := Vector2(16, 68)
const EMPTY := Color("2c2a30")
const LIGHT_UP := 0.4 ## Seconds a notch flashes as it fills.

var boss_button: Button ## Taps request the boss; the battle view connects it.
var filled := 0 ## Waves shown as cleared.

var _place: Label
var _land: Label
var _map: Label
var _progress := Control.new()
var _chest_open := false
var _flash := 0.0 ## 1 just after a notch filled, fading to 0.


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	var plate := UITheme.overlay()
	var lit := UITheme.overlay(12, true)
	add_theme_stylebox_override("normal", plate)
	add_theme_stylebox_override("hover", lit)
	add_theme_stylebox_override("pressed", lit)
	add_theme_stylebox_override("hover_pressed", lit)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pressed.connect(func(): Sound.play("click"))

	_place = UITheme.outlined_label("", 24, Color("f4ecd8"))
	_place.position = Vector2(14, 32)
	_map = UITheme.outlined_label("▾", 20, UITheme.GOLD)
	_land = UITheme.outlined_label("", 22, UITheme.DIM.lightened(0.25))
	_land.position = Vector2(14, 4)
	_progress.draw.connect(_draw_progress)
	for c in [_progress, _place, _map, _land]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)

	# Slimmer still than other slim buttons, and a small icon, so it sits lightly in the bar.
	boss_button = UITheme.slim_accent("", "power", 1, 2)
	boss_button.size = Vector2(BOSS_SIZE.x, HEIGHT) # takes taps over the bar's full height; the plate is drawn BOSS_SIZE tall
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBoxTexture = boss_button.get_theme_stylebox(state)
		sb.expand_margin_top = (BOSS_SIZE.y - HEIGHT) / 2.0
		sb.expand_margin_bottom = (BOSS_SIZE.y - HEIGHT) / 2.0
	add_child(boss_button)


## Called every frame by the battle view.
func show_progress(state: PlayerState, c: Combat) -> void:
	var place := Biomes.place_name(state.stage)
	if _place.text != place:
		_place.text = place
		_land.text = "STAGE " + Balance.stage_name(state.stage)
		_map.position = Vector2(_land.position.x + _land.get_minimum_size().x + 6, 4)
	boss_button.position = Vector2(size.x - BOSS_SIZE.x - 10, 0)
	_show_waves(Balance.WAVES if c.lap_over else state.waves, c.lap_over)

	var text := "Challenge"
	if c.boss_active:
		text = "BOSS"
	elif not c.can_challenge() and not c.trial_active:
		text = "Coming…" # tapped: it comes once the road fades out
	if boss_button.text != text:
		boss_button.text = text
		boss_button.add_theme_color_override("font_disabled_color",
			Color("ff8a80") if c.boss_active else UITheme.DIM.lightened(0.1))
	boss_button.disabled = not c.can_challenge()


## `waves` notches filled, and the chest at the end open or not.
func _show_waves(waves: int, chest_open: bool) -> void:
	if waves == filled and chest_open == _chest_open:
		return
	if waves == filled + 1 or chest_open: # one more wave down: light it up
		_flash = 1.0
		var t := create_tween()
		t.tween_method(func(k: float):
			_flash = k
			_progress.queue_redraw(), 1.0, 0.0, LIGHT_UP)
	filled = waves
	_chest_open = chest_open
	_progress.queue_redraw()


func _draw_progress() -> void:
	for i in Balance.WAVES:
		var r := Rect2(NOTCHES_AT + Vector2(i * (NOTCH.x + NOTCH_GAP), 0), NOTCH)
		_progress.draw_rect(r.grow(2), Color("0b0c10"))
		var color := UITheme.GOLD if i < filled else EMPTY
		if i == filled - 1 and not _chest_open:
			color = color.lerp(Color.WHITE, _flash)
		_progress.draw_rect(r, color)
		if i < filled: # a lighter edge along the top, as on the game's other bars
			_progress.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), color.lightened(0.35))
	var at := NOTCHES_AT + Vector2(Balance.WAVES * (NOTCH.x + NOTCH_GAP) + 2, NOTCH.y + 3 - CHEST_SIZE.y)
	var lit := 1.0 + (_flash if _chest_open else 0.0)
	_progress.draw_texture_rect_region(CHEST, Rect2(at, CHEST_SIZE), Rect2(15 if _chest_open else 0, 0, 15, 12),
		Color(lit, lit, lit) if filled >= Balance.WAVES else Color(0.75, 0.75, 0.8))
