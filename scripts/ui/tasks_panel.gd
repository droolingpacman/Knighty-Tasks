class_name TasksPanel
extends VBoxContainer
## "Tasks" tab placeholder until the real-life task logger (Milestone 1) is
## built. Shows which resource each task category will earn, plus a clearly
## marked testing button for trying gear progression now.

const CATEGORIES := [
	["heart", "Care", "Hearts", "pets, family, friends"],
	["ingot", "Chores", "Ingots", "dishes, laundry, errands"],
	["scroll", "Work", "Scrolls", "job, study, projects"],
	["crystal", "Health", "Crystals", "exercise, sleep, meds"],
	["star", "Personal", "Stars", "hobbies, reading, self-care"],
]


func _ready() -> void:
	name = "Tasks"
	add_theme_constant_override("separation", 10)
	var title := UITheme.label("Real-life tasks power up your knight", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var note := UITheme.label("The daily checklist and calendar journal are the next milestone. Each task category earns its own resource:", 19, UITheme.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	for c in CATEGORIES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/sprites/icons/%s.png" % c[0])
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var l := UITheme.label("%s → %s   (%s)" % [c[1], c[2], c[3]], 20)
		row.add_child(l)
		add_child(row)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(spacer)
	var test := UITheme.button("[Testing] Pretend I did 5 tasks: +30★ +40 Ingots", 20)
	test.custom_minimum_size = Vector2(0, 60)
	test.pressed.connect(_grant_test)
	add_child(test)
	var reset := UITheme.button("[Testing] Reset progress", 18)
	reset.custom_minimum_size = Vector2(0, 48)
	reset.pressed.connect(_confirm_reset)
	add_child(reset)


func _grant_test() -> void:
	Game.state.currencies["stars"] += 30
	Game.state.currencies["ingots"] += 40
	Game.changed.emit()


func _confirm_reset() -> void:
	var d := ConfirmationDialog.new()
	d.dialog_text = "Wipe all progress and start over?"
	d.confirmed.connect(Game.reset_game)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()
