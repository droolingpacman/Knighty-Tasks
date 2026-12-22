class_name HeroPortrait
extends Control
## The hero's face at the left of the top bar, in their current look, with "Lv 42" hanging over
## the frame's bottom edge. Tapping it opens Self › Level (the main screen connects `pressed`).

signal pressed

const CROP := Rect2(26, 24, 19, 19) ## The head in the first idle frame (64x64 cells).
const ZOOM := 4
const BORDER := 3 ## One art pixel, as on the other frames.
const FRAME := CROP.size.x * ZOOM + 2 * BORDER ## The square frame, in screen pixels.
const SIZE := Vector2(FRAME, FRAME + 8) ## The level hangs 8 px below the frame.

var _material := ShaderMaterial.new()
var _atlas := AtlasTexture.new()
var _label: Label
var _level := 1


func _init() -> void:
	name = "Portrait"
	custom_minimum_size = SIZE
	tooltip_text = "Hero level: kills and tasks give EXP"
	add_child(_layer(true))
	var face := TextureRect.new()
	_atlas.atlas = HeroSprite.SHEET
	_atlas.region = CROP
	face.texture = _atlas
	face.position = Vector2(BORDER, BORDER)
	face.size = CROP.size * ZOOM
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_material.shader = HeroSprite.SHADER
	face.material = _material
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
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
	Game.look_changed.connect(refresh_look)
	refresh_look()


func refresh_look() -> void:
	var s := Game.state
	_atlas.atlas = HeroSprite.body_sheet(s.appearance, _grade(s.equipped["armor"]))
	_material.set_shader_parameter("palette", HeroLook.palette_texture(s.appearance,
		_grade(s.equipped["weapon"]), _grade(s.equipped["armor"])))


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
