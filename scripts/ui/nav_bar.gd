class_name NavBar
extends HBoxContainer
## The bottom tab bar: full-width banner buttons with an icon over a label,
## sized for thumbs (about 64dp tall). Drives a TabContainer whose own tabs are hidden.

const HEIGHT := 112.0

var _tabs: TabContainer
var _buttons: Array[Button] = []


## tabs: the pages to switch. icons: one nav icon name per page (assets/sprites/icons/nav).
func setup(tabs: TabContainer, icons: Array) -> void:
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
	_tabs.tab_changed.connect(_show)
	_show(_tabs.current_tab)


func _pick(index: int) -> void:
	if index != _tabs.current_tab:
		Sound.play("click")
	_tabs.current_tab = index
	_show(index)


func _show(index: int) -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)
