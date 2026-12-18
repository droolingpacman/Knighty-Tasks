class_name ErrandsCard
extends PanelContainer
## The current Squire's Errand: what to do, how far along it is and what it pays, with a
## Claim button once it's done. `compact` is the small tracker over the battle, where the
## whole card is the button; the full card sits on Hero › Level. Hidden once the chain ends.

const COMPACT_WIDTH := 350.0

var compact := false
var _title: Label
var _goal: Label
var _count: Label ## Compact only: "3/10" or "Claim", beside the goal so it's never cut off.
var _reward: Label
var _bar: ProgressBar
var _claim: Button
var _ready := false
var _glow := 0.0


func _init(is_compact := false) -> void:
	compact = is_compact
	mouse_filter = Control.MOUSE_FILTER_STOP if compact else Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2 if compact else 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12 if compact else 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/scroll.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(28, 28) if compact else Vector2(36, 36)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)
	# Compact: the goal beside the icon (wrapping to a second line if long), then the count.
	# Full: a title line, then the goal.
	_title = _text(top, "", 24, UITheme.GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.visible = not compact
	_goal = _text(top if compact else box, "", 22, UITheme.TEXT)
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if compact:
		_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_goal.max_lines_visible = 2
		_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_count = _text(top, "", 22, UITheme.TEXT)
		_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10 if compact else 16)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	box.add_child(_bar)
	if compact:
		custom_minimum_size = Vector2(COMPACT_WIDTH, 0)
		tooltip_text = "Squire's Errands: tap to claim when done"
		return
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	box.add_child(bottom)
	_reward = _text(bottom, "", 22, UITheme.CYAN)
	_reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_claim = UITheme.button("Claim", 24)
	_claim.custom_minimum_size = Vector2(150, 64)
	_claim.pressed.connect(func(): Game.claim_errand())
	bottom.add_child(_claim)


func _text(parent: Control, t: String, font_size: int, color: Color) -> Label:
	var l := UITheme.outlined_label(t, font_size, color) if compact else UITheme.label(t, font_size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func refresh() -> void:
	var s := Game.state
	visible = not SquireErrands.is_finished(s)
	if not visible:
		return
	var step := SquireErrands.current(s)
	var have := SquireErrands.progress(step, s, Game.journal)
	_ready = SquireErrands.is_done(step, s, Game.journal)
	_title.text = "Squire's Errand %d/%d" % [s.errand + 1, SquireErrands.count()]
	_goal.text = SquireErrands.text(step)
	if compact:
		_count.text = "Claim" if _ready else "%d/%d" % [have, step[2]]
		_count.add_theme_color_override("font_color", UITheme.GOLD if _ready else UITheme.TEXT)
		reset_size.call_deferred() # shrink back to one line after a long goal
	_bar.value = float(have) / float(step[2])
	var border := UITheme.GOLD if _ready else UITheme.BORDER
	var bg := Color(0.03, 0.03, 0.05, 0.72) if compact else UITheme.PANEL_LIGHT
	add_theme_stylebox_override("panel", UITheme.box(bg, border, 2 if _ready else 1, 6, 6 if compact else 10))
	if not compact:
		_reward.text = SquireErrands.reward_text(step) + "  " + ("Done!" if _ready else "%d/%d" % [have, step[2]])
		_claim.disabled = not _ready


func _process(delta: float) -> void:
	if not compact:
		return
	# A ready errand pulses gold so it catches the eye over the battle.
	_glow = _glow + delta * 4.0 if _ready else 0.0
	self_modulate = Color(1, 1, 1).lerp(Color(1.35, 1.2, 0.8), (sin(_glow) * 0.5 + 0.5) if _ready else 0.0)


func _gui_input(event: InputEvent) -> void:
	if compact and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _ready:
			Game.claim_errand()
		else:
			Sound.play("deny")
