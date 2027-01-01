class_name FiresideTalk
extends Control
## Last Light as a talk with Alistair, in the grass below the camp's fire: a hello, each question (Fireside) with its five answers
## and a word back, a note, and what it pays. The questions are on a panel made like the pop-ups, over the camp but not dimming it; a
## hello and small talk are only a bubble, like Vesper's on the road (VesperSays). Between questions a tap anywhere goes on. "Later", or leaving the camp, keeps what
## was picked and written until the game closes. Once the evening's done, taps on the owl bring small talk (chat).

signal spoke(anim: String) ## It says something, moving like this (Owl.play).
signal book_taken ## Its words about the book are over, and the book can be opened.
signal ended ## The questions are over or put off.

const WIDTH := 696.0 ## A phone's, on wider screens too.
const EDGE := 12.0 ## The least room at its sides.
const GAP := 14
const PAD := 14 ## Inside the bubble.
const FACE := Rect2(14, 15, 36, 36) ## Its head in the first frame of its sheet, in art pixels...
const HATS := ["new_year", "easter", "midsummer", "halloween", "christmas"] ## ...the outfits with a hat on it...
const HAT_ROOM := 9 ## ...which looks this much higher...
const FACE_SCALE := 3 ## ...and screen pixels for each.
const SOCKET_PAD := 9
const FACE_GAP := 16
const ROWS := 3
const TEXT_SIZE := 24
const ANSWER := 84.0 ## Height of an answer: a thumb's.
const NOTE := 124.0
const LETTERS := 45.0 ## Characters a second as it speaks.
const READING := 14.0 ## The same for a slow reader...
const LINGER := 5.0 ## ...and the seconds small talk stays after that.

var top := 0.0 ## Where the grass begins; the talk moves up from there when it needs the room...
var bottom := 0.0 ## ...as what small talk must stay above does.
var keyboard := -1.0 ## The on-screen keyboard's height in canvas pixels; tests and screenshots set it.
var step := "" ## "" (silent), "hello", "ask", "reply", "note", "chat" or "book".
var day := ""
var answers := {}
var speech: Label
var note: TextEdit
var finish: Button
var back: Button
var later: Button
var row: HBoxContainer ## The five answers.
var _panel := PanelContainer.new()
var _band: PanelContainer ## The title, Back and Later.
var _socket: PanelContainer
var _face := AtlasTexture.new()
var _about: Label ## The question's own name and number.
var _more: Label ## "Tap to go on".
var _ending: VBoxContainer
var _book: Array = [] ## What it has still to say about the book.
var _i := 0 ## The question.
var _lines := {} ## Question -> how it was asked, for going back.
var _typed := 0.0
var _left := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "FiresideTalk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE # a tap on it goes on, as one beside it does
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", GAP)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	box.add_child(_build_band())
	box.add_child(_build_words())
	row = HBoxContainer.new()
	row.name = "Answers"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	box.add_child(_build_ending())
	visible = false
	visibility_changed.connect(func():
		if is_talking() and not is_visible_in_tree(): # off to another page
			if step != "book":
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
	var going_on: bool = Fireside.draft.get("day") == day and not Fireside.draft["answers"].is_empty()
	if Fireside.draft.get("day") == day:
		answers = Fireside.draft["answers"].duplicate()
		note.text = Fireside.draft["note"]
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
	elif _book.is_empty(): # step "book"
		_close()
		ended.emit()
		book_taken.emit()
	else:
		_enter("book", _book.pop_front())


func go_back() -> void:
	match step:
		"reply":
			_ask(_i)
		"ask":
			_ask(maxi(_i - 1, 0))
		"note":
			_ask(Fireside.QUESTIONS.size() - 1)


## The phone's back button: the talk's own Back, or Later where there's none.
func step_back() -> void:
	if step == "book":
		_close()
		ended.emit()
	elif back.visible:
		go_back()
	else:
		put_off()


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
	Fireside.draft = {}
	note.release_focus()
	Game.finish_fireside(day, answers, note.text)
	_small_talk(Alistair.goodnight(Game.state, answers, _rng))
	ended.emit()


func _keep() -> void:
	Fireside.draft = {"day": day, "answers": answers.duplicate(), "note": note.text}


# --- The book ---------------------------------------------------------------------------

## It hands over the book with these `lines` (Alistair.give_book), a tap each.
func give(lines: Array) -> void:
	_book = lines
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	Sound.play("hoot")
	_enter("book", _book.pop_front())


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

## Its face in what it wears today.
func _dress() -> void:
	_face.atlas = Wardrobe.sheet(Wardrobe.ALISTAIR)
	_face.region = Rect2(FACE.position - Vector2(0, HAT_ROOM if Wardrobe.worn(Wardrobe.ALISTAIR) in HATS else 0), FACE.size)


func _enter(to: String, line: Dictionary) -> void:
	step = to
	_dress()
	speech.text = line["text"]
	_typed = 0.0
	_type(0.0)
	var asked := step in ["ask", "reply"]
	_about.text = "%s · %d of %d" % [Fireside.QUESTIONS[_i][1], _i + 1, Fireside.QUESTIONS.size()] if asked else ""
	row.visible = asked
	if asked:
		_show_answers()
	_ending.visible = step == "note"
	var asking := asked or step == "note"
	_band.visible = asking
	_panel.add_theme_stylebox_override("panel", _wall() if asking else UITheme.box(Shopkeeper.BUBBLE, UITheme.GOLD.darkened(0.4), 1, 6, PAD))
	_socket.add_theme_stylebox_override("panel", UITheme.piece("socket", SOCKET_PAD) if asking else _bare())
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


## An answer: an iron plate, raised with gold trim once picked, like the page tabs.
func _answer(value: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(100, ANSWER)
	b.add_theme_font_size_override("font_size", TEXT_SIZE)
	for state in [["normal", "button"], ["hover", "button_hover"], ["pressed", "page_tab_on"], ["hover_pressed", "page_tab_on"]]:
		b.add_theme_stylebox_override(state[0], UITheme.piece(state[1], 6))
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_color_override("font_%s_color" % state, UITheme.GOLD)
	b.pressed.connect(func():
		Sound.play("click")
		pick(value))
	return b


## The pop-ups' stone wall in its iron frame.
static func _wall() -> StyleBoxTexture:
	var sb := UITheme.piece("dialog", UITheme.DIALOG_PAD)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


## The bubble has no socket, but its words stand where the panel's do.
static func _bare() -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(0)
	return sb


## The pop-ups' title band, with Back and Later at its ends.
func _build_band() -> PanelContainer:
	_band = UITheme.title_band("Last Light")
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ends := HBoxContainer.new()
	ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(ends)
	back = _end_button("Back", "< Back", go_back)
	ends.add_child(back)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ends.add_child(space)
	later = _end_button("Later", "Later", put_off)
	ends.add_child(later)
	return _band


## A small sunken plate, as the Shop's way back to the camp is. It takes taps over the band's full height.
func _end_button(id: String, text: String, action: Callable) -> Button:
	var b := UITheme.button(text, 22)
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "PageTab"
	b.custom_minimum_size = Vector2(PageHeader.TAB_WIDTH, 58)
	var plate := Panel.new()
	plate.show_behind_parent = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UITheme.piece("page_tab", 0))
	b.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_top = 3
	plate.offset_bottom = -3
	b.pressed.connect(action)
	return b


## Its face, and what it says beside it.
func _build_words() -> HBoxContainer:
	var words := HBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", FACE_GAP)
	_socket = PanelContainer.new()
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var face := TextureRect.new()
	face.texture = _face
	_dress()
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.custom_minimum_size = FACE.size * FACE_SCALE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_socket.add_child(face)
	words.add_child(_socket)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(box)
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
	return words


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
	finish.custom_minimum_size = Vector2(240, 68)
	finish.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	finish.pressed.connect(_finish)
	_ending.add_child(finish)
	return _ending


## What it pays, as icons with amounts, and the rest.
func _pay() -> Control:
	var slab := PanelContainer.new()
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.add_theme_stylebox_override("panel", UITheme.row(PAD, UITheme.GOLD, 0.12))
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


## Whether a line fits beside its face on the panel, which has less room than the bubble.
static func fits(text: String) -> bool:
	var p := TextParagraph.new()
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.width = _words_width(WIDTH, UITheme.DIALOG_PAD, SOCKET_PAD)
	p.add_string(text, UITheme.font("body"), TEXT_SIZE)
	return p.get_line_count() <= ROWS


static func _words_width(width: float, pad: float, socket: float) -> float:
	return width - 2.0 * pad - FACE.size.x * FACE_SCALE - 2.0 * socket - FACE_GAP


## In the grass below the fire; higher when the screen's end, the on-screen keyboard or the camp's button needs the room.
func _place() -> void:
	var width := minf(size.x - 2.0 * EDGE, WIDTH)
	speech.custom_minimum_size.x = _words_width(width, UITheme.DIALOG_PAD, SOCKET_PAD) if _band.visible else _words_width(width, PAD, 0.0)
	var need := _panel.get_combined_minimum_size()
	_panel.size = Vector2(width, need.y)
	var low := bottom if step == "chat" and bottom > 0.0 else size.y - 6.0
	if step == "note":
		low = minf(low, _above_keyboard())
	_panel.position = Vector2(roundf((size.x - width) / 2.0), roundf(minf(top, low - need.y)))


## Where the on-screen keyboard's top edge is, in this control's pixels. With it up only the note itself has to be clear of it.
func _above_keyboard() -> float:
	var canvas := get_viewport_rect().size.y
	var up := keyboard
	if up < 0.0:
		up = DisplayServer.virtual_keyboard_get_height() * canvas / maxf(DisplayServer.window_get_size().y, 1.0) \
			if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	if up <= 0.0:
		return INF
	var below := _panel.get_combined_minimum_size().y - (note.get_global_rect().end.y - _panel.global_position.y)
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
	_more.visible = step in ["hello", "reply", "book"]
	_more.modulate.a = 1.0 if speech.visible_ratio >= 1.0 else 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		go_on()
