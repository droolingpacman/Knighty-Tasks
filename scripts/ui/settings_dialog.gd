class_name SettingsDialog
extends AcceptDialog
## Settings popup (in the top bar's menu): sound, game automation, reminders,
## backups, updates, and developer mode (which offers the Cheats menu).

const GROUP := "settings_dialog" ## Game asks whether one is open.

var _hour := OptionButton.new()
var _channel := OptionButton.new()
var _update_note: Label
var _update_button: Button
var _client: UpdateClient
var _plan := {} ## The last Updates.plan() result, with "manifest" and "channel".
var _stage := "check" ## Update button: "check", "download", "busy", "restart", "install".
var _note: Label
var _allow: Button
var _cheats: Button


static func open(parent: Node) -> SettingsDialog:
	var d := SettingsDialog.new()
	parent.add_child(d)
	d._setup()
	d.popup_centered(Vector2i(620, 0))
	return d


func _setup() -> void:
	add_to_group(GROUP)
	ok_button_text = "Done"
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var s := Game.state.settings

	var frame := UITheme.frame_dialog(self, "Settings")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 860)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)

	_section(box, "Sound")
	box.add_child(_slider("Music", "music_vol"))
	box.add_child(_slider("Effects", "sfx_vol"))

	_section(box, "Battle")
	box.add_child(_toggle("Auto-equip better gear", "auto_equip"))
	box.add_child(_toggle("Challenge bosses automatically", "auto_boss"))

	_section(box, "Display")
	box.add_child(_toggle("Battery saver", "battery_saver", false))
	var saver := UITheme.label("Draws at most %d frames a second. On a faster screen it saves power, but scrolling is less smooth." % Game.SAVER_FPS, 18, UITheme.DIM)
	saver.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	saver.custom_minimum_size = Vector2(560, 0)
	box.add_child(saver)

	_section(box, "Reminders")
	box.add_child(_toggle("Evening reminder", "remind_evening"))
	var hour_row := HBoxContainer.new()
	hour_row.add_theme_constant_override("separation", 14)
	hour_row.add_child(UITheme.label("Remind me at", 22))
	for h in Reminders.HOURS:
		_hour.add_item(_hour_text(h))
	_hour.selected = maxi(Reminders.HOURS.find(int(s.get("remind_hour", 20))), 0)
	_hour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hour.custom_minimum_size = Vector2(0, 84)
	_hour.item_selected.connect(func(i): _store("remind_hour", Reminders.HOURS[i]))
	hour_row.add_child(_hour)
	box.add_child(hour_row)
	box.add_child(_toggle("Tell me when offline loot is full", "remind_loot"))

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

	_section(box, "Backup")
	box.add_child(BackupBox.new())
	_add_updates(box)
	_add_developer(box)
	_refresh()


## A section's heading, with room above it (but for the first).
func _section(box: VBoxContainer, text: String) -> void:
	if box.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		box.add_child(gap)
	box.add_child(UITheme.title(text, 28))


## Settings › Developer: off by default; when on, the Cheats menu is offered.
func _add_developer(box: VBoxContainer) -> void:
	_section(box, "Developer")
	box.add_child(_toggle("Developer mode", "dev_mode", false))
	_cheats = UITheme.button("Cheats", 22)
	_cheats.custom_minimum_size = Vector2(300, 64)
	_cheats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cheats.pressed.connect(func(): CheatsDialog.open(self))
	box.add_child(_cheats)


## Settings › Updates: pick Stable or Test and pull new builds from GitHub.
func _add_updates(box: VBoxContainer) -> void:
	var s := Game.state.settings
	_client = Game.updater
	_client.checked.connect(_on_checked)
	_client.progress.connect(_on_progress)
	_client.done.connect(_on_downloaded)

	_section(box, "Updates")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UITheme.label("Channel", 22))
	for c in Updates.CHANNELS:
		_channel.add_item(Updates.CHANNEL_NAMES[c])
	_channel.selected = maxi(Updates.CHANNELS.find(s.get("update_channel", "stable")), 0)
	_channel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_channel.custom_minimum_size = Vector2(0, 84)
	_channel.item_selected.connect(func(i):
		_store("update_channel", Updates.CHANNELS[i])
		_set_plan({}))
	row.add_child(_channel)
	box.add_child(row)
	box.add_child(_toggle("Check for updates when the game starts", "update_check"))
	box.add_child(UITheme.label("Installed: " + Updates.describe(Boot.running), 20, UITheme.DIM))
	_update_note = UITheme.label("", 18, UITheme.DIM)
	_update_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_note.custom_minimum_size = Vector2(560, 0)
	box.add_child(_update_note)
	_update_button = UITheme.button("", 22)
	_update_button.custom_minimum_size = Vector2(300, 64)
	_update_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_update_button.pressed.connect(_on_update_pressed)
	box.add_child(_update_button)
	var known: Dictionary = Game.update_plan
	_set_plan(known if known.get("channel", "") == s.get("update_channel") else {})
	if _client.busy(): # started before Settings was last closed
		_show_busy()


## What the update button does next. It's crimson only when there's an update to act on.
func _set_stage(stage: String, text: String) -> void:
	_stage = stage
	_update_button.text = text
	_update_button.theme_type_variation = "" if stage in ["check", "busy"] else "AccentButton"


func _set_plan(plan: Dictionary) -> void:
	_plan = plan
	var test: bool = Game.state.settings.get("update_channel", "stable") == "test"
	var text := "Test: the newest work, which may be rough." if test else "Stable: finished builds."
	if Boot.pack_status == "rolled_back":
		text = "The last update didn't start, so the version before it is back. Your progress is safe."
	_set_stage("check", "Check for updates")
	_update_button.disabled = false
	_channel.disabled = false
	if not plan.is_empty():
		text = plan["text"]
		var notes := str(plan.get("manifest", {}).get("notes", ""))
		if plan["action"] != "none" and notes != "":
			text += "\n" + notes
		if plan["action"] == "pack":
			_set_stage("download", "Try it again" if plan.get("retry", false) else "Download update")
		elif plan["action"] == "apk":
			_set_stage("download", "Download app update")
	_update_note.text = text
	if UpdateClient.is_downloaded(plan.get("manifest", {}), Boot.apk, plan.get("action", "none")):
		if plan["action"] == "pack":
			_offer_restart()
		else:
			_offer_install("App update downloaded. Tap Install to put it on.")


func _on_update_pressed() -> void:
	match _stage:
		"check":
			_client.check(Game.state.settings.get("update_channel", "stable"))
			if _client.busy(): # else it couldn't start, and has said so
				_show_busy()
		"download":
			_client.download(_plan["manifest"], _plan["channel"], _plan["action"])
			if _client.busy():
				_show_busy()
		"restart":
			UpdateClient.restart(get_tree())
		"install":
			_update_note.text = UpdateClient.install_apk()


## A check or a download is under way. The channel stays put until it's done.
func _show_busy() -> void:
	_set_stage("busy", "Checking…")
	_update_button.disabled = true
	_channel.disabled = true
	if _client.downloading():
		_on_progress(_client.fraction)
		_update_note.text = "You can play on. It downloads while the game is open."


func _on_progress(fraction: float) -> void:
	_update_button.text = "Downloading… %d%%" % int(fraction * 100)


func _on_checked(plan: Dictionary) -> void:
	_set_plan(plan)


func _on_downloaded(ok: bool, text: String) -> void:
	_update_button.disabled = false
	_channel.disabled = false
	if not ok:
		_set_stage("check", "Check again") # not straight to the download: a newer build may have replaced the one it knew
		_update_note.text = text
	elif text == "restart":
		_offer_restart()
	else:
		_offer_install(UpdateClient.install_apk())


func _offer_restart() -> void:
	_set_stage("restart", "Restart now")
	_update_note.text = "Downloaded. If the game only closes, open it again."


func _offer_install(text: String) -> void:
	_set_stage("install", "Install")
	_update_note.text = text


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
	slider.custom_minimum_size = Vector2(0, 56)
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


func _toggle(text: String, key: String, default := true) -> CheckButton:
	var t := CheckButton.new()
	t.text = text
	t.add_theme_font_size_override("font_size", 22)
	t.custom_minimum_size.y = 84
	t.button_pressed = bool(Game.state.settings.get(key, default))
	t.toggled.connect(func(on: bool):
		_store(key, on)
		if key == "battery_saver":
			Game.apply_frame_rate()
		if on and key.begins_with("remind_"):
			Notifier.request_permission())
	return t


func _store(key: String, value: Variant) -> void:
	Game.state.settings[key] = value # saved with the game (autosave, or when the app is closed)
	_refresh()


func _refresh() -> void:
	var s := Game.state.settings
	_hour.disabled = not s.get("remind_evening", true)
	if _cheats != null:
		_cheats.visible = bool(s.get("dev_mode", false))
	if not Notifier.available():
		_note.text = "Reminders need the Android app."
		_allow.visible = false
	elif not Notifier.has_permission():
		_note.text = "Notifications are off. Allow them to get reminders."
		_allow.visible = true
	else:
		_note.text = "No evening reminder once the daily chest is earned."
		_allow.visible = false


static func _hour_text(h: int) -> String:
	return "%d %s" % [h - 12 if h > 12 else h, "PM" if h >= 12 else "AM"]


func _notification(what: int) -> void:
	# Returning from the system permission prompt.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _note != null:
		_refresh()
