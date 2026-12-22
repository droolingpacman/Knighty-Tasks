class_name PageHeader
extends PanelContainer
## The strip across the top of a menu page: its small page tabs (or just a title) at the left and,
## at the right, the button that gives the menu the battle's space (main.gd, group "menu_host").
## Tabs look small and flat, but each takes taps over the strip's full height.

const HEIGHT := 68.0
const TAB_WIDTH := 116.0 ## The least; a longer label widens its tab.
const PLATE_INSET := 9.0 ## How much shorter than the strip a tab's plate is drawn, top and bottom.

var _row := HBoxContainer.new()
var _expand: Button


func _init(title := "") -> void:
	var strip := StyleBoxFlat.new()
	strip.bg_color = UITheme.STRIP
	strip.border_color = Color(UITheme.BORDER, 0.6)
	strip.border_width_bottom = 2
	strip.expand_margin_left = UITheme.PAGE_SIDE # full bleed: the page's own margin sits outside it
	strip.expand_margin_right = UITheme.PAGE_SIDE
	add_theme_stylebox_override("panel", strip)
	custom_minimum_size = Vector2(0, HEIGHT)
	_row.add_theme_constant_override("separation", 6)
	add_child(_row)
	if title != "":
		add_title(title)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(space)
	_expand = UITheme.flat_icon_button("expand", "Bigger menu", Vector2(68, HEIGHT),
		func(): get_tree().call_group("menu_host", "toggle_expanded"), 2)
	_row.add_child(_expand)
	add_to_group("page_headers")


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


## A page tab. The caller sets which one is pressed.
func add_tab(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "PageTab"
	b.custom_minimum_size = Vector2(TAB_WIDTH, HEIGHT)
	var plate := Panel.new()
	plate.show_behind_parent = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_top = PLATE_INSET
	plate.offset_bottom = -PLATE_INSET
	b.add_child(plate)
	var paint := func():
		plate.add_theme_stylebox_override("panel", UITheme.tab_plate(b.button_pressed))
	b.draw.connect(paint) # set_pressed_no_signal redraws the button but emits nothing
	paint.call()
	_row.add_child(b)
	_row.move_child(b, _tail())
	return b


## Where the next tab or title goes: before the stretch and the button at the end.
func _tail() -> int:
	return maxi(_row.get_child_count() - 3, 0) if _expand else maxi(_row.get_child_count() - 1, 0)
