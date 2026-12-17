class_name StageBar
extends Button
## The bar across the top of the battle: where the knight is ("Rotwood Hollow
## III"), the land and stage number, and the boss button. Tapping the bar opens
## the region map.
##
## The boss button (crossed swords) doubles as the stage's progress: "7/10" (dim)
## while kills are left, "Challenge" once the boss can be fought, then the fight's countdown.

const HEIGHT := 72.0
const BOSS_SIZE := Vector2(186, 52)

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

	# Slimmer plates and a smaller icon than ordinary buttons, so it fits inside the bar.
	boss_button = UITheme.accent(UITheme.button("", 22))
	boss_button.icon = UITheme.nav_icon("power")
	boss_button.expand_icon = true
	boss_button.add_theme_constant_override("icon_max_width", 32)
	for st in [["normal", "accent"], ["hover", "accent_hover"], ["pressed", "accent_pressed"],
			["hover_pressed", "accent_pressed"], ["disabled", "button_disabled"]]:
		boss_button.add_theme_stylebox_override(st[0], _slim(st[1], st[0].ends_with("pressed")))
	boss_button.focus_mode = Control.FOCUS_NONE
	boss_button.size = BOSS_SIZE
	add_child(boss_button)


static func _slim(piece_name: String, pressed: bool) -> StyleBoxTexture:
	var sb := UITheme.piece(piece_name, 10)
	sb.content_margin_top = 6 + (UITheme.PX if pressed else 0)
	sb.content_margin_bottom = 6 - (UITheme.PX if pressed else 0)
	return sb


## Called every frame by the battle view.
func show_progress(stage: int, kills: int, c: Combat, state: PlayerState) -> void:
	var place := Biomes.place_name(stage)
	if _place.text != place:
		_place.text = place
		_land.text = "%s · Stage %s" % [Biomes.for_stage(stage)["name"], Balance.stage_name(stage)]
		_map.position = Vector2(_place.position.x + _place.get_minimum_size().x + 4, 8)
	boss_button.position = Vector2(size.x - BOSS_SIZE.x - 10, (HEIGHT - BOSS_SIZE.y) / 2.0)

	var need := Balance.KILLS_PER_STAGE
	var text := ""
	if c.boss_active:
		text = "BOSS  %.0fs" % c.boss_timer
	elif c.can_challenge(state):
		text = "Challenge"
	elif kills >= need and not c.trial_active:
		text = "Coming…" # tapped, or auto-boss: it comes once the field is clear
	else:
		text = "%d/%d" % [mini(kills, need), need]
	if boss_button.text != text:
		boss_button.text = text
		boss_button.add_theme_color_override("font_disabled_color",
			Color("ff8a80") if c.boss_active else UITheme.DIM.lightened(0.1))
	boss_button.disabled = not c.can_challenge(state)
