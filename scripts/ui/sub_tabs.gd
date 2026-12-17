class_name SubTabs
extends VBoxContainer
## A row of toggle buttons that switches between pages, for tabs that hold
## more than one screen (Hero: Growth / Promotion / Look). A page's button gets
## a red dot when its Alerts key is on.

var _buttons: Array[Button] = []
var _pages: Array[Control] = []
var _dots: Array[TextureRect] = []
var _alert_keys: Array[String] = []
var _bar := HBoxContainer.new()
var _current := -1


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(refresh_alerts)
	add_child(timer)


## alert_key: the Alerts.all() key that lights this page's dot ("" for none).
func add_page(title: String, page: Control, alert_key := "") -> void:
	var b := UITheme.button(title, 24)
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var index := _pages.size()
	b.pressed.connect(show_page.bind(index))
	_bar.add_child(b)
	_buttons.append(b)
	var dot := TextureRect.new()
	dot.texture = UITheme.nav_icon("alert")
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -26
	dot.offset_top = -4
	dot.visible = false
	b.add_child(dot)
	_dots.append(dot)
	_alert_keys.append(alert_key)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.visible = false
	add_child(page)
	_pages.append(page)
	if _current < 0:
		show_page(0)


func show_page(index: int) -> void:
	_current = index
	for i in _pages.size():
		_pages[i].visible = i == index
		_buttons[i].set_pressed_no_signal(i == index)


func refresh_alerts() -> void:
	if not is_inside_tree() or _alert_keys.all(func(k): return k == ""):
		return
	var a := Alerts.all(Game.state, Game.journal, DayKey.today())
	for i in _dots.size():
		_dots[i].visible = _alert_keys[i] != "" and a.get(_alert_keys[i], false)
