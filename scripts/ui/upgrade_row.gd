class_name UpgradeRow
extends PanelContainer
## A row for something learned level by level (a drill of Training, a Technique): its picture framed in its color, the name and
## level, what it gives, a bar of notches, an optional line below and the button that buys a level.

const PICTURE := 64
const BUY := Vector2(100, 84)

var color := Color.WHITE
var level: Label
var effect: Label
var bar: NotchBar
var note: Label ## Hidden while it's empty.
var buy: Button
var _title: Label
var _frame: PanelContainer
var _picture: TextureRect


func _init(picture: Texture2D, title: String, tint: Color, notches: int, currency: String, action: Callable) -> void:
	color = tint
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_picture = pixel_picture(picture, PICTURE)
	_frame = PanelContainer.new()
	_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_frame.add_child(_picture)
	row.add_child(_frame)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 5)
	row.add_child(text)
	var top := HBoxContainer.new()
	text.add_child(top)
	_title = UITheme.label(title, 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	top.add_child(_title)
	level = UITheme.label("", 22, UITheme.DIM)
	top.add_child(level)
	effect = UITheme.label("", 22, UITheme.GOOD)
	effect.clip_text = true
	text.add_child(effect)
	bar = NotchBar.new(notches, tint)
	text.add_child(bar)
	note = UITheme.label("", 22, UITheme.GOLD)
	note.clip_text = true
	note.visible = false
	text.add_child(note)

	buy = UITheme.button("", 24)
	buy.custom_minimum_size = BUY
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.icon = CurrencyChip.icon_of(currency)
	buy.add_theme_constant_override("icon_max_width", 32)
	UITheme.hold_repeat(buy, action)
	row.add_child(buy)
	set_open(true)


## An icon at a whole multiple of its size, however big its file is imported.
static func pixel_picture(texture: Texture2D, side: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.custom_minimum_size = Vector2(side, side)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## The frame around a picture: dark inside, its edge in `tint`.
static func framed(tint: Color, lit := true, pad := 6) -> StyleBoxTexture:
	return UITheme.box(tint.darkened(0.84), tint if lit else UITheme.BORDER, 3, 8, pad)


## What the button asks, or "" for nothing more to buy.
func set_price(price: String, affordable: bool) -> void:
	buy.text = price if price != "" else "Max"
	buy.disabled = price == "" or not affordable


## A closed row shows its picture in the dark, and `effect` says what it waits for.
func set_open(open: bool) -> void:
	add_theme_stylebox_override("panel", UITheme.row(10, color if open else Color.WHITE, 0.06 if open else 0.02))
	_frame.add_theme_stylebox_override("panel", framed(color, open))
	_picture.modulate = Color.WHITE if open else Color(0.35, 0.37, 0.42)
	_title.add_theme_color_override("font_color", UITheme.TEXT if open else UITheme.DIM)
	effect.add_theme_color_override("font_color", UITheme.GOOD if open else UITheme.DIM)
	bar.visible = open
	level.visible = open
	buy.visible = open


func set_note(text: String) -> void:
	note.text = text
	note.visible = text != ""
