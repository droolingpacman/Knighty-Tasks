class_name StageBar
extends Button
## The bar across the top of the battle: where the knight is ("Rotwood Hollow
## III"), the land and stage number, and the boss button. Tapping the bar opens
## the region map.
##
## The boss button (crossed swords) reads "Challenge" whenever the boss can be
## called, "Coming…" once asked for, then the fight's countdown.

const HEIGHT := 72.0
const BOSS_SIZE := Vector2(160, 42)

var boss_button: Button ## Taps request the boss; the battle view connects it.

var _place: Label
var _land: Label
var _map: Label


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	var plate := UITheme.box(Color(0.03, 0.03, 0.05, 0.66), UITheme.BORDER, 2, 6, 8)
	var lit := UITheme.box(Color(0.10, 0.09, 0.08, 0.78), UITheme.GOLD.darkened(0.3), 2, 6, 8)
	add_theme_stylebox_override("normal", plate)
	add_theme_stylebox_override("hover", lit)
	add_theme_stylebox_override("pressed", lit)
	add_theme_stylebox_override("hover_pressed", lit)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	pressed.connect(func(): Sound.play("click"))

	_place = UITheme.outlined_label("", 24, Color("f4ecd8"))
	_place.position = Vector2(12, 4)
	_map = UITheme.outlined_label("▾", 20, UITheme.GOLD)
	_land = UITheme.outlined_label("", 16, UITheme.DIM.lightened(0.25))
	_land.position = Vector2(12, 38)
	for c in [_place, _map, _land]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)

	# Slimmer still than other slim buttons, and a small icon, so it sits lightly in the bar.
	boss_button = UITheme.slim_accent("", "power", 1, 2)
	boss_button.size = BOSS_SIZE
	add_child(boss_button)


## Called every frame by the battle view.
func show_progress(stage: int, c: Combat) -> void:
	var place := Biomes.place_name(stage)
	if _place.text != place:
		_place.text = place
		_land.text = "%s · Stage %s" % [Biomes.for_stage(stage)["name"], Balance.stage_name(stage)]
		_map.position = Vector2(_place.position.x + _place.get_minimum_size().x + 4, 8)
	boss_button.position = Vector2(size.x - BOSS_SIZE.x - 10, (HEIGHT - BOSS_SIZE.y) / 2.0)

	var text := "Challenge"
	if c.boss_active:
		text = "BOSS  %.0fs" % c.boss_timer
	elif not c.can_challenge() and not c.trial_active:
		text = "Coming…" # tapped: it comes once the run fades out
	if boss_button.text != text:
		boss_button.text = text
		boss_button.add_theme_color_override("font_disabled_color",
			Color("ff8a80") if c.boss_active else UITheme.DIM.lightened(0.1))
	boss_button.disabled = not c.can_challenge()
