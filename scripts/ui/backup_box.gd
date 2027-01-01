class_name BackupBox
extends VBoxContainer
## Settings › Backup: the whole game, knight and Ledger, to a file or as text, and back.

var _note: Label ## What a backup is for, then how the last one went.


func _init() -> void:
	add_theme_constant_override("separation", 12)
	_note = UITheme.label("The game is kept only on this phone. A backup holds your knight and your whole Ledger: keep it somewhere else, such as a cloud drive.", 18, UITheme.DIM)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(560, 0)
	add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for b: MenuButton in [
			UITheme.menu_button("Back up", [["Save to a file", _save_file, true], ["Copy as text", _copy, false]]),
			UITheme.menu_button("Restore", [["From a file", _pick_file, true], ["From copied text", _restore_copied, false]])]:
		b.custom_minimum_size.y = 84
		row.add_child(b)


func _copy() -> void:
	DisplayServer.clipboard_set(Game.backup_text())
	_say("Backup copied. Paste it somewhere safe.")


## Asks the phone where to keep the backup (Downloads, a cloud drive...) and writes it there.
func _save_file() -> void:
	DisplayServer.file_dialog_show("Save a backup", "", "knightly-backup-%s.json" % DayKey.today(), false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["*.json;Knightly Tasks backup;application/json"],
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				save_to(paths[0]))


func save_to(path: String) -> void:
	var text: String = Game.backup_text()
	if not Game.read_backup(text).is_empty() and SaveFile.export_text(path, text):
		_say("Backup saved.")
	else:
		_complain("The file couldn't be saved. Try another folder.")


## Any file can be picked: a phone doesn't always know a backup it was sent is JSON.
func _pick_file() -> void:
	DisplayServer.file_dialog_show("Open a backup", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, [],
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				confirm_restore(SaveFile.import_text(paths[0]), "That file isn't a Knightly Tasks backup."))


func _restore_copied() -> void:
	confirm_restore(DisplayServer.clipboard_get(), "The copied text isn't a Knightly Tasks backup.")


## Says what's in a backup and asks before it replaces anything; `wrong` is said if it isn't one.
func confirm_restore(text: String, wrong: String) -> void:
	var data: Dictionary = Game.read_backup(text)
	if data.is_empty():
		_complain(wrong)
		return
	var d := ConfirmationDialog.new()
	d.ok_button_text = "Replace"
	UITheme.frame_dialog(d, "Restore backup", _question(data))
	d.confirmed.connect(func():
		if not Game.restore_backup(text):
			_complain("The backup couldn't be restored. Nothing has changed.")
		elif data["save"].is_empty(): # else the whole game starts again, and says so itself
			_say("Ledger restored.")
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


func _question(data: Dictionary) -> String:
	var ledger := "%d tasks and %d logged days" % [data["journal"]["tasks"].size(), data["journal"]["logs"].size()]
	if data["save"].is_empty():
		return "This backup holds only a Ledger: %s. Replace your whole Ledger, past pages included, with it? Your knight stays as he is." % ledger
	var knight := PlayerState.from_dict(data["save"])
	return "The backup holds a level %d %s on stage %s, and a Ledger with %s. Replace your knight and your whole Ledger with them? What you have now will be gone." % [
		knight.hero_level, Promotion.name_of(knight.rank), Balance.stage_name(knight.stage), ledger]


func _say(text: String) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", UITheme.CYAN)


func _complain(text: String) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", UITheme.CRIMSON.lightened(0.3))
