class_name FiresideButton
extends Button
## The scroll among the lasting buffs at the top right of the battle (BattleView.buffs), once Last Light is done: the time the
## knight's rest still has to run. It opens the answers. Until it's done the way there is the owl flying with him (OwlEscort), or the camp.

const SIDE := Vector2(92, 94)
const REACH := 8.0 ## Taps count this far outside it, for a thumb-sized target.

var _scroll := TextureRect.new()
var _time := UITheme.outlined_label("", 22)
var _wait := 0.0


func _init() -> void:
	name = "Fireside"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Last Light"
	theme_type_variation = "FloatingButton"
	_scroll.texture = UITheme.floating_icon("fireside", 2)
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIDE
	size = SIDE
	_scroll.position = Vector2((SIDE.x - _scroll.texture.get_width()) / 2.0, 0)
	add_child(_scroll)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.position = Vector2(0, 64)
	_time.size = Vector2(SIDE.x, 30)
	_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_time)
	pressed.connect(_on_pressed)


func _ready() -> void:
	Game.journal_changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0: # the rest runs out on its own
		refresh()


func refresh() -> void:
	_wait = 1.0
	var at := Vesper.now()
	var left := Fireside.rest_left(Game.state, Time.get_unix_time_from_system())
	var open := Fireside.is_open(Game.journal, at["day"], at["hour"])
	visible = left > 0.0 and not open and not Game.journal.firesides.is_empty()
	_time.text = Fireside.time_text(left)


func _on_pressed() -> void:
	Sound.play("click")
	FiresideDialog.open_latest(self)


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)
