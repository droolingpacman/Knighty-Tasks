extends Node
## The first autoload. Before any other game script loads, it mounts the game
## pack that the in-app updater downloaded (user://update/game.pck), so the new
## code and art replace what shipped in the APK. Settings › Updates fetches packs.
##
## Safety: a "booting" flag is written before mounting and cleared once the game
## has run for CONFIRM_AFTER seconds. If the flag is still there on the next
## start, that pack crashed the game, so it's thrown away and the APK's own
## version runs instead.
##
## This file always runs from the APK (it's what mounts the pack), so it must
## stay self-contained: it uses no other game classes. Changing it, the autoload
## list or the native plugin needs a new APK: raise "base" in build.json.

const DIR := "user://update"
const PACK := DIR + "/game.pck"
const INFO := DIR + "/info.json" ## The pack's build.json plus "apk_build".
const BOOTING := DIR + "/booting"
const BAD := DIR + "/bad.json" ## {"build": n} of the last pack that failed to start.
const CONFIRM_AFTER := 10.0

var apk := {} ## build.json as shipped in the installed APK.
var running := {} ## build.json of what's running now (the pack's, when one is mounted).
var pack_status := "" ## "", "mounted", "rolled_back" or "discarded".


func _init() -> void:
	apk = read_json("res://build.json")
	pack_status = _mount()
	running = read_json("res://build.json") if pack_status == "mounted" else apk


func _ready() -> void:
	if pack_status == "mounted":
		get_tree().create_timer(CONFIRM_AFTER).timeout.connect(
			func(): DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOTING)))


func _mount() -> String:
	if not FileAccess.file_exists(PACK):
		return ""
	var info := read_json(INFO)
	if FileAccess.file_exists(BOOTING):
		write_json(BAD, {"build": int(info.get("build", -1))})
		_discard()
		return "rolled_back"
	# A pack only fits the APK it was downloaded under: a newer APK has newer code.
	if int(info.get("apk_build", -1)) != int(apk.get("build", 0)) or int(info.get("base", -1)) != int(apk.get("base", 0)):
		_discard()
		return "discarded"
	var f := FileAccess.open(BOOTING, FileAccess.WRITE)
	if f:
		f.store_string("1")
		f.close()
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(PACK), true):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOTING))
		_discard()
		return "discarded"
	return "mounted"


static func _discard() -> void:
	for path in [PACK, INFO, BOOTING]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func write_json(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
