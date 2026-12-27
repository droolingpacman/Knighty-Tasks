class_name VesperSays
extends PanelContainer
## Vesper speaking to the knight on the road: her face and a line, over the battle. She keeps quiet about
## how it reaches them (the lantern). Tapping it sends it away; it leaves by itself once there's been time to
## read it. In the Shop she speaks from behind her counter instead (Shopkeeper). Alistair's words on the road are in one too,
## without a face, as it's there itself (OwlCourier).

const FACE := Rect2(24, 0, 48, 48) ## Her head in a frame of the Shopkeeper's sheet, in art pixels.
const WIDTH := 680.0
const ROWS := 2
const TEXT_SIZE := 24
const PAD := 10
const GAP := 14
const LETTERS := 45.0 ## Characters a second.
const READING := 14.0 ## The same for a slow reader...
const LINGER := 4.0 ## ...and the seconds it stays after that.

var speech: Label
var _face: TextureRect
var _left := 0.0 ## Seconds until it goes.
var _typed := 0.0


## Her face, in what she wears today, at `scale` screen pixels per art pixel.
static func face(scale: int) -> TextureRect:
	var part := AtlasTexture.new()
	part.atlas = Wardrobe.sheet(Wardrobe.VESPER)
	part.region = FACE
	var t := TextureRect.new()
	t.texture = part
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = FACE.size * scale
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _init(who := "Vesper") -> void:
	name = who + "Says"
	visible = false
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_stylebox_override("panel", UITheme.box(Shopkeeper.BUBBLE, UITheme.GOLD.darkened(0.4), 1, 6, PAD))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", GAP)
	add_child(row)
	_face = face(2)
	_face.visible = who == "Vesper"
	row.add_child(_face)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	row.add_child(box)
	var title := UITheme.label(who, 22, UITheme.GOLD)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	speech = UITheme.label("", TEXT_SIZE)
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size.y = ROWS * UITheme.font("body").get_height(TEXT_SIZE) + (ROWS - 1) * 3
	box.add_child(speech)


func say(text: String) -> void:
	_face.texture.atlas = Wardrobe.sheet(Wardrobe.VESPER)
	speech.text = text
	speech.visible_ratio = 0.0
	_typed = 0.0
	_left = text.length() / READING + LINGER


func speaking() -> bool:
	return _left > 0.0


func stop() -> void:
	_left = 0.0


## Called by the Guide (or OwlCourier) while there's room for it; the line waits while there isn't.
func advance(delta: float) -> void:
	_left -= delta
	_typed += delta * LETTERS
	speech.visible_ratio = minf(1.0, _typed / maxf(1.0, speech.text.length()))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		stop()
