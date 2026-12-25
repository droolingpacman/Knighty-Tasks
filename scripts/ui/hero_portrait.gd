class_name HeroPortrait
extends Control
## The hero's face at the left of the top bar, in their current look, with "Lv 42" hanging over
## the frame's bottom edge. Tapping it opens Self › Level (the main screen connects `pressed`).

signal pressed

const CROP := Vector2(19, 19) ## How much of the first idle frame shows; HeroRig.face says where.
const ZOOM := 4
const BORDER := 3 ## One art pixel, as on the other frames.
const FRAME := CROP.x * ZOOM + 2 * BORDER ## The square frame, in screen pixels.
const SIZE := Vector2(FRAME, FRAME + 8) ## The level hangs 8 px below the frame.

var _hero := HeroSprite.new()
var _label: Label
var _level := 1


func _init() -> void:
	name = "Portrait"
	custom_minimum_size = SIZE
	tooltip_text = "Hero level: kills and tasks give EXP"
	add_child(_layer(true))
	var face := Control.new()
	face.position = Vector2(BORDER, BORDER)
	face.size = CROP * ZOOM
	face.clip_contents = true
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	_hero.scale = Vector2(ZOOM, ZOOM)
	_hero.process_mode = Node.PROCESS_MODE_DISABLED # He holds still for it.
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.add_child(_hero)
	add_child(_layer(false)) # The border goes over the face, so the hair can't hide it.
	_label = UITheme.outlined_label("Lv 1", 22)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	# Pinned to the bottom edge, a little wider than the frame so long levels stay centered.
	_label.anchor_left = 0.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = -12
	_label.offset_right = 12
	_label.offset_bottom = 4
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN


## The frame's dark backdrop (back) or its gold border (front).
func _layer(back: bool) -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2a2129")
	style.draw_center = back
	if not back:
		style.border_color = UITheme.GOLD.darkened(0.3)
		style.set_border_width_all(BORDER)
	var p := Panel.new()
	p.size = Vector2(FRAME, FRAME)
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _ready() -> void:
	_hero.hide_weapon()
	Game.look_changed.connect(refresh_look)
	refresh_look()


func refresh_look() -> void:
	var s := Game.state
	_hero.position = -HeroLook.rig().face.position * ZOOM
	_hero.apply_look(s.appearance, s.equipped["weapon"], _grade(s.equipped["armor"]))


func show_level(level: int) -> void:
	if level == _level:
		return
	_level = level
	_label.text = "Lv %d" % level


static func _grade(rank: int) -> int:
	return -1 if rank < 0 else Balance.grade_of(rank)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Sound.play("click")
		pressed.emit()
		accept_event()
