class_name UITheme
extends RefCounted
## The game's look for menus: forged-iron buttons, riveted frames and banner
## tabs (pixel art from tools/art/ui.py), bone-white pixel text with blackletter
## titles, crimson and old-gold accents. build() returns the Theme the root node
## applies to everything; box() makes pixel frames in any colors.

const BG := Color("14161a")
const PANEL := Color("1d2026")
const PANEL_LIGHT := Color("272b33")
const BORDER := Color("3a3f4a")
const TEXT := Color("d8d4c8")
const DIM := Color("a8a393") ## Secondary text; still 6:1 on PANEL, so it reads on a phone.
const CRIMSON := Color("8e1b1b")
const CYAN := Color("4fd1e0")
const GOLD := Color("e0b84a")
const GOOD := Color("6fcf6a")
const EXP := Color("a890ff") ## EXP and the hero level: the violet of the EXP orb.


const INK := Color("0b0c10")
## Smallest text size anywhere. The 720 px wide canvas is about 1.75 px per dp on a phone,
## so 22 px is about 12.5sp: the floor for text people need to read.
const MIN_FONT := 22
const UI_DIR := "res://assets/sprites/ui/%s.png"
const PAGE_SIDE := 20.0 ## A menu page's side margins.
const DIALOG_PAD := 26.0 ## A pop-up's inner margin, frame included.
const DIALOG_FRAME := 12.0 ## The frame's own thickness.
const PX := 3 ## Screen pixels per art pixel, as in tools/art/ui.py.
## Nine-patch cuts in art pixels (tools/art/ui.py MARGINS).
const MARGINS := {
	"button": 6, "button_hover": 6, "button_pressed": 6, "button_disabled": 6,
	"accent": 6, "accent_hover": 6, "accent_pressed": 6,
	"panel": 8, "inset": 4, "topbar": 4, "tab": 5, "tab_hover": 5, "tab_selected": 5,
	"stone": 0, "band": 4, "page_tab": 5, "page_tab_on": 5, "socket": 5, "overlay": 5, "dialog": 6, "lit": 7,
	"bar_bg": 3, "bar_fill": 2, "slider": 2, "slider_fill": 2, "scroll": 2, "scroll_grab": 3,
}

static var _box_cache := {}
static var _fonts := {}
static var _nav_icons := {}
static var _lit: StyleBoxTexture


## A pixel-art frame in any colors: ink outline, a beveled border (light top
## and left, dark bottom and right) and notched corners when radius > 0. Same
## arguments as a flat box; results are cached, so it's cheap to call per frame.
static func box(bg: Color, border := BORDER, width := 2, radius := 6, pad := 10) -> StyleBoxTexture:
	var key := "%s|%s|%d|%d|%d" % [bg.to_html(), border.to_html(), mini(width, 1), mini(radius, 1), pad]
	if _box_cache.has(key):
		return _box_cache[key]
	var n := 8
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(bg)
	if width > 0:
		for i in n:
			for e in [[i, 0], [i, n - 1], [0, i], [n - 1, i]]:
				img.set_pixelv(Vector2i(e[0], e[1]), INK)
		var light := border.lightened(0.25)
		var dark := border.darkened(0.35)
		for i in range(1, n - 1):
			img.set_pixel(i, 1, light)
			img.set_pixel(1, i, light)
			img.set_pixel(i, n - 2, dark)
			img.set_pixel(n - 2, i, dark)
	if radius > 0:
		for c in [Vector2i(0, 0), Vector2i(n - 1, 0), Vector2i(0, n - 1), Vector2i(n - 1, n - 1)]:
			img.set_pixelv(c, Color(0, 0, 0, 0))
	img.resize(n * PX, n * PX, Image.INTERPOLATE_NEAREST)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(3 * PX)
	sb.set_content_margin_all(pad)
	_box_cache[key] = sb
	return sb


const GEAR_BORDER_SIZE := Vector2(60, 62) ## One border in the sheet, in art pixels.
const GEAR_BORDER_PAD := 10 ## How far it reaches past the tile on each side.
const GEAR_FRAME_OUT := 3 ## How far its frame does, ink and all, without the ornaments.
const GEAR_TILE := Vector2(40, 42) ## The tile it's drawn for; the item stands 4 in from its left and top.

static var _border_cache := {}


## The border of a gear item, by its grade and stars, for a tile of GEAR_TILE * px. It draws past the tile on every
## side, so leave about 8 * px between two. `dim` is for an item not found yet.
static func gear_border(rank: int, px := PX, dim := false) -> StyleBoxTexture:
	var key := Vector3i(rank, px, int(dim))
	if not _border_cache.has(key):
		var sb := StyleBoxTexture.new()
		sb.texture = load(UI_DIR % "gear_borders")
		sb.region_rect = Rect2(Vector2(Balance.tier_of(rank), Balance.grade_of(rank)) * GEAR_BORDER_SIZE, GEAR_BORDER_SIZE)
		sb.set_expand_margin_all(GEAR_BORDER_PAD * px)
		sb.set_content_margin_all(4 * px)
		sb.content_margin_bottom = 6 * px
		if dim:
			sb.modulate_color = Color(0.38, 0.38, 0.42)
		_border_cache[key] = sb
	return _border_cache[key]


## One of the drawn UI pieces (assets/sprites/ui) as a nine-patch style.
static func piece(piece_name: String, pad := -1.0, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR % piece_name)
	var m: float = MARGINS.get(piece_name, 4) * PX
	sb.set_texture_margin_all(m)
	sb.set_content_margin_all(m if pad < 0 else pad)
	sb.modulate_color = tint
	# Repeat the plate's grain and rivet rows instead of smearing them across wide buttons.
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


## A list row: a slate slab set in the page's stone wall, with a soft lit upper edge and notched
## corners but no frame, so a list reads as lines of text rather than a stack of boxes. `tint`
## colors it by `strength`.
static func row(pad := 12, tint := Color.WHITE, strength := 0.045) -> StyleBoxTexture:
	var key := "row|%s|%.3f|%d" % [tint.to_html(), strength, pad]
	if _box_cache.has(key):
		return _box_cache[key]
	var n := 8
	var face := Color("16181c").lerp(tint, strength)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(face)
	for i in n:
		img.set_pixel(i, 0, face.lerp(tint, 0.09))
		img.set_pixel(i, n - 1, INK)
	for c in [Vector2i(0, 0), Vector2i(n - 1, 0), Vector2i(0, n - 1), Vector2i(n - 1, n - 1)]:
		img.set_pixelv(c, Color(0, 0, 0, 0))
	img.resize(n * PX, n * PX, Image.INTERPOLATE_NEAREST)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(3 * PX)
	sb.set_content_margin_all(pad)
	_box_cache[key] = sb
	return sb


## The see-through plate of things laid over the battle, with gold corner brackets. `lit`: pressed.
static func overlay(pad := 12, lit := false) -> StyleBoxTexture:
	return piece("overlay", pad, Color(1.35, 1.3, 1.2) if lit else Color.WHITE)


## Vesper's light, laid over a plate (Lamplight).
static func lit() -> StyleBoxTexture:
	if _lit == null:
		_lit = piece("lit", 0)
	return _lit


## A progress-bar fill in any color.
static func bar_fill(color: Color) -> StyleBoxTexture:
	return piece("bar_fill", 0, color)


static func font(kind := "body") -> Font:
	if not _fonts.has(kind):
		# The body font is DotGothic16 thickened for phones (tools/art/bold_font.py).
		var f: FontFile = load("res://assets/fonts/dotgothic16_bold.ttf")
		f.fallbacks = [ThemeDB.fallback_font] # symbols and emoji (⚔ ✦ 🔒 …)
		_fonts[kind] = f
	return _fonts[kind]


static func _icon(piece_name: String) -> Texture2D:
	return load(UI_DIR % piece_name)


## A 16x16 menu icon (tools/art/nav_icons.py) scaled up to the menus' pixel size, or to `scale`
## screen pixels per icon pixel for a smaller crisp copy (2: 32 px, for slim buttons). PixelLab's icons are
## always at 2 screen pixels per pixel: the 24x24 stats take the same room as the rest, the 32x32 bottom tabs and top bar menu more.
static func nav_icon(icon_name: String, scale := PX) -> Texture2D:
	var key := "%s@%d" % [icon_name, scale]
	if not _nav_icons.has(key):
		var img: Image = load("res://assets/sprites/icons/nav/%s.png" % icon_name).get_image()
		var k := 2 if img.get_width() >= 24 else scale
		img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
		_nav_icons[key] = ImageTexture.create_from_image(img)
	return _nav_icons[key]


## A menu icon to float over the battle without a plate: with an ink outline one art pixel wide, to read over every land.
static func floating_icon(icon_name: String, scale := PX) -> Texture2D:
	var key := "%s@%d ink" % [icon_name, scale]
	if not _nav_icons.has(key):
		var art: Image = load("res://assets/sprites/icons/nav/%s.png" % icon_name).get_image()
		art.convert(Image.FORMAT_RGBA8)
		var size := art.get_size()
		var img := Image.create(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
		for y in size.y:
			for x in size.x:
				if art.get_pixel(x, y).a > 0.5:
					img.fill_rect(Rect2i(x, y, 3, 3), INK)
		img.blend_rect(art, Rect2i(Vector2i.ZERO, size), Vector2i.ONE)
		var k := 2 if size.x >= 24 else scale
		img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
		_nav_icons[key] = ImageTexture.create_from_image(img)
	return _nav_icons[key]


## A soft light in 7 rings of 5 art pixels, fainter outward from `strength`; `scale` screen pixels to one of art.
static func light_rings(color: Color, strength: float, scale: int) -> Texture2D:
	const RINGS := 7
	const RING := 5
	var side := RINGS * RING * 2
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var ring := int(Vector2(x + 0.5 - side / 2.0, y + 0.5 - side / 2.0).length() / RING)
			if ring < RINGS:
				img.set_pixel(x, y, Color(color, strength * pow(1.0 - float(ring) / RINGS, 1.6)))
	img.resize(side * scale, side * scale, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 26

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", INK)

	# Buttons: forged iron plates. "AccentButton" (crimson and gold) for the main action on a screen.
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, _plate("button"))
		t.set_stylebox("hover", type, _plate("button_hover"))
		t.set_stylebox("pressed", type, _pressed(_plate("button_pressed")))
		t.set_stylebox("hover_pressed", type, _pressed(_plate("button_pressed")))
		t.set_stylebox("disabled", type, _plate("button_disabled"))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, GOLD)
		t.set_color("font_hover_pressed_color", type, GOLD)
		t.set_color("font_disabled_color", type, DIM.darkened(0.35))
		t.set_color("font_outline_color", type, INK)
		t.set_constant("outline_size", type, 4)
	# "QuietButton": a sunken plate, for picks and lesser actions, so they don't compete with buttons.
	t.set_type_variation("QuietButton", "Button")
	for type in ["QuietButton", "OptionButton"]:
		t.set_stylebox("normal", type, piece("page_tab", 14))
		t.set_stylebox("hover", type, piece("page_tab", 14, Color(1.2, 1.2, 1.2)))
		t.set_stylebox("pressed", type, _pressed(piece("page_tab", 14, Color(0.8, 0.8, 0.8))))
		t.set_stylebox("hover_pressed", type, _pressed(piece("page_tab", 14, Color(0.8, 0.8, 0.8))))
		t.set_stylebox("disabled", type, piece("page_tab", 14, Color(1, 1, 1, 0.5)))
	t.set_icon("arrow", "OptionButton", _icon("arrow_down"))
	t.set_constant("arrow_margin", "OptionButton", 16)
	t.set_type_variation("AccentButton", "Button")
	t.set_stylebox("normal", "AccentButton", _plate("accent"))
	t.set_stylebox("hover", "AccentButton", _plate("accent_hover"))
	t.set_stylebox("pressed", "AccentButton", _pressed(_plate("accent_pressed")))
	t.set_stylebox("hover_pressed", "AccentButton", _pressed(_plate("accent_pressed")))
	t.set_color("font_color", "AccentButton", Color("f4ecd8"))
	t.set_color("font_hover_color", "AccentButton", Color.WHITE)

	# A page's small tabs (PageHeader draws their plates) and icons that stand without a plate.
	for type in ["PageTab", "FlatIcon"]:
		t.set_type_variation(type, "Button")
		var bare := StyleBoxEmpty.new()
		bare.content_margin_left = 14 if type == "PageTab" else 0
		bare.content_margin_right = bare.content_margin_left
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(state, type, bare)
	t.set_color("font_color", "PageTab", DIM)
	t.set_color("font_hover_color", "PageTab", TEXT)
	t.set_color("font_pressed_color", "PageTab", GOLD.lightened(0.35))
	t.set_color("font_hover_pressed_color", "PageTab", GOLD.lightened(0.35))
	t.set_font_size("font_size", "PageTab", 24)
	t.set_constant("outline_size", "PageTab", 0)
	# Icons floating over the battle, without a plate: the label along the bottom, an inked icon child above it (floating_icon).
	t.set_type_variation("FloatingButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var bare := StyleBoxEmpty.new()
		bare.content_margin_top = 44
		t.set_stylebox(state, "FloatingButton", bare)
	t.set_font_size("font_size", "FloatingButton", 22)
	t.set_color("font_outline_color", "FloatingButton", INK)
	t.set_constant("outline_size", "FloatingButton", 8)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 0, 0, 12))
	t.set_stylebox("panel", "Panel", piece("panel", 12))
	t.set_type_variation("FramePanel", "PanelContainer")
	t.set_stylebox("panel", "FramePanel", piece("panel", 14))
	t.set_type_variation("InsetPanel", "PanelContainer")
	t.set_stylebox("panel", "InsetPanel", piece("inset", 10))

	t.set_stylebox("background", "ProgressBar", piece("bar_bg", 0))
	t.set_stylebox("fill", "ProgressBar", bar_fill(CRIMSON.lightened(0.1)))

	# The bottom nav (NavBar): banner buttons, the picked one a crimson banner with a gold edge.
	var wall := piece("stone", 0)
	wall.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE # whole pixels: never squeezed to fit
	wall.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	t.set_stylebox("panel", "TabContainer", wall)
	t.set_type_variation("NavButton", "Button")
	t.set_stylebox("normal", "NavButton", _tab_pad(piece("tab")))
	t.set_stylebox("hover", "NavButton", _tab_pad(piece("tab_hover")))
	t.set_stylebox("pressed", "NavButton", _tab_pad(piece("tab_selected")))
	t.set_stylebox("hover_pressed", "NavButton", _tab_pad(piece("tab_selected")))
	t.set_stylebox("disabled", "NavButton", _tab_pad(piece("tab"))) # or Button's thicker plate sets the height
	t.set_color("font_color", "NavButton", DIM)
	t.set_color("font_hover_color", "NavButton", TEXT)
	t.set_color("font_pressed_color", "NavButton", Color("f4ecd8"))
	t.set_color("font_hover_pressed_color", "NavButton", Color("f4ecd8"))
	t.set_color("icon_normal_color", "NavButton", Color(0.72, 0.72, 0.72))
	t.set_color("icon_hover_color", "NavButton", Color.WHITE)
	t.set_color("icon_pressed_color", "NavButton", Color.WHITE)
	t.set_color("icon_hover_pressed_color", "NavButton", Color.WHITE)
	t.set_constant("outline_size", "NavButton", 2)
	t.set_constant("h_separation", "NavButton", 2)
	t.set_font_size("font_size", "NavButton", 22)

	t.set_icon("checked", "CheckButton", _icon("toggle_on"))
	t.set_icon("unchecked", "CheckButton", _icon("toggle_off"))
	t.set_icon("checked_disabled", "CheckButton", _icon("toggle_on"))
	t.set_icon("unchecked_disabled", "CheckButton", _icon("toggle_off"))
	t.set_icon("checked", "CheckBox", _icon("check_on"))
	t.set_icon("unchecked", "CheckBox", _icon("check_off"))
	for type in ["CheckButton", "CheckBox"]:
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			t.set_stylebox(state, type, row(14))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, TEXT) # the lever or tick says it's on
		t.set_color("font_hover_pressed_color", type, TEXT)
		t.set_constant("h_separation", type, 14)

	# Slider tracks take their height from the content margins, so keep those.
	t.set_stylebox("slider", "HSlider", piece("slider"))
	t.set_stylebox("grabber_area", "HSlider", piece("slider_fill"))
	t.set_stylebox("grabber_area_highlight", "HSlider", piece("slider_fill"))
	t.set_icon("grabber", "HSlider", _icon("grabber"))
	t.set_icon("grabber_highlight", "HSlider", _icon("grabber"))

	t.set_stylebox("scroll", "VScrollBar", piece("scroll"))
	t.set_stylebox("grabber", "VScrollBar", piece("scroll_grab"))
	t.set_stylebox("grabber_highlight", "VScrollBar", piece("scroll_grab"))
	t.set_stylebox("grabber_pressed", "VScrollBar", piece("scroll_grab"))

	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, piece("inset", 12))
		t.set_stylebox("focus", type, piece("inset", 12))
		t.set_color("font_color", type, TEXT)
		t.set_color("font_placeholder_color", type, DIM.darkened(0.2))
		t.set_color("caret_color", type, GOLD)

	var menu := piece("dialog", 18)
	menu.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	menu.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	t.set_stylebox("panel", "PopupMenu", menu)
	t.set_stylebox("hover", "PopupMenu", box(CRIMSON.darkened(0.3), CRIMSON, 0, 0, 6))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)

	# Dialogs are borderless (see frame_dialog): the framed stone wall is the panel.
	var slab := piece("dialog", DIALOG_PAD)
	slab.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	slab.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	t.set_stylebox("panel", "AcceptDialog", slab)
	t.set_constant("buttons_separation", "AcceptDialog", 18)
	t.set_constant("buttons_min_width", "AcceptDialog", 220)
	t.set_constant("buttons_min_height", "AcceptDialog", 60)
	return t


## A button plate with thumb-sized padding: taller than wide, so even short labels make a
## target near 48dp.
static func _plate(piece_name: String) -> StyleBoxTexture:
	var sb := piece(piece_name, 12)
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


## Pressed buttons sink a pixel: the label moves down with them.
static func _pressed(sb: StyleBoxTexture) -> StyleBoxTexture:
	sb.content_margin_top += PX
	sb.content_margin_bottom -= PX
	return sb


## Nav banners: narrow sides so five span the phone's width, room above the icon.
static func _tab_pad(sb: StyleBoxTexture) -> StyleBoxTexture:
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 52 # room for NavBar's icon above the label
	sb.content_margin_bottom = 4
	return sb


## A button that picks one of a few: the pick gets the raised gold-trimmed plate, as the page tabs do.
static func pick(b: Button) -> Button:
	b.toggle_mode = true
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, _plate("page_tab_on"))
	return b


## An icon that is a button by itself, with no plate; `size` is its touch area.
static func flat_icon_button(icon_name: String, tip: String, size: Vector2, action: Callable, scale := PX) -> Button:
	var b := Button.new()
	b.name = tip
	b.icon = nav_icon(icon_name, scale)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.theme_type_variation = "FlatIcon"
	b.pressed.connect(func(): Sound.play("click"); action.call())
	return b


## A heading: the body font, larger, in gold with an ink outline. (A blackletter
## display font was tried here and was too hard to read on a phone.)
static func title(text: String, size := 34, color := GOLD) -> Label:
	var l := label(text, size, color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6)
	return l


## The ornamental rule under a title.
static func divider() -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(UI_DIR % "divider")
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.custom_minimum_size = Vector2(0, 15)
	return r


## The iron band across the top of a pop-up with its title in gold, centered. The label is the
## band's first child.
static func title_band(text: String) -> PanelContainer:
	var sb := piece("band", 0)
	var out := DIALOG_PAD - DIALOG_FRAME # reaches the dialog's frame on three sides
	sb.expand_margin_left = out
	sb.expand_margin_right = out
	sb.expand_margin_top = out
	sb.content_margin_bottom = 20 # clear of the rivets
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", sb)
	var l := title(text, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(l)
	return band


## Dresses a dialog in the pop-up look: the stone slab, an iron band with the title in place of
## the engine's title bar, and a dimmed backdrop. Set the button texts first: OK becomes the
## crimson main action unless it only closes ("Done", "Close"). Returns the box to add the
## dialog's content to.
static func frame_dialog(d: AcceptDialog, heading := "", text := "") -> VBoxContainer:
	d.borderless = true
	d.title = heading
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	if heading != "":
		box.add_child(title_band(heading))
		Scrim.attach(d)
	if text != "":
		var l := label(text, 22)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(520, 0)
		box.add_child(l)
	d.add_child(box)
	if d.ok_button_text not in ["Done", "Close"]:
		accent(d.get_ok_button())
	return box


## Makes a button the screen's main action: crimson plate, gold rivets.
static func accent(b: Button) -> Button:
	b.theme_type_variation = "AccentButton"
	return b


## A compact main-action button (the boss Challenge): the accent plate with slim
## padding, 22 px text and a 32 px icon, so it sits in a bar or over the battle without crowding it.
## icon_scale and pad shrink it further (the boss button in the stage bar).
static func slim_accent(text: String, icon_name := "", icon_scale := 2, pad := 6) -> Button:
	var b := accent(button(text, 22))
	if icon_name != "":
		b.icon = nav_icon(icon_name, icon_scale)
	for st in [["normal", "accent"], ["hover", "accent_hover"], ["pressed", "accent_pressed"],
			["hover_pressed", "accent_pressed"], ["disabled", "button_disabled"]]:
		var sb := piece(st[1], 10)
		var sink: int = PX if st[0].ends_with("pressed") else 0
		sb.content_margin_top = pad + sink
		sb.content_margin_bottom = pad - sink
		b.add_theme_stylebox_override(st[0], sb)
	b.focus_mode = Control.FOCUS_NONE
	return b


## A label with an outline, the way text looks over the battle scene.
static func outlined_label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(size, MIN_FONT))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	return l


static func label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(size, MIN_FONT))
	l.add_theme_color_override("font_color", color)
	return l


## Runs `action` on a tap, and again and again while the button is held down, faster the
## longer it's held (upgrade buttons, as in most idle games). A hold doesn't also count
## as a tap when it's let go, and it stops when the finger slides off or the button disables.
static func hold_repeat(b: Button, action: Callable) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	b.add_child(timer)
	b.set_meta("held", false)
	b.pressed.connect(func():
		if not b.get_meta("held"):
			action.call())
	b.button_down.connect(func():
		b.set_meta("held", false)
		timer.start(0.45))
	b.button_up.connect(func():
		timer.stop()
		# pressed comes after button_up; clear the flag once it has seen it.
		(func(): b.set_meta("held", false)).call_deferred())
	timer.timeout.connect(func():
		if b.disabled or not b.is_pressed() or not b.is_hovered():
			return
		b.set_meta("held", true)
		action.call()
		timer.start(maxf(timer.wait_time * 0.8, 0.06)))


static func button(text: String, size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", maxi(size, MIN_FONT))
	b.pressed.connect(func(): Sound.play("click"))
	return b


## A quiet button that opens a short list: [text, what it does, whether it needs the phone's file picker].
static func menu_button(text: String, list := []) -> MenuButton:
	var b := MenuButton.new()
	b.text = text
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "QuietButton"
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 60)
	var menu := b.get_popup()
	menu.add_theme_font_size_override("font_size", 26)
	menu.add_theme_constant_override("v_separation", 20)
	for i in list.size():
		menu.add_item(list[i][0], i)
		menu.set_item_disabled(i, list[i][2] and not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE))
	if not list.is_empty():
		menu.id_pressed.connect(func(i: int): list[i][1].call())
	return b
