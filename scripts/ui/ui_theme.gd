class_name UITheme
extends RefCounted
## The game's look for menus: dark steel panels, bone-white text, crimson and
## cyan accents. build() returns a Theme that the root node applies to everything.

const BG := Color("14161a")
const PANEL := Color("1d2026")
const PANEL_LIGHT := Color("272b33")
const BORDER := Color("3a3f4a")
const TEXT := Color("d8d4c8")
const DIM := Color("8a8678")
const CRIMSON := Color("8e1b1b")
const CYAN := Color("4fd1e0")
const GOLD := Color("e0b84a")
const GOOD := Color("6fcf6a")


static func box(bg: Color, border := BORDER, width := 2, radius := 6, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color("0b0c10"))

	t.set_stylebox("normal", "Button", box(PANEL_LIGHT))
	t.set_stylebox("hover", "Button", box(PANEL_LIGHT.lightened(0.08), CYAN.darkened(0.3)))
	t.set_stylebox("pressed", "Button", box(PANEL_LIGHT.darkened(0.2), CYAN))
	t.set_stylebox("disabled", "Button", box(PANEL.darkened(0.2), BORDER.darkened(0.3)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", DIM.darkened(0.3))

	t.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 0, 0, 12))
	t.set_stylebox("panel", "Panel", box(PANEL, BORDER, 2, 8))

	t.set_stylebox("background", "ProgressBar", box(Color("0b0c10"), BORDER, 1, 3, 0))
	t.set_stylebox("fill", "ProgressBar", box(CRIMSON, CRIMSON, 0, 3, 0))

	var tab_sel := box(PANEL, CRIMSON, 0, 0, 12)
	tab_sel.border_width_top = 4
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", box(BG, BORDER, 0, 0, 12))
	t.set_stylebox("tab_hovered", "TabContainer", box(PANEL_LIGHT, BORDER, 0, 0, 12))
	t.set_stylebox("panel", "TabContainer", box(PANEL, BORDER, 0, 0, 0))
	t.set_color("font_selected_color", "TabContainer", TEXT)
	t.set_color("font_unselected_color", "TabContainer", DIM)
	t.set_color("font_hovered_color", "TabContainer", TEXT)
	t.set_font_size("font_size", "TabContainer", 28)
	t.set_constant("side_margin", "TabContainer", 0)
	return t


## A label with an outline, the way text looks over the battle scene.
static func outlined_label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("0b0c10"))
	l.add_theme_constant_override("outline_size", 8)
	return l


static func label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): Sound.play("click"))
	return b
