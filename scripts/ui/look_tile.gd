class_name LookTile
extends CollectionTile
## A collection tile of the Look page that shows the knight himself, dressed in what a tap would put on him.

const SIDE := 104.0
const EDGE := 3.0 ## The frame's, one art pixel.
## How he's cropped: [zoom, the corner of his first idle frame the picture starts at].
const FIGURE := [2, Vector2(6, 14)]
const HEAD := [3, Vector2(13, 14)]

var _crop: Array
var _window := Control.new()
var _hero: HeroSprite ## Made when he's first dressed: a page nobody opens costs nothing.


func _init(crop: Array) -> void:
	super(Vector2(SIDE, SIDE))
	_crop = crop
	custom_minimum_size.y = SIDE # no room for a bar
	_window.position = Vector2(EDGE, EDGE)
	_window.size = frame_size - Vector2(EDGE, EDGE) * 2.0
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	move_child(_window, 0) # under the badge


## Shows him in a look, in the dark while it's `locked`.
func dress(look: Dictionary, armor_grade: int, locked := false) -> void:
	if _hero == null:
		_hero = HeroSprite.new()
		_hero.scale = Vector2.ONE * _crop[0]
		_hero.position = -_crop[1] * _crop[0]
		_hero.process_mode = Node.PROCESS_MODE_DISABLED # He holds still for it.
		_window.add_child(_hero)
		_hero.hide_weapon()
	_hero.apply_look(look, -1, armor_grade)
	_hero.light(Color(0.35, 0.37, 0.42) if locked else Color.WHITE)
