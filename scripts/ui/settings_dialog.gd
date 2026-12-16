class_name SettingsDialog
extends AcceptDialog
## Settings popup (the ⚙ button in the top bar): sound, game automation and reminders.

var _hour := OptionButton.new()
var _note: Label
var _allow: Button


static func open(parent: Node) -> SettingsDialog:
	var d := SettingsDialog.new()
	parent.add_child(d)
	d._setup()
	d.popup_centered(Vector2i(620, 0))
	return d


func _setup() -> void:
	title = "Settings"
	ok_button_text = "Done"
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var s := Game.state.settings

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	box.add_child(UITheme.label("Sound", 20, UITheme.DIM))
	box.add_child(_slider("Music", "music_vol"))
	box.add_child(_slider("Effects", "sfx_vol"))

	box.add_child(UITheme.label("Battle", 20, UITheme.DIM))
	box.add_child(_toggle("Auto-equip better gear", "auto_equip"))
	box.add_child(_toggle("Retry bosses automatically", "auto_boss"))

	box.add_child(UITheme.label("Reminders", 20, UITheme.DIM))
	box.add_child(_toggle("Evening check-in", "remind_evening"))
	var hour_row := HBoxContainer.new()
	hour_row.add_child(UITheme.label("Remind me at", 22))
	for h in Reminders.HOURS:
		_hour.add_item(_hour_text(h))
	_hour.selected = maxi(Reminders.HOURS.find(int(s.get("remind_hour", 20))), 0)
	_hour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hour.custom_minimum_size = Vector2(0, 52)
	_hour.item_selected.connect(func(i): _store("remind_hour", Reminders.HOURS[i]))
	hour_row.add_child(_hour)
	box.add_child(hour_row)
	box.add_child(_toggle("\"Your pack is full\" (offline loot capped)", "remind_loot"))

	_note = UITheme.label("", 18, UITheme.DIM)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(560, 0)
	box.add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_allow = UITheme.button("Allow notifications", 20)
	_allow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_allow.pressed.connect(func(): Notifier.request_permission())
	row.add_child(_allow)
	var test := UITheme.button("Send a test", 20)
	test.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test.visible = Notifier.available()
	test.pressed.connect(func(): Notifier.test())
	row.add_child(test)
	_refresh()


func _slider(text: String, key: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UITheme.label(text, 22)
	l.custom_minimum_size = Vector2(110, 0)
	row.add_child(l)
	var slider := HSlider.new()
	slider.name = key
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = float(Game.state.settings.get(key, 70))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 40)
	var value := UITheme.label("", 20, UITheme.DIM)
	value.custom_minimum_size = Vector2(70, 0)
	value.text = _vol_text(slider.value)
	slider.value_changed.connect(func(v: float):
		value.text = _vol_text(v)
		_store(key, int(v))
		Sound.apply_volumes()
		if key == "sfx_vol":
			Sound.play("upgrade"))
	row.add_child(slider)
	row.add_child(value)
	return row


static func _vol_text(v: float) -> String:
	return "Off" if v <= 0 else "%d%%" % int(v)


func _toggle(text: String, key: String) -> CheckButton:
	var t := CheckButton.new()
	t.text = text
	t.add_theme_font_size_override("font_size", 22)
	t.button_pressed = bool(Game.state.settings.get(key, true))
	t.toggled.connect(func(on: bool):
		_store(key, on)
		if on and key.begins_with("remind_"):
			Notifier.request_permission())
	return t


func _store(key: String, value: Variant) -> void:
	Game.state.settings[key] = value # saved with the game (autosave, or when the app is closed)
	_refresh()


func _refresh() -> void:
	var s := Game.state.settings
	_hour.disabled = not s.get("remind_evening", true)
	if not Notifier.available():
		_note.text = "Reminders arrive as phone notifications in the Android app. They skip tonight once the daily chest is earned."
		_allow.visible = false
	elif not Notifier.has_permission():
		_note.text = "Notifications are off for Knightly Tasks. Allow them to get reminders."
		_allow.visible = true
	else:
		_note.text = "Tonight's check-in is skipped once the daily chest is earned."
		_allow.visible = false


static func _hour_text(h: int) -> String:
	return "%d %s" % [h - 12 if h > 12 else h, "PM" if h >= 12 else "AM"]


func _notification(what: int) -> void:
	# Returning from the system permission prompt.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _note != null:
		_refresh()
