class_name FiresideDialog
extends ConfirmationDialog
## Last Light (see Fireside): six questions with one tap each, a note, and what it pays. For a day that has
## one already it shows the answers instead. "Later" keeps what was picked and written until the game closes.

const WIDTH := 640.0
const PAD := 16
const CHOICE := 56.0 ## Height of an answer.
const NOTE := 124.0

static var _draft := {} ## {"day", "answers", "note"} of a Fireside put off.

var day := ""
var answers := {}
var note: TextEdit ## Null when only showing.
var keyboard := -1.0 ## The on-screen keyboard's height in canvas pixels; tests and screenshots set it.
var _rest_y := 0


static func open(parent: Node, for_day: String) -> FiresideDialog:
	var d := FiresideDialog.new()
	d.day = for_day
	parent.add_child(d)
	d._setup()
	d.popup_centered()
	d._rest_y = d.position.y
	return d


## Tonight's Last Light if it can be done now, else the last one's answers. Null if there are none.
static func open_latest(parent: Node) -> FiresideDialog:
	var at := Vesper.now()
	if Fireside.is_open(Game.journal, at["day"], at["hour"]):
		return open(parent, at["day"])
	return open(parent, Game.journal.firesides.keys().max()) if not Game.journal.firesides.is_empty() else null # after midnight, last evening's


func _setup() -> void:
	var done: bool = Game.journal.firesides.has(day)
	ok_button_text = "Close" if done else "Finish"
	cancel_button_text = "Later"
	get_cancel_button().visible = not done
	var box := UITheme.frame_dialog(self, "Last Light")
	box.custom_minimum_size.x = WIDTH
	box.add_child(_wrapped("%s, %s %d" % [LedgerPanel._weekday_name(DayKey.weekday(day)),
		LedgerPanel._month_name(day.substr(5, 2).to_int()), day.substr(8, 2).to_int()] if done
		else "The day's march is over. Sit a while: how was it?", UITheme.DIM))
	if done:
		_show_answers(box, Game.journal.firesides[day])
	else:
		_ask(box)
	visibility_changed.connect(func():
		if not visible:
			queue_free())


func _wrapped(text: String, color := UITheme.TEXT) -> Label:
	var l := UITheme.label(text, 22, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - PAD * 2 # or it's first measured 1 px wide, and tall
	return l


func _show_answers(box: VBoxContainer, entry: Dictionary) -> void:
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", UITheme.row(PAD))
	box.add_child(slab)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	slab.add_child(lines)
	for q in Fireside.QUESTIONS:
		var answer := Fireside.answer_text(entry, q[0])
		if answer == "":
			continue
		var row := HBoxContainer.new()
		lines.add_child(row)
		var ask := UITheme.label(q[1], 24, UITheme.DIM)
		ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ask)
		row.add_child(UITheme.label(answer, 24))
	var text = entry.get("note", "")
	if text is String and text != "":
		var scroll := ScrollContainer.new() # a long note must not push Close off the screen
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var l := _wrapped(text)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(l)
		box.add_child(scroll)
		var lines_high := UITheme.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - PAD * 2, 22).y
		scroll.custom_minimum_size.y = clampf(lines_high * 1.15 + 8.0, 40.0, 420.0)


func _ask(box: VBoxContainer) -> void:
	if _draft.get("day") == day:
		answers = _draft["answers"].duplicate()
	for q in Fireside.QUESTIONS:
		var part := VBoxContainer.new()
		part.add_theme_constant_override("separation", 4)
		box.add_child(part)
		part.add_child(UITheme.label(q[1], 22))
		var row := HBoxContainer.new()
		row.name = q[0]
		row.add_theme_constant_override("separation", 6)
		part.add_child(row)
		var group := ButtonGroup.new()
		for i in q[2].size():
			var b := _choice(q[2][i])
			b.button_group = group
			b.button_pressed = int(answers.get(q[0], 0)) == i + 1
			b.pressed.connect(func():
				answers[q[0]] = i + 1
				Sound.play("click")
				_refresh())
			row.add_child(b)
	note = TextEdit.new()
	note.placeholder_text = "What went well, or didn't? (optional)"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.custom_minimum_size.y = NOTE
	note.add_theme_font_size_override("font_size", 22)
	if _draft.get("day") == day:
		note.text = _draft["note"]
	box.add_child(note)
	box.add_child(_pay())
	confirmed.connect(func():
		_draft = {}
		Game.finish_fireside(day, answers, note.text))
	canceled.connect(func(): _draft = {"day": day, "answers": answers, "note": note.text})
	_refresh()


## An answer: a sunken plate, raised with gold trim once picked, like a page tab.
func _choice(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.0
	b.custom_minimum_size = Vector2((WIDTH - 24.0) / 5.0, CHOICE)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_constant_override("outline_size", 0)
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, UITheme.piece("page_tab", 4))
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, UITheme.piece("page_tab_on", 4))
		b.add_theme_color_override("font_%s_color" % state, UITheme.GOLD.lightened(0.35))
	return b


## What it pays, as icons with amounts, and the rest.
func _pay() -> Control:
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", UITheme.row(PAD))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	slab.add_child(lines)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	lines.add_child(row)
	var reward := Fireside.reward()
	for currency in reward:
		var icon := TextureRect.new()
		icon.texture = CurrencyChip.icon_of(currency)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		row.add_child(icon)
		var amount := UITheme.label("+%d" % reward[currency], 24)
		amount.custom_minimum_size.x = 64
		row.add_child(amount)
	var rest := UITheme.label("Rested: +%d%% Gold and EXP for %d hours" % [roundi(Fireside.REST_BONUS * 100.0),
		Fireside.REST_SECONDS / 3600], 22, UITheme.GOLD)
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(rest)
	return slab


func _refresh() -> void:
	get_ok_button().disabled = not Fireside.is_complete(answers)


## The note is at the bottom, where the on-screen keyboard comes up: the pop-up moves up to stay clear of it.
func _process(_delta: float) -> void:
	if note == null or not visible:
		return
	var canvas := get_parent().get_viewport().get_visible_rect().size.y
	var up := keyboard
	if up < 0.0:
		up = DisplayServer.virtual_keyboard_get_height() * canvas / maxf(DisplayServer.window_get_size().y, 1.0) \
			if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	var y := mini(_rest_y, int(canvas - up) - size.y) if up > 0.0 else _rest_y
	if position.y != y:
		position.y = y
