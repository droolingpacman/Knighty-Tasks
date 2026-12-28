class_name TrialPicture
extends Control
## The monster of a rank's Trial, standing in the land the Trial opens in, with its name: the top of the Promotion page's card.
## Until the Trial is open it's a dark shape. One too big for the picture shows its head and shoulders.

const HEIGHT := 208.0
const ROAD := 30.0 ## From the bottom edge up to the road.
const HEADROOM := 14.0
const SCALES := [3, 2] ## Screen pixels per art pixel: as in battle if it fits, else the smaller.
const DARK := Color(0.09, 0.1, 0.13)

var rank := 1 ## The rank its Trial is for.
var shown := true

var _sheet: Texture2D ## Kept here: a sheet let go of after drawing shows as a white box.
var _name: Label
var _title: Label


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	var text := VBoxContainer.new()
	text.position = Vector2(18, 14)
	text.add_theme_constant_override("separation", 2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text)
	text.add_child(UITheme.outlined_label("Your next Trial", 22, UITheme.DIM.lightened(0.2)))
	_name = UITheme.title("", 34, Color("f4ecd8"))
	text.add_child(_name)
	_title = UITheme.outlined_label("", 22)
	text.add_child(_title)
	for l in text.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_trial(for_rank: int, open: bool) -> void:
	var card := Promotion.monster_card(for_rank)
	_name.text = card[0]
	_title.text = card[1]
	_title.visible = card[1] != ""
	if rank != for_rank or shown != open:
		rank = for_rank
		shown = open
		queue_redraw()


func _draw() -> void:
	var land: Dictionary = Biomes.for_stage(Promotion.required_stage(rank))
	var ground := size.y - ROAD
	LandBanner.paint(self, land["id"], ground)
	_draw_monster(ground)
	var shade := Color(0, 0, 0, 0.72) # so the name reads over any land
	var clear := Color(0, 0, 0, 0)
	var far := size.x * 0.6
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(far, 0), Vector2(far, size.y), Vector2(0, size.y)]),
		PackedColorArray([shade, clear, clear, shade]))
	draw_style_box(UITheme.box(clear, UITheme.BORDER, 2, 6, 0), Rect2(Vector2.ZERO, size))


func _draw_monster(ground: float) -> void:
	var kind := Promotion.monster(rank)
	var info: Dictionary = EnemySprite.all()[kind]
	_sheet = load(EnemySprite.SHEET % kind)
	var frame := Vector2(_sheet.get_width() / int(info["cols"]), _sheet.get_height() / info["rows"].size())
	var tall: float = info["feet"] + 1 + info["lift"] - info["top"]
	var px: int = SCALES.back()
	for k in SCALES:
		if tall * k <= ground + 2 * k - HEADROOM:
			px = k
			break
	var foot := ground + 2 * px # a little way onto the road, as in battle
	if tall * px > foot - HEADROOM:
		foot = HEADROOM + tall * px
	var at := Vector2(size.x * 0.74 - info["body"][0] * px, foot - (info["feet"] + 1 + info["lift"]) * px)
	at.x = minf(at.x, size.x - frame.x * px + 6 * px)
	draw_texture_rect_region(_sheet, Rect2(at.round(), frame * px), Rect2(Vector2(0, info["rows"].find("walk") * frame.y), frame),
		Color.WHITE if shown else DARK)
