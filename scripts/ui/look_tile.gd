class_name LookTile
extends CollectionTile
## A collection tile of the Look page that shows the knight himself, dressed in what a tap would put on him.
##
## He's a stack of stills: only the one frame he stands in is kept of each sheet, shared by all the tiles. A HeroSprite in each
## would keep every sheet of every armor loaded, about 25 MB for each.

const SIDE := 104.0
const EDGE := 3.0 ## The frame's, one art pixel.
## How he's cropped: [zoom, the corner of his first idle frame the picture starts at].
const FIGURE := [2, Vector2(6, 14)]
const HEAD := [3, Vector2(13, 14)]
const DARK := Color(0.35, 0.37, 0.42)
const PALETTES := 300 ## How many are kept before starting over.

static var _stills := {} ## sheet -> ImageTexture of the frame he stands in
static var _palettes := {} ## [sheet, its colors] -> palette texture
static var _loaded_at := -1 ## The frame the last sheets were read in: one tile a frame, so opening a page doesn't stall.

var _figure := Node2D.new()
var _layers := {} ## slot -> Sprite2D
var _wanted := {} ## What dress() asked for, until it shows.
var _shown := {}


func _init(crop: Array) -> void:
	super(Vector2(SIDE, SIDE))
	custom_minimum_size.y = SIDE # no room for a bar
	var window := Control.new()
	window.position = Vector2(EDGE, EDGE)
	window.size = frame_size - Vector2(EDGE, EDGE) * 2.0
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	move_child(window, 0) # under the badge
	_figure.scale = Vector2.ONE * crop[0]
	_figure.position = -crop[1] * crop[0]
	window.add_child(_figure)
	set_process(false)


## Shows him in a look, in the dark while it's `locked`: at once, or in a moment if his clothes have yet to be read.
func dress(look: Dictionary, armor_grade: int, locked := false) -> void:
	var sheets := HeroLook.sheets(look, armor_grade)
	sheets.erase("arc") # He only stands here: no slash to read or wait for.
	_wanted = {
		"sheets": sheets,
		"colors": HeroLook.targets(look, 0, armor_grade),
		"light": DARK if locked else Color.WHITE,
	}
	if _wanted == _shown:
		_wanted = {}
	elif _wanted["sheets"].values().all(func(sheet): return sheet == "" or _stills.has(sheet)):
		_show_wanted()
	set_process(not _wanted.is_empty())


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _loaded_at != Engine.get_process_frames():
		_loaded_at = Engine.get_process_frames()
		_show_wanted()


func _show_wanted() -> void:
	var rig := HeroLook.rig()
	for slot: String in rig.order(_standing()):
		if not _wanted["sheets"].has(slot): # his weapon and its slash
			continue
		if not _layers.has(slot):
			_layers[slot] = _layer()
		var sheet: String = _wanted["sheets"][slot]
		var sprite: Sprite2D = _layers[slot]
		sprite.visible = sheet != ""
		if sprite.visible:
			sprite.texture = _still(sheet)
			sprite.position = Vector2.ONE * (rig.frame - sprite.texture.get_width()) / 2.0 # some reach past his frame
			sprite.material.set_shader_parameter("palette", _palette(sheet, _wanted["colors"]))
			sprite.material.set_shader_parameter("light", _wanted["light"])
	_shown = _wanted
	_wanted = {}
	set_process(false)


func _layer() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = HeroSprite.SHADER
	_figure.add_child(sprite)
	return sprite


static func _standing() -> String:
	return HeroLook.rig().in_stance("idle", HeroRig.EMPTY_HANDS)


static func _still(sheet: String) -> Texture2D:
	if not _stills.has(sheet):
		var rig := HeroLook.rig()
		var all: Image = load(rig.sheet(sheet)).get_image()
		var side := all.get_width() / rig.cols
		var cell: int = rig.shown(_standing(), 0)["cell"]
		_stills[sheet] = ImageTexture.create_from_image(
			all.get_region(Rect2i(cell % rig.cols * side, cell / rig.cols * side, side, side)))
	return _stills[sheet]


static func _palette(sheet: String, colors: Dictionary) -> Texture2D:
	var key := [sheet]
	for material: String in HeroLook.palette_info(sheet)["refs"]:
		key.append(colors.get(material, ""))
	if not _palettes.has(key):
		if _palettes.size() >= PALETTES:
			_palettes.clear()
		_palettes[key] = HeroLook.palette_texture(sheet, colors)
	return _palettes[key]
