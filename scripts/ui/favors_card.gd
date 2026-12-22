class_name FavorsCard
extends PanelContainer
## The current one of Vesper's Favors, on parchment: her face, what to do, how far along it is and what it
## pays. `compact` is the small tracker over the battle, where the whole card is the button: a tap claims a
## finished favor, or asks Vesper for a hint. The full card sits on Self › Level with a Claim button. Hidden
## once the chain ends.

signal hint_asked

const COMPACT_WIDTH := 392.0
const PAPER := Color("cdb88d")
const PAPER_READY := Color("ecd592")
const PAPER_EDGE := Color("7d6338")
const INK := Color("2a1e12")
const INK_DIM := Color("4e3b22")

var compact := false
var _title: Label
var _goal: Label
var _count: Label ## "3/10", or "Claim" (compact) once it's done.
var _stars: Label
var _scrolls: Label
var _bar: ProgressBar
var _claim: Button
var _ready := false
var _glow := 0.0


func _init(is_compact := false) -> void:
	compact = is_compact
	mouse_filter = Control.MOUSE_FILTER_STOP if compact else Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(VesperSays.face(1 if compact else 2))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	_title = _text(box, "", 24, INK)
	_title.visible = not compact
	# The goal wraps to a second line if it's long, with the count beside it so it's never cut off.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	_goal = _text(top, "", 22, INK)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.max_lines_visible = 2
	_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_count = _text(top, "", 22, INK_DIM)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(foot)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 12 if compact else 16)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	foot.add_child(_bar)
	_stars = _pay(foot, "stars")
	_scrolls = _pay(foot, "scrolls")
	if compact:
		custom_minimum_size = Vector2(COMPACT_WIDTH, 0)
		tooltip_text = "Vesper's Favors: tap for a hint, or to claim when done"
		return
	_claim = UITheme.button("Claim", 24)
	_claim.custom_minimum_size = Vector2(130, 64)
	_claim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_claim.pressed.connect(func(): Game.claim_favor())
	row.add_child(_claim)


## A reward's icon and amount.
func _pay(parent: Control, currency: String) -> Label:
	var icon := TextureRect.new()
	icon.texture = CurrencyChip.icon_of(currency)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return _text(parent, "", 22, INK)


func _text(parent: Control, t: String, font_size: int, color: Color) -> Label:
	var l := UITheme.label(t, font_size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func refresh() -> void:
	var s := Game.state
	visible = not VesperFavors.is_finished(s)
	if not visible:
		return
	var step := VesperFavors.current(s)
	var have := VesperFavors.progress(step, s, Game.journal)
	_ready = VesperFavors.is_done(step, s, Game.journal)
	_title.text = "Vesper's Favor %d/%d" % [s.errand + 1, VesperFavors.count()]
	_goal.text = VesperFavors.text(step)
	_count.text = "%d/%d" % [have, step[2]] if not _ready else ("Claim" if compact else "Done")
	_count.add_theme_color_override("font_color", UITheme.CRIMSON if _ready else INK_DIM)
	_bar.value = float(have) / float(step[2])
	_stars.text = str(step[3])
	_scrolls.text = str(step[4])
	add_theme_stylebox_override("panel", UITheme.box(PAPER_READY if _ready else PAPER,
		UITheme.GOLD if _ready else PAPER_EDGE, 2, 6, 12 if compact else 14))
	if not compact:
		_claim.disabled = not _ready


func _process(delta: float) -> void:
	if not compact:
		return
	# A finished favor pulses so it catches the eye over the battle.
	_glow = _glow + delta * 4.0 if _ready else 0.0
	self_modulate = Color.WHITE.lerp(Color(1.25, 1.15, 0.85), (sin(_glow) * 0.5 + 0.5) if _ready else 0.0)


func _gui_input(event: InputEvent) -> void:
	if compact and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tap()


func tap() -> void:
	if _ready:
		Game.claim_favor()
	else:
		Sound.play("click")
		hint_asked.emit()
