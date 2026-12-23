class_name SaveFile
extends RefCounted
## Writes and reads the save files so that a crash, a kill or a full disk never costs one: a save goes to a
## temp file that replaces the real one only once it's whole, and each start keeps the save it loaded
## as a backup.

const TEMP := ".tmp"
const BACKUP := ".bak" ## The file as the last good start loaded it.
const IMPORT_MAX := 32 * 1024 * 1024 ## Bytes.
const UNREADABLE := ".unreadable" ## A copy of the last damaged file, to recover by hand.


## Replaces `path` with `data`. On any failure the file that was there stays, and this returns false.
## An empty `data` is refused: it's what to_dict gives back when it fails, never a real save.
static func write(path: String, data: Dictionary) -> bool:
	if data.is_empty():
		push_warning("Nothing to save in %s: kept the file as it was." % path)
		return false
	var tmp := path + TEMP
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Could not save %s." % path)
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	if ok:
		ok = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK
	if not ok:
		push_error("Could not save %s." % path)
	return ok


## Reads `path`, or its backup when it's missing or damaged. Returns {"data": Dictionary, "status": ...}:
## "ok", "backup" (the backup was read instead), "none" (no save yet) or "lost" (nothing readable).
static func read(path: String) -> Dictionary:
	var there := FileAccess.file_exists(path)
	if there:
		var data = _parse(path)
		if data is Dictionary:
			return {"data": data, "status": "ok"}
		keep_copy(path)
		push_warning("%s is unreadable; a copy was kept." % path)
	if FileAccess.file_exists(path + BACKUP):
		var data = _parse(path + BACKUP)
		if data is Dictionary:
			return {"data": data, "status": "backup"}
		there = true
	return {"data": {}, "status": "lost" if there else "none"}


## The backup's data, or {} if there's none to read.
static func read_backup(path: String) -> Dictionary:
	var data = _parse(path + BACKUP) if FileAccess.file_exists(path + BACKUP) else null
	return data if data is Dictionary else {}


## Keeps `path` as the backup. Call it once the file has loaded well.
static func back_up(path: String) -> void:
	# Through a temp file too: a copy cut short must not replace a good backup.
	var tmp := path + BACKUP + TEMP
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(tmp)) == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path + BACKUP))


static func keep_copy(path: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + UNREADABLE))


## Writes `text` to a file the player picked (a path, or Android's content:// address) and reads it back
## to be sure all of it got there.
static func export_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return FileAccess.get_file_as_string(path) == text


## The text of a file the player picked, or "" if it can't be read or is over IMPORT_MAX: far more than any
## backup, so a video picked by mistake doesn't fill the phone's memory.
static func import_text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null or f.get_length() > IMPORT_MAX else f.get_as_text()


## The file's JSON value, or null if it's damaged or empty. (JSON.parse_string would log an engine error for a damaged file.)
static func _parse(path: String) -> Variant:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return null if json.data is Dictionary and json.data.is_empty() else json.data


## A copy of `saved` without the values a default of another type stands for in `known` (null, text where
## a number belongs), looking through dictionaries nested in both. Whoever loads it then falls back to its
## default for those alone. Compare it with `saved` to tell whether anything was dropped.
static func without_damage(saved: Dictionary, known: Dictionary) -> Dictionary:
	var out := {}
	for key in saved:
		var value = saved[key]
		if known.has(key):
			if not _same_kind(value, known[key]):
				continue
			if value is Dictionary:
				value = without_damage(value, known[key])
		out[key] = value
	return out


## A copy of `saved` with every value that `clean` dropped as damaged taken from `backup`, looking through dictionaries
## nested in all three. One the backup doesn't have stays damaged.
static func mend(saved: Dictionary, clean: Dictionary, backup: Dictionary) -> Dictionary:
	var out := {}
	for key in saved:
		var value = saved[key]
		if not clean.has(key):
			value = backup.get(key, value)
		elif value is Dictionary and clean[key] is Dictionary and backup.get(key) is Dictionary:
			value = mend(value, clean[key], backup[key])
		out[key] = value
	return out


## JSON has one number type, so int and float count as the same.
static func _same_kind(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) or ((a is int or a is float) and (b is int or b is float))
