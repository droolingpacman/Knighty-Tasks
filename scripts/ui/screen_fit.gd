class_name ScreenFit
extends RefCounted
## Fits the game to the phone's screen. The project stretches its 720 x 1280 design
## canvas to the window ("canvas_items", aspect "expand"), which suits a normal phone:
## a taller screen just gets more canvas height. But on a big screen, like a foldable
## opened up, plain stretching draws everything larger on the glass instead of giving
## more room. install() lowers the root window's content scale so one canvas pixel keeps
## about the same physical size everywhere (CANVAS_PER_INCH), never shrinking the canvas
## below the design size the layout needs. Folding or unfolding resizes the window, which
## re-runs the fit. Pages then read their own width to lay out for the room they get.

const BASE := Vector2(720, 1280) ## project.godot's viewport size: the smallest canvas.
## Canvas pixels per inch of glass on a typical phone: 720 px across a 1080 px, 420 dpi
## screen is 1.75 px per dp (160 dp per inch), the figure UITheme.MIN_FONT is set for.
const CANVAS_PER_INCH := 280.0
## Smallest canvas growth worth refitting for. Below it (a phone with its display size set a
## little small) the plain stretch stays, so only clearly bigger screens change.
const MIN_GAIN := 0.2

## Screens to check layouts on: window size in screen pixels and Android's density
## (dpi). screenshot.gd's device= option renders them. Samsung Galaxy Z Fold8 Ultra:
## the cover is 6.5" 1080 x 2520, the inner screen 8" 2256 x 2504 (portrait), both
## about 422 ppi; the reported density of 420 is assumed until read on the phone
## (Settings › Cheats shows it).
const DEVICES := {
	"phone": {"size": Vector2i(1080, 1920), "dpi": 420.0},
	"phone_20x9": {"size": Vector2i(1080, 2400), "dpi": 420.0},
	"fold8u_cover": {"size": Vector2i(1080, 2520), "dpi": 420.0},
	"fold8u_open": {"size": Vector2i(2256, 2504), "dpi": 420.0},
}

## Set by tools (screenshots) to fake a density on the desktop; 0 uses the screen's own.
static var dpi_override := 0.0


## The content scale factor for a window of `window` screen pixels at `dpi`, applied on
## top of the stretch to the design size. 1.0 leaves the plain stretch; below 1.0 the
## canvas grows by 1 / factor.
static func scale_factor(window: Vector2, dpi: float) -> float:
	var fit := minf(window.x / BASE.x, window.y / BASE.y)
	if dpi <= 0.0 or fit <= 0.0:
		return 1.0
	var wanted := dpi / CANVAS_PER_INCH # screen pixels per canvas pixel at the phone's size
	var f := clampf(wanted / fit, 0.5, 1.0) # a junk low reading can't blow the canvas up past 2x
	return 1.0 if f > 1.0 / (1.0 + MIN_GAIN) else f


## The canvas size the game lays out in for that window and density.
static func canvas_size(window: Vector2, dpi: float) -> Vector2:
	var fit := minf(window.x / BASE.x, window.y / BASE.y)
	return window / (fit * scale_factor(window, dpi))


## The density used for the fit: the override, or the phone's own. Desktop screens
## report about 96 dpi, which would shrink the game to a postage stamp, so only phones
## (or an override) are fitted.
static func current_dpi(win: Window) -> float:
	if dpi_override > 0.0:
		return dpi_override
	if not OS.has_feature("mobile"):
		return 0.0
	return float(DisplayServer.screen_get_dpi(win.current_screen))


## Fits `win` now and again whenever its size changes (folding, unfolding, rotating).
static func install(win: Window) -> void:
	if not win.size_changed.is_connected(apply.bind(win)):
		win.size_changed.connect(apply.bind(win))
	apply(win)


static func apply(win: Window) -> void:
	var f := scale_factor(Vector2(win.size), current_dpi(win))
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f


## One line for the developer page: what the phone reports and what the game made of it.
static func describe(win: Window) -> String:
	var dpi := current_dpi(win)
	var c := canvas_size(Vector2(win.size), dpi)
	return "Screen %dx%d px, %d dpi → canvas %dx%d (scale %.2f)" % [win.size.x, win.size.y,
		int(dpi), int(c.x), int(c.y), scale_factor(Vector2(win.size), dpi)]
