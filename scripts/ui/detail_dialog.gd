class_name DetailDialog
extends AcceptDialog
## The pop-up a collection tile opens (skills, gear): a framed icon with the
## name and a subtitle, the caller's lines of text, an optional progress bar,
## and the actions as a two-column grid of buttons above Close.
##
## Build it once, add text and actions, then call show_for() each time a tile
## is tapped and refresh the contents while it's open.
##
## A dimmed backdrop covers the game behind it: tapping it closes the pop-up and
## keeps that tap from reaching the buttons underneath.

const WIDTH := 660
const TEXT_WIDTH := 580
const SCRIM := Color(0, 0, 0, 0.5)
const SCRIM_LAYER := 100 ## Above the game, below pop-ups (subwindows draw on top).

var icon: TextureRect
var heading: Label
var subtitle: Label
var bar: ProgressBar
var bar_label: Label
var _icon_frame: PanelContainer
var _body: VBoxContainer
var _actions: GridContainer
var _scrim_layer: CanvasLayer
var scrim: ColorRect


func _ready() -> void:
	# Not exclusive, so taps outside reach the backdrop instead of being swallowed.
	exclusive = false
	transient = true
	visibility_changed.connect(func(): if scrim != null: scrim.visible = visible)
	tree_exiting.connect(func(): if _scrim_layer != null: _scrim_layer.queue_free())


func _init() -> void:
	ok_button_text = "Close"
	var box := UITheme.frame_dialog(self)
	box.add_theme_constant_override("separation", 12)
	get_ok_button().theme_type_variation = "" # Close is not the main action here.

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	_icon_frame = PanelContainer.new()
	head.add_child(_icon_frame)
	icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_frame.add_child(icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 2)
	head.add_child(names)
	heading = UITheme.title("", 36)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size = Vector2(TEXT_WIDTH - 130, 0)
	names.add_child(heading)
	subtitle = UITheme.label("", 24, UITheme.DIM)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(TEXT_WIDTH - 130, 0)
	names.add_child(subtitle)
	box.add_child(UITheme.divider())

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	box.add_child(_body)

	_actions = GridContainer.new()
	_actions.columns = 2
	_actions.add_theme_constant_override("h_separation", 10)
	_actions.add_theme_constant_override("v_separation", 10)
	box.add_child(_actions)


## Sets the header: icon framed in the grade color, the name and a subtitle.
func set_head(texture: Texture2D, title_text: String, color: Color, sub: String) -> void:
	icon.texture = texture
	_icon_frame.add_theme_stylebox_override("panel", UITheme.box(color.darkened(0.8), color, 3, 6, 6))
	heading.text = title_text
	heading.add_theme_color_override("font_color", color.lightened(0.15))
	subtitle.text = sub


## Adds a wrapping line of text to the body, in order.
func add_text(size := 22, color := UITheme.DIM) -> Label:
	var l := UITheme.label("", size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_body.add_child(l)
	return l


## Adds the progress bar (with its caption above) to the body, in order.
func add_bar() -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	_body.add_child(group)
	bar_label = UITheme.label("", 22)
	bar_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar_label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	group.add_child(bar_label)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 16)
	bar.show_percentage = false
	group.add_child(bar)


## Fills the bar; a max of 0 hides it.
func set_bar(value: float, max_value: float, text: String, color := UITheme.GOOD) -> void:
	bar.get_parent().visible = max_value > 0.0
	bar.max_value = maxf(max_value, 1.0)
	bar.value = value
	bar.add_theme_stylebox_override("fill", UITheme.bar_fill(color))
	bar_label.text = text


## Adds an action button. accent marks the main one; repeat makes it repeat while held.
func add_action(text: String, action: Callable, accent := false, repeat := false) -> Button:
	var b := UITheme.button(text, 24)
	if accent:
		UITheme.accent(b)
	b.custom_minimum_size = Vector2(0, 72)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if repeat:
		UITheme.hold_repeat(b, action)
	else:
		b.pressed.connect(action)
	_actions.add_child(b)
	return b


## Opens the pop-up, sized to what it shows now.
func show_for() -> void:
	if visible:
		return
	_ensure_scrim()
	scrim.visible = true
	reset_size()
	popup_centered(Vector2i(WIDTH, 0))


## The backdrop lives in the game's viewport, outside any scrolling page.
func _ensure_scrim() -> void:
	if _scrim_layer != null:
		return
	_scrim_layer = CanvasLayer.new()
	_scrim_layer.layer = SCRIM_LAYER
	get_parent().get_viewport().add_child(_scrim_layer)
	scrim = ColorRect.new()
	scrim.color = SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(_on_scrim_input)
	_scrim_layer.add_child(scrim)


func _on_scrim_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if tap:
		scrim.accept_event()
		hide()
