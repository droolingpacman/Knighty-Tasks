class_name FiresideTalk
extends Control
## Last Light as a talk with Alistair, in the grass below the camp's fire: a hello, each question (Fireside) with its five answers
## and a word back, a note, and what it pays. Between questions a tap anywhere goes on. "Later", or leaving the camp, keeps what
## was picked and written until the game closes. Once the evening's done, taps on the owl bring small talk (chat).

signal spoke(anim: String) ## It says something, moving like this (Owl.play).
signal ended ## The questions are over or put off.

const WIDEST := 760.0
const SIDE := 20.0
const GAP := 10
const PAD := 14
const ROWS := 2
const TEXT_SIZE := 24
const ANSWER := 84.0 ## Height of an answer: a thumb's.
const NOTE := 124.0
const LETTERS := 45.0 ## Characters a second as it speaks.
const READING := 14.0 ## The same for a slow reader...
const LINGER := 5.0 ## ...and the seconds small talk stays after that.

static var _draft := {} ## {"day", "answers", "note"} of a talk put off.

var top := 0.0 ## Where the grass begins; the talk moves up from there when it needs the room...
var bottom := 0.0 ## ...as what small talk must stay above does.
var keyboard := -1.0 ## The on-screen keyboard's height in canvas pixels; tests and screenshots set it.
var step := "" ## "" (silent), "hello", "ask", "reply", "note" or "chat".
var day := ""
var answers := {}
var speech: Label
var note: TextEdit
var finish: Button
var back: Button
var later: Button
var row: HBoxContainer ## The five answers.
var _stack := VBoxContainer.new()
var _about: Label ## The question's own name and number.
var _more: Label ## "Tap to go on".
var _ending: VBoxContainer
var _foot: HBoxContainer
var _i := 0 ## The question.
var _lines := {} ## Question -> how it was asked, for going back.
var _typed := 0.0
var _left := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "FiresideTalk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_stack.add_theme_constant_override("separation", GAP)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)
	_stack.add_child(_build_bubble())
	row = HBoxContainer.new()
	row.name = "Answers"
	row.add_theme_constant_override("separation", 8)
	_stack.add_child(row)
	_stack.add_child(_build_ending())
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 60)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(_foot)
	back = _quiet_button("Back", go_back)
	later = _quiet_button("Later", put_off)
	visible = false
	visibility_changed.connect(func():
		if is_talking() and not is_visible_in_tree(): # off to another page
			_keep()
			_close())


func is_talking() -> bool:
	return step not in ["", "chat"]


# --- The evening's questions ----------------------------------------------------------

## Begins the talk for `for_day`, or goes on with it.
func start(for_day: String, cat := false) -> void:
	day = for_day
	answers = {}
	note.text = ""
	_lines = {}
	var going_on: bool = _draft.get("day") == day and not _draft["answers"].is_empty()
	if _draft.get("day") == day:
		answers = _draft["answers"].duplicate()
		note.text = _draft["note"]
	_i = 0
	while _i < Fireside.QUESTIONS.size() and answers.has(Fireside.QUESTIONS[_i][0]):
		_i += 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	Sound.play("hoot")
	_enter("hello", Alistair.resume(Game.state, _rng) if going_on else Alistair.hello(Game.state, Game.journal, Vesper.now(), cat, _rng))


## A tap: the whole line at once if it's still being said, else on to what's next.
func go_on() -> void:
	if speech.visible_ratio < 1.0:
		_typed = speech.text.length()
		_type(0.0)
	elif step == "hello":
		_ask(_i)
	elif step == "reply":
		_ask(_i + 1)


func go_back() -> void:
	match step:
		"reply":
			_ask(_i)
		"ask":
			_ask(maxi(_i - 1, 0))
		"note":
			_ask(Fireside.QUESTIONS.size() - 1)


func put_off() -> void:
	_keep()
	_small_talk(Alistair.later(Game.state, _rng))
	ended.emit()


func pick(answer: int) -> void:
	var id: String = Fireside.QUESTIONS[_i][0]
	answers[id] = answer
	_enter("reply", Alistair.reply(Game.state, id, answer, _rng))


func _ask(i: int) -> void:
	_i = i
	if i >= Fireside.QUESTIONS.size():
		_enter("note", Alistair.ask_note(Game.state, _rng))
		return
	var id: String = Fireside.QUESTIONS[i][0]
	if not _lines.has(id):
		_lines[id] = Alistair.ask(Game.state, id, _rng)
	_enter("ask", _lines[id])


func _finish() -> void:
	_draft = {}
	note.release_focus()
	Game.finish_fireside(day, answers, note.text)
	_small_talk(Alistair.goodnight(Game.state, answers, _rng))
	ended.emit()


func _keep() -> void:
	_draft = {"day": day, "answers": answers.duplicate(), "note": note.text}


# --- Small talk -------------------------------------------------------------------------

func chat() -> void:
	_small_talk(Alistair.chat(Game.state, _rng))


## Ends small talk.
func hush() -> void:
	if step == "chat":
		_close()


func _small_talk(line: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE # the camp's own buttons work under it
	visible = true
	_enter("chat", line)
	_left = line["text"].length() / READING + LINGER


func _close() -> void:
	step = ""
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- On screen --------------------------------------------------------------------------

func _enter(to: String, line: Dictionary) -> void:
	step = to
	speech.text = line["text"]
	_typed = 0.0
	_type(0.0)
	var asked := step in ["ask", "reply"]
	_about.text = "%s  %d/%d" % [Fireside.QUESTIONS[_i][1], _i + 1, Fireside.QUESTIONS.size()] if asked else ""
	row.visible = asked
	if asked:
		_show_answers()
	_ending.visible = step == "note"
	_foot.visible = is_talking()
	back.visible = step in ["reply", "note"] or (step == "ask" and _i > 0)
	finish.disabled = not Fireside.is_complete(answers)
	_place()
	spoke.emit(line["anim"])


## The five answers. After a pick the others step back, and any can still be tapped after Back.
func _show_answers() -> void:
	var words: Array = Fireside.QUESTIONS[_i][2]
	while row.get_child_count() < words.size():
		row.add_child(_answer(row.get_child_count() + 1))
	var picked := int(answers.get(Fireside.QUESTIONS[_i][0], 0))
	for k in row.get_child_count():
		var b: Button = row.get_child(k)
		b.text = words[k]
		b.set_pressed_no_signal(k + 1 == picked)
		b.modulate.a = 0.35 if step == "reply" and k + 1 != picked else 1.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if step == "reply" else Control.MOUSE_FILTER_STOP # a tap there goes on


## An answer: a small dark plate like the owl's own words, gold once picked.
func _answer(value: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(100, ANSWER)
	b.clip_text = false
	b.add_theme_font_size_override("font_size", TEXT_SIZE)
	b.add_theme_constant_override("outline_size", 0)
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, UITheme.box(Shopkeeper.BUBBLE, UITheme.GOLD.darkened(0.55), 1, 6, 4))
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, UITheme.box(Color("2b2114"), UITheme.GOLD, 1, 6, 4))
		b.add_theme_color_override("font_%s_color" % state, UITheme.GOLD.lightened(0.35))
	b.pressed.connect(func():
		Sound.play("click")
		pick(value))
	return b


func _build_bubble() -> PanelContainer:
	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_theme_stylebox_override("panel", UITheme.box(Shopkeeper.BUBBLE, UITheme.GOLD.darkened(0.4), 1, 6, PAD))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	var who := UITheme.label("Alistair", TEXT_SIZE, UITheme.GOLD)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	_about = UITheme.label("", 22, UITheme.DIM)
	head.add_child(_about)
	_more = UITheme.label(" ▾", 22, UITheme.GOLD)
	head.add_child(_more)
	speech = UITheme.label("", TEXT_SIZE)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size.y = ROWS * UITheme.font("body").get_height(TEXT_SIZE) + (ROWS - 1) * 3
	box.add_child(speech)
	return bubble


## The note, what the evening pays, and Finish.
func _build_ending() -> VBoxContainer:
	_ending = VBoxContainer.new()
	_ending.add_theme_constant_override("separation", GAP)
	_ending.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note = TextEdit.new()
	note.placeholder_text = "What went well, or didn't? (optional)"
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.custom_minimum_size.y = NOTE
	note.add_theme_font_size_override("font_size", 22)
	_ending.add_child(note)
	_ending.add_child(_pay())
	finish = UITheme.accent(UITheme.button("Finish", 26))
	finish.name = "Finish"
	finish.custom_minimum_size = Vector2(240, 72)
	finish.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	finish.pressed.connect(_finish)
	_ending.add_child(finish)
	return _ending


## What it pays, as icons with amounts, and the rest.
func _pay() -> Control:
	var slab := PanelContainer.new()
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.add_theme_stylebox_override("panel", UITheme.box(Shopkeeper.BUBBLE, UITheme.GOLD.darkened(0.55), 1, 6, PAD))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	slab.add_child(lines)
	var coins := HBoxContainer.new()
	coins.alignment = BoxContainer.ALIGNMENT_CENTER
	coins.add_theme_constant_override("separation", 8)
	lines.add_child(coins)
	var reward := Fireside.reward()
	for currency in reward:
		var icon := TextureRect.new()
		icon.texture = CurrencyChip.icon_of(currency)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		coins.add_child(icon)
		var amount := UITheme.label("+%d" % reward[currency], 24)
		amount.custom_minimum_size.x = 64
		coins.add_child(amount)
	var rest := UITheme.label("Rested: +%d%% Gold and EXP for %d hours" % [roundi(Fireside.REST_BONUS * 100.0),
		Fireside.REST_SECONDS / 3600], 22, UITheme.GOLD)
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(rest)
	return slab


## A button that's only its word.
func _quiet_button(text: String, action: Callable) -> Button:
	var b := UITheme.button(text, TEXT_SIZE)
	b.name = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 56)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", UITheme.TEXT)
	b.add_theme_color_override("font_outline_color", Color("0b0c10"))
	b.add_theme_constant_override("outline_size", 8)
	b.pressed.connect(action)
	_foot.add_child(b)
	return b


## Whether a line fits the bubble on a phone's 720 px canvas, the narrowest.
static func fits(text: String) -> bool:
	var p := TextParagraph.new()
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.width = ScreenFit.BASE.x - 2.0 * (SIDE + PAD)
	p.add_string(text, UITheme.font("body"), TEXT_SIZE)
	return p.get_line_count() <= ROWS


## In the grass below the fire; higher when the screen's end, the on-screen keyboard or the camp's button needs the room.
func _place() -> void:
	var width := minf(size.x - 2.0 * SIDE, WIDEST)
	speech.custom_minimum_size.x = width - 2.0 * PAD
	var need := _stack.get_combined_minimum_size()
	_stack.size = Vector2(width, need.y)
	var low := bottom if step == "chat" and bottom > 0.0 else size.y - 6.0
	if step == "note":
		low = minf(low, _above_keyboard())
	_stack.position = Vector2(roundf((size.x - width) / 2.0), roundf(minf(top, low - need.y)))


## Where the on-screen keyboard's top edge is, in this control's pixels. With it up only the note itself has to be clear of it.
func _above_keyboard() -> float:
	var canvas := get_viewport_rect().size.y
	var up := keyboard
	if up < 0.0:
		up = DisplayServer.virtual_keyboard_get_height() * canvas / maxf(DisplayServer.window_get_size().y, 1.0) \
			if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	if up <= 0.0:
		return INF
	var below := _stack.get_combined_minimum_size().y - (note.get_global_rect().end.y - _stack.global_position.y)
	return canvas - up - global_position.y - GAP + below


func _process(delta: float) -> void:
	if step == "":
		return
	_type(delta)
	_place()
	if step == "chat":
		_left -= delta
		if _left <= 0.0:
			_close()


func _type(delta: float) -> void:
	_typed += delta * LETTERS
	speech.visible_ratio = minf(1.0, _typed / maxf(1.0, speech.text.length()))
	_more.visible = step in ["hello", "reply"]
	_more.modulate.a = 1.0 if speech.visible_ratio >= 1.0 else 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		go_on()
