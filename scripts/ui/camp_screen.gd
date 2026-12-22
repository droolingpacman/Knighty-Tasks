class_name CampScreen
extends Control
## The camp: a page of its own that takes the battle's space too (main.gd). The knight walks up to the fire as it opens,
## and a tap skips that. Vesper's shop is entered here, by its front or the sign beside it, and Last Light is held here.

signal shop_entered

const SIGN := Vector2(120, 112)
const SIGN_AT := Vector2(20, 224) ## In the camp's art pixels, in the grass before the shop.
const FADE := 0.35
const LAST_LIGHT := Vector2(300, 92)
const EDGE := 24.0

var scene := CampScene.new()
var sign_button := Button.new() ## Vesper's sign: the way into the Shop, with its red dot.
var last_light := UITheme.button("", 26)
var _shopfront := Button.new()
var _dot := TextureRect.new()
var _black := ColorRect.new()
var _wait := 0.0
var _asked := false ## Last Light opens once he sits.


func _init() -> void:
	name = "Camp"
	clip_contents = true
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shopfront.flat = true
	_shopfront.focus_mode = Control.FOCUS_NONE
	_shopfront.tooltip_text = "Vesper's shop"
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		_shopfront.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_shopfront.size = CampScene.SHOP.size * CampScene.PX
	_shopfront.pressed.connect(_enter_shop)
	add_child(_shopfront)
	sign_button.name = "ShopSign"
	sign_button.text = "Shop"
	sign_button.theme_type_variation = "OverlayButton"
	sign_button.focus_mode = Control.FOCUS_NONE
	sign_button.size = SIGN
	sign_button.pressed.connect(_enter_shop)
	add_child(sign_button)
	var icon := TextureRect.new()
	icon.texture = UITheme.nav_icon("shop", 1)
	icon.position = Vector2((SIGN.x - icon.texture.get_width()) / 2.0, 4)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_button.add_child(icon)
	_dot.texture = UITheme.nav_icon("alert", 2)
	_dot.position = Vector2(SIGN.x - 24, 4)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_button.add_child(_dot)
	UITheme.accent(last_light)
	last_light.name = "LastLight"
	last_light.size = LAST_LIGHT
	last_light.pressed.connect(func():
		Sound.play("click")
		_hold_last_light())
	add_child(last_light)
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	scene.seated.connect(_on_seated)
	resized.connect(_place)


func _ready() -> void:
	Game.changed.connect(refresh)
	Game.journal_changed.connect(refresh)
	refresh()


func _place() -> void:
	_shopfront.position = scene.at(CampScene.SHOP.position)
	sign_button.position = scene.at(SIGN_AT)
	last_light.position = Vector2(roundf((size.x - LAST_LIGHT.x) / 2.0), size.y - LAST_LIGHT.y - EDGE)


## The player comes to the camp. `for_last_light`: the evening's questions open as soon as he sits.
func arrive(for_last_light := false) -> void:
	_asked = for_last_light
	_black.modulate.a = 1.0
	create_tween().tween_property(_black, "modulate:a", 0.0, FADE)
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
	_dot.visible = Alerts.shop_ready(Game.state, DayKey.today())
	var open := Fireside.is_open(Game.journal, at["day"], at["hour"])
	var left := Fireside.rest_left(Game.state, Time.get_unix_time_from_system())
	last_light.visible = open or (left > 0.0 and not Game.journal.firesides.is_empty())
	last_light.text = "Last Light" if open else "Rested: %s" % Fireside.time_text(left)


## A tap anywhere that isn't a button ends the walk.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		scene.skip()


func _on_seated() -> void:
	if _asked and is_visible_in_tree():
		_hold_last_light()
	_asked = false


func _hold_last_light() -> void:
	_asked = false
	FiresideDialog.open_latest(self)


func _enter_shop() -> void:
	Sound.play("click")
	_asked = false
	shop_entered.emit()
