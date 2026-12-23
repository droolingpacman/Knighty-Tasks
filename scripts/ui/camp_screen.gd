class_name CampScreen
extends Control
## The camp: a page of its own that takes the battle's space too (main.gd). The knight walks up to the fire as it opens,
## and a tap skips that. Vesper's shop is entered here, by its door, and Last Light is held here.

signal shop_entered

const LAST_LIGHT := Vector2(300, 92)
const EDGE := 24.0

var scene := CampScene.new()
var door := ShopDoor.new()
var last_light := UITheme.button("", 26)
var _wait := 0.0
var _asked := false ## Last Light opens once he sits.


func _init() -> void:
	name = "Camp"
	clip_contents = true
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	door.pressed.connect(_enter_shop)
	add_child(door)
	UITheme.accent(last_light)
	last_light.name = "LastLight"
	last_light.size = LAST_LIGHT
	last_light.pressed.connect(func():
		Sound.play("click")
		_hold_last_light())
	add_child(last_light)
	scene.seated.connect(_on_seated)
	resized.connect(_place)


func _ready() -> void:
	Game.changed.connect(refresh)
	Game.journal_changed.connect(refresh)
	refresh()


func _place() -> void:
	door.position = scene.at(CampScene.SHOP.position + ShopDoor.AT.position)
	last_light.position = Vector2(roundf((size.x - LAST_LIGHT.x) / 2.0), size.y - LAST_LIGHT.y - EDGE)


## The player comes to the camp. `for_last_light`: the evening's questions open as soon as he sits.
func arrive(for_last_light := false) -> void:
	_asked = for_last_light
	scene.arrive()
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and is_visible_in_tree(): # the hour comes on its own
		refresh()


func refresh() -> void:
	_wait = 1.0
	if not is_visible_in_tree():
		return
	scene.refresh()
	var at := Vesper.now()
	door.dot.visible = Alerts.shop_ready(Game.state, DayKey.today())
	var open := Fireside.is_open(Game.journal, at["day"], at["hour"])
	var left := Fireside.rest_left(Game.state, Time.get_unix_time_from_system())
	last_light.visible = open or (left > 0.0 and not Game.journal.firesides.is_empty())
	last_light.text = "Last Light" if open else "Rested: %s" % Fireside.time_text(left)


## A tap anywhere that isn't a button ends the walk.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		scene.skip()


func _on_seated() -> void:
	if _asked and is_visible_in_tree() and get_viewport().get_embedded_subwindows().is_empty(): # not over "Welcome back"
		_hold_last_light()
	_asked = false


func _hold_last_light() -> void:
	_asked = false
	FiresideDialog.open_latest(self)


func _enter_shop() -> void:
	Sound.play("click")
	_asked = false
	shop_entered.emit()
