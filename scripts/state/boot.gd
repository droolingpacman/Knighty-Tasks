extends Node
## The first autoload. Before any other game script loads, it mounts the game
## pack that the in-app updater downloaded (user://update/game.pck), so the new
## code and art replace what shipped in the APK. Settings › Updates fetches packs.
##
## Safety: a "booting" file counts the starts with this pack that haven't been
## confirmed yet. It goes up before mounting and is deleted once the game has run
## for CONFIRM_AFTER seconds (or is left; Game.confirm_pack). After
## MAX_FAILED_STARTS starts in a row that never got that far, the pack is taken
## to crash the game: it's thrown away and the APK's own version runs instead.
## One start killed by the phone (low memory, a swipe away) doesn't roll back.
##
## This file always runs from the APK (it's what mounts the pack), so it must
## stay self-contained: it uses no other game classes. Changing it, the autoload
## list or the native plugin needs a new APK: raise "base" in build.json.

const DIR := "user://update"
const PACK := DIR + "/game.pck"
const INFO := DIR + "/info.json" ## The pack's build.json plus "apk_build".
const BOOTING := DIR + "/booting" ## Unconfirmed starts with the pack, as a number ("1" from older APKs).
const BAD := DIR + "/bad.json" ## {"build": n} of the last pack that failed to start.
const CONFIRM_AFTER := 10.0
const MAX_FAILED_STARTS := 2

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


## Mounts the pack in `dir` (DIR; tests use their own) and says what happened.
func _mount(dir := DIR) -> String:
	var pack := dir.path_join(PACK.get_file())
	var booting := dir.path_join(BOOTING.get_file())
	if not FileAccess.file_exists(pack):
		return ""
	var info := read_json(dir.path_join(INFO.get_file()))
	var failed := failed_starts(booting)
	if failed >= MAX_FAILED_STARTS:
		write_json(dir.path_join(BAD.get_file()), {"build": int(info.get("build", -1))})
		_discard(dir)
		return "rolled_back"
	# A pack only fits the APK it was downloaded under: a newer APK has newer code.
	if int(info.get("apk_build", -1)) != int(apk.get("build", 0)) or int(info.get("base", -1)) != int(apk.get("base", 0)):
		_discard(dir)
		return "discarded"
	var f := FileAccess.open(booting, FileAccess.WRITE)
	if f:
		f.store_string(str(failed + 1))
		f.close()
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(pack), true):
		_discard(dir)
		return "discarded"
	return "mounted"


## Starts with the pack not confirmed yet: 0 without the file, at least 1 with it.
static func failed_starts(booting := BOOTING) -> int:
	if not FileAccess.file_exists(booting):
		return 0
	return maxi(FileAccess.get_file_as_string(booting).strip_edges().to_int(), 1)


static func _discard(dir := DIR) -> void:
	for path in [PACK, INFO, BOOTING]:
		var here := dir.path_join(path.get_file())
		if FileAccess.file_exists(here):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(here))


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
