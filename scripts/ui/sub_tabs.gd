class_name SubTabs
extends VBoxContainer
## A row of toggle buttons that switches between pages, for tabs that hold
## more than one screen (Hero: Growth / Promotion / Look).

var _buttons: Array[Button] = []
var _pages: Array[Control] = []
var _bar := HBoxContainer.new()
var _current := -1


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)


func add_page(title: String, page: Control) -> void:
	var b := UITheme.button(title, 22)
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var index := _pages.size()
	b.pressed.connect(show_page.bind(index))
	_bar.add_child(b)
	_buttons.append(b)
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


## Shows a small dot on a page's button when something there needs attention.
func set_alert(index: int, on: bool) -> void:
	var b := _buttons[index]
	var base := b.text.trim_suffix(" •")
	b.text = base + (" •" if on else "")
