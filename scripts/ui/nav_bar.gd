class_name NavBar
extends HBoxContainer
## The bottom tab bar: full-width banner buttons with an icon over a label,
## sized for thumbs (about 64dp tall). Drives a TabContainer whose own tabs are hidden.
## A red dot by a tab's icon means something there is waiting (Alerts).

const HEIGHT := 112.0

var _tabs: TabContainer
var _buttons: Array[Button] = []
var _dots: Array[TextureRect] = []
var _alert_keys: Array = []


## tabs: the pages to switch. icons: one nav icon name per page (assets/sprites/icons/nav).
## alert_keys: the Alerts.all() key that lights each tab's dot ("" for none).
func setup(tabs: TabContainer, icons: Array, alert_keys: Array = []) -> void:
	_alert_keys = alert_keys
	_tabs = tabs
	_tabs.tabs_visible = false
	add_theme_constant_override("separation", 0)
	custom_minimum_size = Vector2(0, HEIGHT)
	for i in _tabs.get_tab_count():
		var b := Button.new()
		b.name = _tabs.get_tab_title(i)
		b.text = _tabs.get_tab_title(i)
		b.icon = UITheme.nav_icon(icons[i])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "NavButton"
		b.pressed.connect(_pick.bind(i))
		add_child(b)
		_buttons.append(b)
		var dot := TextureRect.new()
		dot.texture = UITheme.nav_icon("alert")
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.anchor_left = 0.5
		dot.anchor_right = 0.5
		dot.offset_left = 16 # by the icon's top-right corner
		dot.offset_top = 6
		dot.visible = false
		b.add_child(dot)
		_dots.append(dot)
	_tabs.tab_changed.connect(_show)
	_show(_tabs.current_tab)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(refresh_alerts)
	add_child(timer)
	refresh_alerts()


func refresh_alerts() -> void:
	if _alert_keys.is_empty():
		return
	var a := Alerts.all(Game.state, Game.journal, DayKey.today())
	for i in _dots.size():
		var key: String = _alert_keys[i] if i < _alert_keys.size() else ""
		_dots[i].visible = key != "" and a.get(key, false)


func _pick(index: int) -> void:
	if index != _tabs.current_tab:
		Sound.play("click")
	_tabs.current_tab = index
	_show(index)


func _show(index: int) -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)
