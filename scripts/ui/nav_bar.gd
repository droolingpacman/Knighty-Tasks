class_name NavBar
extends HBoxContainer
## The bottom tab bar: slim full-width flat buttons, each with an icon that rises a
## little over the bar's top edge and a label (55dp tall; a thumb needs 48). Drives a TabContainer whose own tabs are hidden.
## With a home page (setup's `home`), that page has no button: it shows when no tab is
## open, and tapping the open tab's button again closes it back to home.
## A red dot by a tab's icon means something there is waiting (Alerts).

const HEIGHT := 96.0
const ICON := 64 ## The tab icons are 32 art px at 2x.
const RISE := 11 ## How far a full-height icon reaches over the bar's top edge.

var _tabs: TabContainer
var _home := -1 ## The page shown when no tab is open, or -1 for none.
var _inside := {} ## A page with no button of its own -> the page whose button stays lit for it.
var _pages: Array[int] = [] ## The page each button opens.
var _buttons: Array[Button] = []
var _icons: Array[TextureRect] = []
var _dots: Array[TextureRect] = []
var _alert_keys: Array = []


## tabs: the pages to switch. icons: one nav icon name per button (assets/sprites/icons/nav).
## alert_keys: the Alerts.all() key that lights each button's dot ("" for none).
## inside: pages reached from another one, which have no button: {page: the page it is in}.
## home: the index of the page with no button, shown when no tab is open (-1: none).
func setup(tabs: TabContainer, icons: Array, alert_keys: Array = [], home := -1, inside := {}) -> void:
	_alert_keys = alert_keys
	_tabs = tabs
	_home = home
	_inside = inside
	_tabs.tabs_visible = false
	add_theme_constant_override("separation", 3)
	custom_minimum_size = Vector2(0, HEIGHT)
	for i in _tabs.get_tab_count():
		if i == _home or _inside.has(i):
			continue
		var n := _pages.size()
		_pages.append(i)
		var b := Button.new()
		b.name = _tabs.get_tab_title(i)
		b.text = _tabs.get_tab_title(i)
		# The icon is a child over the label (the plate pads its top), not the Button's own icon:
		# Button counts the label's height twice when its icon sits on top.
		var ic := TextureRect.new()
		ic.name = "Icon"
		ic.texture = UITheme.nav_icon(icons[n])
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.anchor_left = 0.5
		ic.anchor_right = 0.5
		ic.offset_left = -ICON / 2.0
		ic.offset_right = ICON / 2.0
		ic.offset_top = -RISE
		ic.offset_bottom = ICON - RISE
		b.add_child(ic)
		_icons.append(ic)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "NavButton"
		b.pressed.connect(_pick.bind(i))
		add_child(b)
		_buttons.append(b)
		var dot := TextureRect.new()
		dot.texture = UITheme.nav_icon("alert", 2)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.anchor_left = 0.5
		dot.anchor_right = 0.5
		dot.offset_left = 20 # by the icon's top-right corner
		dot.offset_top = -RISE
		dot.offset_bottom = 16 - RISE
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
	var at := Vesper.now()
	var a := Alerts.all(Game.state, Game.journal, at["day"], at["hour"])
	for i in _dots.size():
		var key: String = _alert_keys[i] if i < _alert_keys.size() else ""
		_dots[i].visible = key != "" and a.get(key, false)


## A tap on a button: opens its page, or closes it back to home if it's already open.
func _pick(index: int) -> void:
	if index == _tabs.current_tab and _home >= 0:
		index = _home
	open(index)


## Shows page `index` (from code: never closes it).
func open(index: int) -> void:
	if index != _tabs.current_tab:
		Sound.play("click")
	_tabs.current_tab = index
	_show(index)


## True while the home page shows (no tab open).
func at_home() -> bool:
	return _home >= 0 and _tabs.current_tab == _home


func _show(index: int) -> void:
	index = _inside.get(index, index)
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(_pages[i] == index)
		_icons[i].modulate = Color.WHITE if _pages[i] == index else Color(0.72, 0.72, 0.72)
