class_name FiresideButton
extends Button
## The scroll at the right of the battle, above Vesper's lantern: opens the evening's Last Light while it can be done
## (Fireside.is_open). Once it's done it stays, with the time the knight's rest still has to run, and opens
## the answers; then it goes until the next evening.

const SIDE := 72.0
const TIMED := Vector2(92, 100) ## With the time under the scroll.
const REACH := 8.0 ## Taps count this far outside the plate, for a thumb-sized target.

var _scroll := TextureRect.new()
var _time := UITheme.label("", 22)
var _wait := 0.0


func _init() -> void:
	name = "Fireside"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Last Light"
	theme_type_variation = "OverlayButton"
	_scroll.texture = UITheme.nav_icon("fireside", 2)
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scroll)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.position = Vector2(0, 66)
	_time.size = Vector2(TIMED.x, 30)
	_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_time)
	pressed.connect(_on_pressed)


func _ready() -> void:
	Game.journal_changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0: # the hour comes, and the rest runs out, on their own
		refresh()


func refresh() -> void:
	_wait = 1.0
	var at := Vesper.now()
	var left := Fireside.rest_left(Game.state, Time.get_unix_time_from_system())
	var open := Fireside.is_open(Game.journal, at["day"], at["hour"])
	visible = open or (left > 0.0 and not Game.journal.firesides.is_empty())
	_time.text = Fireside.time_text(left) if left > 0.0 and not open else ""
	custom_minimum_size = Vector2(SIDE, SIDE) if _time.text == "" else TIMED
	size = custom_minimum_size
	_scroll.position = Vector2((size.x - _scroll.texture.get_width()) / 2.0, 4.0 if _time.text == "" else 2.0)


func _on_pressed() -> void:
	Sound.play("click")
	var at := Vesper.now()
	if Fireside.is_open(Game.journal, at["day"], at["hour"]):
		FiresideDialog.open(self, at["day"])
	elif not Game.journal.firesides.is_empty():
		FiresideDialog.open(self, Game.journal.firesides.keys().max()) # after midnight, last evening's


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
