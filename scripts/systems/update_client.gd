class_name UpdateClient
extends Node
## Talks to GitHub for Settings › Updates: fetches a channel's version.json,
## downloads the pack or APK, and installs it. Add it to the tree, then call
## check() and, if the plan says so, download(). Settings uses Game.updater, which
## outlives the dialog, so a download goes on when Settings is closed.

signal checked(plan: Dictionary) ## Updates.plan() result, plus "manifest" and "channel".
signal progress(fraction: float)
signal done(ok: bool, text: String) ## The text is "restart" (a pack) or "install" (an APK) when ok, else what went wrong.

const CHECK_TIMEOUT := 30.0
const APK_MARK := "apk_checked.json" ## Beside the APK: the checksum it was found to have.
const STALL_TIMEOUT := 30.0 ## A download may take as long as it needs, but not this long without a byte.

var fraction := 0.0 ## How far the download is.
var url_for := Updates.url ## (channel, file) -> address. Tests point it elsewhere.

var _http: HTTPRequest
var _job := "" ## "check", "pack" or "apk"
var _manifest := {}
var _channel := ""
var _bytes := 0
var _stalled := 0.0 ## Seconds since the last byte.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.use_threads = false # cancelling a silent request would wait for its thread and freeze the game
	_http.download_chunk_size = 1 << 20 # read per frame at most; the default would hold a fast connection back
	_http.max_redirects = 8 # release downloads redirect to GitHub's file host
	_http.request_completed.connect(_on_completed)
	add_child(_http)


func busy() -> bool:
	return _job != ""


func downloading() -> bool:
	return _job == "pack" or _job == "apk"


func check(channel: String) -> void:
	if busy():
		return
	_job = "check"
	_http.timeout = CHECK_TIMEOUT
	_channel = channel
	# The query string dodges stale cached copies of version.json.
	var err := _http.request(url_for.call(channel, Updates.MANIFEST) + "?t=%d" % Time.get_unix_time_from_system())
	if err != OK:
		_job = ""
		checked.emit({"action": "none", "text": "Couldn't reach GitHub.", "manifest": {}, "channel": channel})


## kind: "pack" or "apk", from the plan.
func download(manifest: Dictionary, channel: String, kind: String) -> void:
	if busy():
		return
	_job = kind
	fraction = 0.0
	_bytes = 0
	_stalled = 0.0
	_http.timeout = 0.0 # it would cut off the whole download, not just a silent one
	_manifest = manifest
	_channel = channel
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Boot.DIR))
	var target := Boot.NEXT_PACK + ".part" if kind == "pack" else Updates.APK_PATH
	if kind == "apk":
		forget_apk(Boot.DIR) # it's about to be overwritten
	_http.download_file = ProjectSettings.globalize_path(target)
	var file := Updates.PACK_FILE if kind == "pack" else Updates.APK_FILE
	if _http.request(url_for.call(channel, file)) != OK:
		_job = ""
		_http.download_file = ""
		done.emit(false, "Couldn't start the download.")


func _process(delta: float) -> void:
	if not downloading():
		return
	var bytes := _http.get_downloaded_bytes()
	if bytes != _bytes:
		_bytes = bytes
		_stalled = 0.0
	else:
		_stalled += minf(delta, 1.0) # the first frame after the phone slept isn't a stall
		if _stalled >= STALL_TIMEOUT:
			_http.cancel_request()
			_http.download_file = ""
			_job = ""
			done.emit(false, "The download stopped: no connection.")
			return
	var total := _http.get_body_size()
	if total > 0:
		fraction = float(bytes) / total
		progress.emit(fraction)


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var job := _job
	_job = ""
	_http.download_file = ""
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200
	match job:
		"check":
			var manifest := {}
			if ok:
				var parsed = JSON.parse_string(body.get_string_from_utf8())
				if parsed is Dictionary:
					manifest = parsed
			var plan: Dictionary
			if ok:
				plan = Updates.plan(manifest, Boot.running, Boot.apk, _channel, int(Boot.read_json(Boot.BAD).get("build", -1)))
			elif code == 404:
				plan = {"action": "none", "text": "No %s build has been published yet." % Updates.CHANNEL_NAMES[_channel]}
			else:
				plan = {"action": "none", "text": "Couldn't reach GitHub (error %d)." % (code if code else result)}
			plan["manifest"] = manifest
			plan["channel"] = _channel
			checked.emit(plan)
		"pack":
			if not ok:
				done.emit(false, "Download failed (error %d)." % (code if code else result))
				return
			if not Updates.is_intact(Boot.NEXT_PACK + ".part", _manifest, "pack"):
				done.emit(false, "The download was incomplete, or a newer build came out meanwhile. Check for updates again.")
				return
			_install_pack()
		"apk":
			if not ok:
				done.emit(false, "Download failed (error %d)." % (code if code else result))
				return
			if not Updates.is_intact(Updates.APK_PATH, _manifest, "apk"):
				done.emit(false, "The download was incomplete, or a newer build came out meanwhile. Check for updates again.")
				return
			mark_apk(Boot.DIR, _manifest)
			done.emit(true, "install")


## Leaves the downloaded pack for Boot to swap in at the next start, whether that's "Restart now" or days later.
## The running pack stays as it is: the game is still reading from it.
func _install_pack() -> void:
	var ok := stage(Boot.DIR, Updates.pack_info(_manifest, Boot.apk))
	done.emit(ok, "restart" if ok else "Couldn't save the update.")


static func stage(dir: String, info: Dictionary) -> bool:
	var next := dir.path_join(Boot.NEXT_PACK.get_file())
	var next_info := dir.path_join(Boot.NEXT_INFO.get_file())
	if FileAccess.file_exists(next_info): # an earlier download that was never started
		DirAccess.remove_absolute(ProjectSettings.globalize_path(next_info))
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(next + ".part"), ProjectSettings.globalize_path(next)) != OK:
		return false
	# Through a temp file: Boot would throw every pack away over an info file cut short.
	var tmp := next_info + ".tmp"
	Boot.write_json(tmp, info)
	var ok: bool = not info.is_empty() and Boot.read_json(tmp) == JSON.parse_string(JSON.stringify(info)) \
		and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(next_info)) == OK
	if not ok:
		for path in [tmp, next]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return ok


## Whether the build a plan offers is already downloaded and only waits for a restart (pack) or Android's
## installer (APK), so Settings doesn't fetch it twice. `kind`: "pack" or "apk"; `dir`: where Boot looks for packs.
static func is_downloaded(manifest: Dictionary, apk: Dictionary, kind: String, dir := Boot.DIR) -> bool:
	match kind:
		"pack": # its info file is only written once the pack was checked and saved
			return FileAccess.file_exists(dir.path_join(Boot.NEXT_PACK.get_file())) \
				and Boot.read_json(dir.path_join(Boot.NEXT_INFO.get_file())) == JSON.parse_string(JSON.stringify(Updates.pack_info(manifest, apk)))
		"apk": # may be an older or half-finished one, so only a checksum will do
			if not manifest.has("apk_sha256"):
				return false
			var path := dir.path_join(Updates.APK_PATH.get_file())
			# Reading the whole APK takes long enough to see, so once is enough. The size is still compared:
			# a build from before the mark may have written over the file without clearing it.
			if Boot.read_json(dir.path_join(APK_MARK)).get("sha256", "") == manifest["apk_sha256"]:
				return Updates.is_intact(path, {"apk_size": manifest.get("apk_size", -1)}, "apk")
			if not Updates.is_intact(path, manifest, "apk"):
				return false
			mark_apk(dir, manifest) # downloaded by a build that left no mark
			return true
	return false


## Remembers that the APK in `dir` was checked and is the manifest's.
static func mark_apk(dir: String, manifest: Dictionary) -> void:
	if manifest.has("apk_sha256"):
		Boot.write_json(dir.path_join(APK_MARK), {"sha256": manifest["apk_sha256"]})


static func forget_apk(dir: String) -> void:
	var path := dir.path_join(APK_MARK)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Hands the APK to Android's installer (through the KnightlyNotify plugin).
static func install_apk() -> String:
	if not Engine.has_singleton(Notifier.SINGLETON):
		return "Downloaded. Installing an APK only works on the phone."
	match str(Engine.get_singleton(Notifier.SINGLETON).installApk(ProjectSettings.globalize_path(Updates.APK_PATH))):
		"installing":
			return "Opening the installer…"
		"needs_permission":
			return "Allow \"Install unknown apps\" for Knightly Tasks, then tap Install again."
		_:
			return "Couldn't open the installer."


## Restarts the game so Boot mounts the new pack.
static func restart(tree: SceneTree) -> void:
	tree.root.get_node("Game").save_game()
	OS.set_restart_on_exit(true)
	tree.quit()
