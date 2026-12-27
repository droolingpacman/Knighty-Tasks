class_name PageHeader
extends PanelContainer
## The strip across the top of a menu page: its small page tabs (or just a title) at the left and,
## at the right, the button that gives the menu the battle's space (main.gd, group "menu_host").
## Tabs look small, but each takes taps over the strip's full height.

const HEIGHT := 76.0
const TAB_WIDTH := 116.0 ## The least; a longer label widens its tab.
const ROOMY_TABS := 4 ## More tabs than this and they shrink to...
const CROWDED_WIDTH := 92.0 ## ...this least width, or five wouldn't fit a phone beside the button.
const PLATE_TOP := 9.0
const PLATE_BOTTOM := 18.0 ## Clear of the band's rivets.

var _row := HBoxContainer.new()
var _expand: Button


## `grows`: it has the button for the battle's space.
func _init(title := "", grows := true) -> void:
	add_theme_stylebox_override("panel", band())
	custom_minimum_size = Vector2(0, HEIGHT)
	_row.add_theme_constant_override("separation", 6)
	add_child(_row)
	if title != "":
		add_title(title)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(space)
	_expand = UITheme.flat_icon_button("expand", "Bigger menu", Vector2(68, 0),
		func(): get_tree().call_group("menu_host", "toggle_expanded"), 2)
	_expand.visible = grows
	_row.add_child(_expand)
	add_to_group("page_headers")


## The riveted iron band a page starts with, drawn over the page's side margins too.
static func band() -> StyleBoxTexture:
	var sb := UITheme.piece("band", 0)
	sb.content_margin_bottom = PLATE_BOTTOM - PLATE_TOP # centers text above the rivets
	sb.expand_margin_left = UITheme.PAGE_SIDE
	sb.expand_margin_right = UITheme.PAGE_SIDE
	return sb


## Called by main.gd when the menu grows or shrinks, so the button shows the way back.
func show_expanded(on: bool) -> void:
	_expand.icon = UITheme.nav_icon("collapse" if on else "expand", 2)
	_expand.tooltip_text = "Show battle" if on else "Bigger menu"


func add_title(text: String) -> Label:
	var l := UITheme.label(text, 28)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_row.add_child(l)
	_row.move_child(l, _tail())
	return l


## A button at the left end that leaves the page for the one it was opened from.
func add_back(text: String, action: Callable) -> Button:
	var b := add_tab(text)
	b.toggle_mode = false
	b.name = "Back"
	b.pressed.connect(func():
		Sound.play("click")
		action.call())
	_row.move_child(b, 0)
	return b


## A page tab. The caller sets which one is pressed.
func add_tab(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "PageTab"
	b.custom_minimum_size = Vector2(TAB_WIDTH, 0)
	var plate := Panel.new()
	plate.show_behind_parent = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_top = PLATE_TOP
	plate.offset_bottom = -(PLATE_BOTTOM - 9.0)
	b.add_child(plate)
	var paint := func():
		plate.add_theme_stylebox_override("panel", UITheme.piece("page_tab_on" if b.button_pressed else "page_tab", 0))
	b.draw.connect(paint) # set_pressed_no_signal redraws the button but emits nothing
	paint.call()
	_row.add_child(b)
	_row.move_child(b, _tail())
	var tabs := _row.get_children().filter(func(c): return c is Button and c != _expand)
	if tabs.size() > ROOMY_TABS:
		for tab in tabs:
			tab.custom_minimum_size.x = CROWDED_WIDTH
	return b


## Where the next tab or title goes: before the stretch and the button at the end.
func _tail() -> int:
	return maxi(_row.get_child_count() - 3, 0) if _expand else maxi(_row.get_child_count() - 1, 0)
