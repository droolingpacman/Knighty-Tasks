extends Node
## The first autoload. Before any other game script loads, it mounts the game
## pack that the in-app updater downloaded (user://update/game.pck), so the new
## code and art replace what shipped in the APK. Settings › Updates fetches packs.
##
## A download never touches the pack that's running, since the game reads art and scripts from
## it all the time: it waits as next.pck, and the next start swaps it in. The pack it replaces
## is kept as prev.pck.
##
## Safety: a "booting" file counts the starts with this pack that haven't been
## confirmed yet. It goes up before mounting and is deleted once the main screen is up
## (`healthy`) and the game has run for CONFIRM_AFTER seconds or is left (`confirm`). After
## MAX_FAILED_STARTS starts in a row that never got that far, the pack is taken
## to be broken: it's thrown away and the one before it runs, or else the APK's own version.
## One start killed by the phone (low memory, a swipe away) doesn't roll back.
##
## This file always runs from the APK (it's what mounts the pack), so it must
## stay self-contained: it uses no other game classes. Changing it, the autoload
## list or the native plugin needs a new APK: run tools/raise_base.gd.

const DIR := "user://update"
const PACK := DIR + "/game.pck"
const INFO := DIR + "/info.json" ## The pack's build.json plus "apk_build".
const NEXT_PACK := DIR + "/next.pck" ## A finished download, waiting for the next start.
const NEXT_INFO := DIR + "/next.json" ## Its info. Written last: without it the download doesn't count.
const PREV_PACK := DIR + "/prev.pck" ## The last pack that worked, to go back to.
const PREV_INFO := DIR + "/prev.json"
const BOOTING := DIR + "/booting" ## Unconfirmed starts with the pack, as a number ("1" from older APKs).
const BAD := DIR + "/bad.json" ## {"build": n} of the last pack that failed to start.
const CONFIRM_AFTER := 10.0
const MAX_FAILED_STARTS := 2

var apk := {} ## build.json as shipped in the installed APK.
var running := {} ## build.json of what's running now (the pack's, when one is mounted).
var pack_status := "" ## "", "mounted", "rolled_back" (to the pack before, or the APK) or "discarded".
var mounted := false ## Whether a pack is running.
var healthy := false ## Set by the main screen once it's up. A pack that never gets there is never confirmed.


func _init() -> void:
	apk = read_json("res://build.json")
	pack_status = _mount()
	running = read_json("res://build.json") if mounted else apk


func _ready() -> void:
	if mounted:
		get_tree().create_timer(CONFIRM_AFTER).timeout.connect(confirm)


## Keeps the running pack: it works. Does nothing before the main screen is up.
func confirm(dir := DIR) -> void:
	if mounted and healthy:
		_remove(dir, BOOTING)


## Swaps in a waiting download, mounts the pack in `dir` (DIR; tests use their own) and says what happened.
func _mount(dir := DIR) -> String:
	mounted = false
	_swap_in_next(dir)
	var status := ""
	if failed_starts(_at(dir, BOOTING)) >= MAX_FAILED_STARTS and _has(dir, PACK):
		_roll_back(dir)
		status = "rolled_back"
	while _has(dir, PACK):
		var info := read_json(_at(dir, INFO))
		# A pack only fits the APK it was downloaded under: a newer APK has newer code.
		if int(info.get("apk_build", -1)) != int(apk.get("build", 0)) or int(info.get("base", -1)) != int(apk.get("base", 0)):
			_discard(dir)
			return status if status != "" else "discarded"
		var failed := failed_starts(_at(dir, BOOTING)) # read first: opening the file to write empties it
		var f := FileAccess.open(_at(dir, BOOTING), FileAccess.WRITE)
		if f:
			f.store_string(str(failed + 1))
			f.close()
		if ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(_at(dir, PACK)), true):
			mounted = true
			return status if status != "" else "mounted"
		_roll_back(dir) # not a pack at all
		status = "rolled_back"
	return status


## Puts a waiting download in the pack's place. Every step can be cut short and finished by the next start.
static func _swap_in_next(dir := DIR) -> void:
	if not _has(dir, NEXT_INFO):
		_remove(dir, NEXT_PACK) # never finished
		return
	if _has(dir, NEXT_PACK):
		if failed_starts(_at(dir, BOOTING)) == 0:
			_move(dir, PACK, PREV_PACK)
			_move(dir, INFO, PREV_INFO)
		else: # never confirmed: not worth going back to
			_remove(dir, PACK)
			_remove(dir, INFO)
		_remove(dir, BOOTING)
		_remove(dir, BAD)
		_move(dir, NEXT_PACK, PACK)
	_move(dir, NEXT_INFO, INFO)


## Throws the pack away, remembering its build, and puts the one before it back if there is one.
static func _roll_back(dir := DIR) -> void:
	var build := int(read_json(_at(dir, INFO)).get("build", -1))
	# Builds only count up, so when the pack before fails too, the newest bad one stays known.
	write_json(_at(dir, BAD), {"build": maxi(build, int(read_json(_at(dir, BAD)).get("build", -1)))})
	for path in [PACK, INFO, BOOTING]:
		_remove(dir, path)
	_move(dir, PREV_PACK, PACK)
	_move(dir, PREV_INFO, INFO)


## Starts with the pack not confirmed yet: 0 without the file, at least 1 with it.
static func failed_starts(booting := BOOTING) -> int:
	if not FileAccess.file_exists(booting):
		return 0
	return maxi(FileAccess.get_file_as_string(booting).strip_edges().to_int(), 1)


static func _discard(dir := DIR) -> void:
	for path in [PACK, INFO, BOOTING, PREV_PACK, PREV_INFO]:
		_remove(dir, path)


## One of the paths above, in `dir`.
static func _at(dir: String, path: String) -> String:
	return dir.path_join(path.get_file())


static func _has(dir: String, path: String) -> bool:
	return FileAccess.file_exists(_at(dir, path))


static func _remove(dir: String, path: String) -> void:
	if _has(dir, path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_at(dir, path)))


## Moves a file over another; does nothing if it isn't there (an earlier start got that far).
static func _move(dir: String, from: String, to: String) -> void:
	if _has(dir, from):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(_at(dir, from)), ProjectSettings.globalize_path(_at(dir, to)))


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
