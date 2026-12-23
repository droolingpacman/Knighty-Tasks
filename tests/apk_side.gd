class_name ApkSide
extends RefCounted
## What only an APK can deliver: a game pack can't change these files. tests/apk_side.json records their
## fingerprint for every base, so changing one without raising the base fails test_apk_side.gd.

const RECORD := "res://tests/apk_side.json"
const FILES := ["res://scripts/state/boot.gd", "res://project.godot"]
const FOLDERS := ["res://native", "res://addons", "res://assets/app_icon"]
const BUILT := ["bin", "build", ".gradle"] ## Folders CI makes, not sources.


static func fingerprint() -> String:
	var files := FILES.duplicate()
	for folder in FOLDERS:
		_collect(folder, files)
	files.sort()
	var parts: Array[String] = []
	for path in files:
		var is_text: bool = not path.ends_with(".png")
		parts.append("%s %s" % [path, FileAccess.get_file_as_string(path).replace("\r\n", "\n").sha256_text() if is_text
			else FileAccess.get_sha256(path)])
	# The version lines are stamped by CI for each build.
	var presets := Array(FileAccess.get_file_as_string("res://export_presets.cfg").split("\n")) \
		.filter(func(line: String) -> bool: return not line.begins_with("version/"))
	parts.append("\n".join(presets).sha256_text())
	return "\n".join(parts).sha256_text()


static func base() -> int:
	return int(read_json("res://build.json").get("base", 0))


## Its own reader: raise_base.gd runs before autoloads such as Boot exist.
static func read_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Dictionary else {}


static func _collect(folder: String, into: Array) -> void:
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".uid") and not file.ends_with(".import"):
			into.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		if not sub in BUILT:
			_collect(folder.path_join(sub), into)
