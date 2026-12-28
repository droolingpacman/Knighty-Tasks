class_name DetailDialog
extends AcceptDialog
## The pop-up a collection tile opens (skills, gear): the name in the band, the icon in a socket
## beside the caller's first lines, the rest of the lines and an optional progress bar on a slab,
## and the actions as a two-column grid of buttons above Close.
##
## Build it once, add text and actions, then call show_for() each time a tile
## is tapped and refresh the contents while it's open.
##
## A dimmed backdrop covers the game behind it: tapping it closes the pop-up and
## keeps that tap from reaching the buttons underneath.

const WIDTH := 660
const TEXT_WIDTH := 600

var icon: TextureRect
var heading: Label
var subtitle: Label
var bar: ProgressBar
var bar_label: Label
var _icon_frame: PanelContainer
var _icon_room := MarginContainer.new() ## Keeps the text clear of a border's ornaments.
var _side: VBoxContainer ## Beside the icon: the subtitle and the first line of text.
var _body: VBoxContainer
var _actions: GridContainer
var _dim: Scrim
var scrim: ColorRect: ## The backdrop; null until the first show.
	get: return _dim.rect


func _ready() -> void:
	# Not exclusive, so taps outside reach the backdrop instead of being swallowed.
	exclusive = false
	transient = true


func _init() -> void:
	ok_button_text = "Close"
	var box := UITheme.frame_dialog(self)
	_dim = Scrim.attach(self, true)
	var band := UITheme.title_band("")
	heading = band.get_child(0)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	box.add_child(band)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	_icon_frame = PanelContainer.new()
	_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_icon_room)
	_icon_room.add_child(_icon_frame)
	icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_frame.add_child(icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 6)
	head.add_child(names)
	_side = names
	subtitle = UITheme.label("", 24, UITheme.DIM)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(TEXT_WIDTH - 166, 0)
	names.add_child(subtitle)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", UITheme.row(16))
	slab.add_child(_body)
	box.add_child(slab)

	_actions = GridContainer.new()
	_actions.columns = 2
	_actions.add_theme_constant_override("h_separation", 14)
	_actions.add_theme_constant_override("v_separation", 12)
	box.add_child(_actions)


## Sets the header: the icon in its socket, or in a `border` of its own, the name in the grade color and a subtitle.
func set_head(texture: Texture2D, title_text: String, color: Color, sub: String, border: StyleBox = null) -> void:
	icon.texture = texture
	_icon_frame.add_theme_stylebox_override("panel", border if border else UITheme.piece("socket", 12))
	for side in ["left", "right", "top", "bottom"]:
		_icon_room.add_theme_constant_override("margin_" + side, 14 if border else 0)
	heading.text = title_text
	heading.add_theme_color_override("font_color", color.lightened(0.15))
	subtitle.text = sub


## Adds a wrapping line of text to the body, in order, or beside the icon (`side`).
func add_text(size := 22, color := UITheme.DIM, side := false) -> Label:
	var l := UITheme.label("", size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(TEXT_WIDTH - 166 if side else TEXT_WIDTH - 32, 0)
	(_side if side else _body).add_child(l)
	return l


## Adds the progress bar (with its caption above) to the body, in order.
func add_bar() -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	_body.add_child(group)
	bar_label = UITheme.label("", 22)
	bar_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar_label.custom_minimum_size = Vector2(TEXT_WIDTH - 32, 0)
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
	b.custom_minimum_size = Vector2(0, 64)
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
	reset_size()
	popup_centered(Vector2i(WIDTH, 0))
