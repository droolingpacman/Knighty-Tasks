class_name CampScreen
extends Control
## The camp: a page of its own that takes the battle's space too (main.gd). The knight walks up to the fire as it opens,
## and a tap skips that. Vesper's shop is entered here, by its door, and Last Light is held here: a talk
## with Alistair, who comes down to its perch for the evening (FiresideTalk).

signal shop_entered

const LAST_LIGHT := Vector2(300, 92)
const EDGE := 24.0
const TALK_ROW := 284.0 ## The camp's row where the talk begins, below the fire.
const OWL := Rect2(197, 174, 42, 48) ## The owl on its perch: what can be tapped.

var scene := CampScene.new()
var door := ShopDoor.new()
var last_light := UITheme.button("", 26)
var talk := FiresideTalk.new()
var owl_spot := Button.new()
var _wait := 0.0
var _asked := false ## Last Light opens once he sits and the owl is there.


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
	owl_spot.name = "OwlSpot"
	owl_spot.focus_mode = Control.FOCUS_NONE
	owl_spot.tooltip_text = "Alistair"
	owl_spot.size = OWL.size * CampScene.PX
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		owl_spot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	owl_spot.pressed.connect(_on_owl)
	add_child(owl_spot)
	add_child(talk)
	talk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	talk.spoke.connect(scene.owl.play)
	talk.ended.connect(func():
		scene.take_book()
		refresh())
	talk.book_taken.connect(func(): JournalDialog.open(self))
	scene.book_down.connect(_give_book)
	scene.seated.connect(_on_seated)
	scene.owl.landed.connect(_on_seated)
	for here in [scene.owl.set_off, scene.owl.landed]:
		here.connect(func(): Alistair.perch(Game.state, Vesper.now()))
	resized.connect(_place)


func _ready() -> void:
	Game.changed.connect(refresh)
	Game.journal_changed.connect(refresh)
	refresh()


func _place() -> void:
	door.position = scene.at(CampScene.SHOP.position + ShopDoor.AT.position)
	last_light.position = Vector2(roundf((size.x - LAST_LIGHT.x) / 2.0), size.y - LAST_LIGHT.y - EDGE)
	owl_spot.position = scene.at(OWL.position)
	talk.top = scene.at(Vector2(0, TALK_ROW)).y


## The player comes to the camp. Once a visit: it may bring the day's one cat. Alistair flies down on the evening's first; after that it's there.
func arrive() -> void:
	_asked = false
	talk.hush()
	var at := Vesper.now()
	scene.arrive(_owl_stays(at) and Alistair.has_perched(Game.state, at))
	refresh()


## He came for Last Light: the evening's questions open as soon as he sits.
func ask_when_seated() -> void:
	_asked = true


func _process(delta: float) -> void:
	_offer_book()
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
	scene.owl_wanted = _owl_stays(at) or talk.is_talking() # it won't leave in the middle, at midnight
	var left := Fireside.rest_left(Game.state, Time.get_unix_time_from_system())
	last_light.visible = (open or (left > 0.0 and not Game.journal.firesides.is_empty())) and not talk.is_talking() and not scene.has_book()
	talk.bottom = last_light.position.y - 10.0 if last_light.visible else 0.0
	last_light.text = "Last Light" if open else "Rested: %s" % Fireside.time_text(left)


## Whether it's Alistair's time at the camp: when it has the book with it, the evening, and on until a talk put off is finished.
func _owl_stays(at: Dictionary) -> bool:
	return scene.has_book() or Alistair.is_about(at["hour"]) or Fireside.is_open(Game.journal, at["day"], at["hour"])


## Alistair brings the book once nothing else is being said, and he didn't come for Last Light.
func _offer_book() -> void:
	if scene.has_book() or _asked or talk.step != "" or not is_visible_in_tree() \
			or not get_viewport().get_embedded_subwindows().is_empty() \
			or not Alistair.brings_book(Game.state, Game.journal, Vesper.now()["day"]):
		return
	if scene.owl.is_away() or scene.owl.is_sitting():
		scene.bring_book()
		refresh()


## From here the player has it, whether or not they hear it out.
func _give_book() -> void:
	talk.give(Alistair.give_book(Game.state, Game.journal, Vesper.now(), Game.rng))
	Game.save_game()
	refresh()


## A tap anywhere that isn't a button ends the walk, and the owl's small talk.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		scene.skip()
		talk.hush()


## He sat down, or the owl landed: with both there, the evening's questions can begin if he came for them.
func _on_seated() -> void:
	if not _asked or scene.walking() or (scene.owl_wanted and not scene.owl.is_sitting()):
		return
	_asked = false
	if is_visible_in_tree() and get_viewport().get_embedded_subwindows().is_empty(): # not over a pop-up
		_hold_last_light()


## The evening's questions if they're still to do, else the last answers.
func _hold_last_light() -> void:
	_asked = false
	var at := Vesper.now()
	var evening := Fireside.evening(Game.journal, at["day"], at["hour"])
	if evening == "":
		FiresideDialog.open_latest(self)
		return
	scene.owl_wanted = true
	scene.skip()
	talk.start(evening, scene.has_cat())
	refresh()


func _on_owl() -> void:
	if not scene.owl.is_sitting() or talk.is_talking() or scene.has_book():
		return
	var at := Vesper.now()
	if Fireside.is_open(Game.journal, at["day"], at["hour"]):
		_hold_last_light()
	else:
		talk.chat()


func _enter_shop() -> void:
	Sound.play("click")
	_asked = false
	shop_entered.emit()
