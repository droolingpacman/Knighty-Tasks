class_name FormPicker
extends AcceptDialog
## The pop-up a Form's slot opens (TechniquesPanel): the row's three Forms, one of each path, and what each does. A tap picks
## one and closes it. A row that isn't open yet can be read all the same.

signal picked(id: String)

const TEXT_WIDTH := 480

var _heading: Label
var _about: Label
var _list: VBoxContainer
var _scrim: Scrim


func _init() -> void:
	ok_button_text = "Close"
	exclusive = false
	transient = true
	var box := UITheme.frame_dialog(self)
	_scrim = Scrim.attach(self, true)
	var band := UITheme.title_band("Forms")
	_heading = band.get_child(0)
	box.add_child(band)
	_about = UITheme.label("", 22, UITheme.DIM)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_about)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	box.add_child(_list)


## Shows a row's Forms for the Farming set or the Bosses set.
func open(row: int, boss: bool) -> void:
	var s := Game.state
	var unlocked := Techniques.row_open(s, row)
	_heading.text = "%s Form %d" % ["Bosses" if boss else "Farming", row + 1]
	_about.text = "Pick one. You can change it any time." if unlocked else Techniques.row_needs(s, row)
	for old in _list.get_children():
		old.free()
	for id in Forms.ids_in_row(row):
		_list.add_child(_choice(id, unlocked, Forms.picked(s, row, boss) == id))
	reset_size()
	popup_centered(Vector2i(DetailDialog.WIDTH, 0))


func _choice(id: String, unlocked: bool, current: bool) -> Control:
	var color: Color = Techniques.color(id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, UITheme.GOLD, 3, 8, 12) if current else UITheme.row(15, color, 0.06))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", UpgradeRow.framed(color))
	frame.add_child(UpgradeRow.pixel_picture(Techniques.icon(id), 96))
	row.add_child(frame)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	row.add_child(text)
	var top := HBoxContainer.new()
	text.add_child(top)
	var title := UITheme.label(Forms.LIST[id]["name"], 26, color.lightened(0.2))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if current:
		top.add_child(UITheme.label("In use", 22, UITheme.GOLD))
	var does := UITheme.label(Forms.text(id), 22)
	does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	does.custom_minimum_size = Vector2(TEXT_WIDTH - 30, 0)
	text.add_child(does)
	if unlocked and not current:
		var tap := Button.new() # over the whole of it
		tap.name = id
		tap.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		tap.pressed.connect(func():
			hide()
			picked.emit(id))
		panel.add_child(tap)
	return panel
