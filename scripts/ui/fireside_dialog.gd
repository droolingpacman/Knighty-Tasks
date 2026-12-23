class_name FiresideDialog
extends AcceptDialog
## An evening's Last Light, read again: its answers and note. They're given in the talk at the camp (FiresideTalk).

const WIDTH := 640.0
const PAD := 16


static func open(parent: Node, day: String) -> FiresideDialog:
	var d := FiresideDialog.new()
	parent.add_child(d)
	d._setup(day)
	d.popup_centered()
	return d


## The last one's. Null if there are none.
static func open_latest(parent: Node) -> FiresideDialog:
	return open(parent, Game.journal.firesides.keys().max()) if not Game.journal.firesides.is_empty() else null


func _setup(day: String) -> void:
	ok_button_text = "Close"
	var box := UITheme.frame_dialog(self, "Last Light")
	box.custom_minimum_size.x = WIDTH
	box.add_child(_wrapped("%s, %s %d" % [LedgerPanel._weekday_name(DayKey.weekday(day)),
		LedgerPanel._month_name(day.substr(5, 2).to_int()), day.substr(8, 2).to_int()], UITheme.DIM))
	_show_answers(box, Game.journal.firesides[day])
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
