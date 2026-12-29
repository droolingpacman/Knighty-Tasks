extends TestCase
## In-app updates (scripts/systems/updates.gd): what a published build means for this install.

const APK := {"build": 50, "base": 1, "channel": "test"}


func _manifest(build: int, base := 1, channel := "test") -> Dictionary:
	return {"build": build, "base": base, "channel": channel, "pack_size": 8 * 1048576, "apk_size": 70 * 1048576}


func test_newer_build_same_base_is_a_pack() -> void:
	var p := Updates.plan(_manifest(52), APK, APK, "test")
	assert_eq(p["action"], "pack")
	assert_true("52" in p["text"])


func test_new_base_needs_the_apk() -> void:
	assert_eq(Updates.plan(_manifest(52, 2), APK, APK, "test")["action"], "apk")


func test_same_build_is_up_to_date() -> void:
	assert_eq(Updates.plan(_manifest(50), APK, APK, "test")["action"], "none")


func test_older_build_on_same_channel_is_ignored() -> void:
	assert_eq(Updates.plan(_manifest(48), APK, APK, "test")["action"], "none")


func test_switching_channel_offers_the_other_build_even_if_older() -> void:
	var p := Updates.plan(_manifest(45, 1, "stable"), APK, APK, "stable")
	assert_eq(p["action"], "pack")
	assert_true("Stable" in p["text"])


func test_a_build_that_was_rolled_back_can_be_retried() -> void:
	var p := Updates.plan(_manifest(52), APK, APK, "test", 52)
	assert_eq(p["action"], "pack")
	assert_true(p.get("retry", false))
	var q := Updates.plan(_manifest(53), APK, APK, "test", 52)
	assert_eq(q["action"], "pack")
	assert_false(q.get("retry", false))


func test_missing_manifest() -> void:
	assert_eq(Updates.plan({}, APK, APK, "stable")["action"], "none")


func test_a_pack_runs_on_top_of_the_apk() -> void:
	# The running build can be a pack newer than the APK; the base check still uses the APK.
	var running := {"build": 55, "base": 1, "channel": "test"}
	assert_eq(Updates.plan(_manifest(56), running, APK, "test")["action"], "pack")
	assert_eq(Updates.plan(_manifest(55), running, APK, "test")["action"], "none")


func test_describe() -> void:
	assert_eq(Updates.describe({"build": 0}), "Local build")
	assert_eq(Updates.describe({"build": 57, "channel": "test", "commit": "a1b2c3d4e5"}), "Build 57 · Test · a1b2c3d")


func test_pack_info_remembers_the_apk() -> void:
	var info := Updates.pack_info(_manifest(52), APK)
	assert_eq(info["apk_build"], 50)
	assert_eq(info["build"], 52)


func test_urls_point_at_releases() -> void:
	assert_eq(Updates.url("test", "version.json"),
		"https://github.com/droolingpacman/Knighty-Tasks/releases/download/test/version.json")


func test_boot_reads_the_shipped_build() -> void:
	var boot: Node = Engine.get_main_loop().root.get_node("Boot")
	assert_true(boot.apk.has("base"))
	assert_eq(boot.pack_status, "")


## A real (tiny) game pack in a test folder, with its info for the APK `boot` runs under.
func _fake_pack(boot: Node, dir: String, build := 60) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var src := dir.path_join("note.txt")
	var f := FileAccess.open(src, FileAccess.WRITE)
	f.store_string("boot test")
	f.close()
	var packer := PCKPacker.new()
	packer.pck_start(dir.path_join("game.pck"))
	packer.add_file("res://tests/boot_test_note.txt", src)
	packer.flush()
	Boot.write_json(dir.path_join("info.json"), {"build": build, "base": boot.apk["base"], "apk_build": boot.apk["build"]})


func _clear(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _test_boot() -> Node:
	var boot: Node = load("res://scripts/state/boot.gd").new()
	boot.apk = {"build": 50, "base": 2}
	return boot


func test_one_failed_start_keeps_the_pack() -> void:
	var dir := "user://test_boot_once"
	var boot := _test_boot()
	_fake_pack(boot, dir)
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(Boot.failed_starts(dir.path_join("booting")), 1)
	assert_eq(boot._mount(dir), "mounted", "(a start killed by the phone gets another try)")
	assert_eq(Boot.failed_starts(dir.path_join("booting")), 2)
	assert_eq(boot._mount(dir), "rolled_back", "(the second failed start rolls back)")
	assert_false(FileAccess.file_exists(dir.path_join("game.pck")))
	assert_eq(int(Boot.read_json(dir.path_join("bad.json"))["build"]), 60)
	boot.free()
	_clear(dir)


func test_a_confirmed_start_resets_the_count() -> void:
	var dir := "user://test_boot_confirmed"
	var boot := _test_boot()
	_fake_pack(boot, dir)
	assert_eq(boot._mount(dir), "mounted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join("booting"))) # Boot.confirm
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(Boot.failed_starts(dir.path_join("booting")), 2)
	boot.free()
	_clear(dir)


func test_an_older_apks_flag_counts_as_one_failed_start() -> void:
	var dir := "user://test_boot_old_flag"
	var boot := _test_boot()
	_fake_pack(boot, dir)
	var f := FileAccess.open(dir.path_join("booting"), FileAccess.WRITE)
	f.store_string("1")
	f.close()
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(boot._mount(dir), "rolled_back")
	boot.free()
	_clear(dir)


func test_no_pack_mounts_nothing() -> void:
	var dir := "user://test_boot_empty"
	var boot := _test_boot()
	assert_eq(boot._mount(dir), "")
	assert_eq(Boot.failed_starts(dir.path_join("booting")), 0)
	boot.free()


func _read(dir: String, file: String) -> int:
	return int(Boot.read_json(dir.path_join(file)).get("build", -1))


## A finished download beside the running pack, as UpdateClient leaves it.
func _stage(boot: Node, dir: String, build: int) -> void:
	_fake_pack(boot, dir + "_download", build)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(dir + "_download/game.pck"), ProjectSettings.globalize_path(dir + "/next.pck.part"))
	assert_true(UpdateClient.stage(dir, Boot.read_json(dir + "_download/info.json")))
	_clear(dir + "_download")


func _confirm(boot: Node, dir: String) -> void:
	boot.healthy = true
	boot.confirm(dir)


func test_a_download_waits_for_the_next_start() -> void:
	var dir := "user://test_boot_next"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	boot._mount(dir)
	_confirm(boot, dir)
	var before := FileAccess.get_sha256(dir + "/game.pck")
	_stage(boot, dir, 61)
	assert_eq(_read(dir, "info.json"), 60, "(the running pack isn't touched)")
	assert_eq(FileAccess.get_sha256(dir + "/game.pck"), before)
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(_read(dir, "info.json"), 61)
	assert_eq(_read(dir, "prev.json"), 60)
	assert_false(FileAccess.file_exists(dir + "/next.pck"))
	assert_eq(Boot.failed_starts(dir + "/booting"), 1)
	boot.free()
	_clear(dir)


func test_a_broken_update_goes_back_to_the_pack_before() -> void:
	var dir := "user://test_boot_back"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	boot._mount(dir)
	_confirm(boot, dir)
	_stage(boot, dir, 61)
	boot._mount(dir)
	boot._mount(dir)
	assert_eq(boot._mount(dir), "rolled_back")
	assert_true(boot.mounted, "(the pack before runs, not the APK's version)")
	assert_eq(_read(dir, "info.json"), 60)
	assert_eq(_read(dir, "bad.json"), 61)
	boot._mount(dir)
	assert_eq(boot._mount(dir), "rolled_back", "(and if that fails too, the APK's)")
	assert_false(boot.mounted)
	assert_eq(_read(dir, "bad.json"), 61, "(the newest bad build stays known)")
	boot.free()
	_clear(dir)


func test_an_update_over_an_unconfirmed_pack_keeps_the_older_good_one() -> void:
	var dir := "user://test_boot_chain"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	boot._mount(dir)
	_confirm(boot, dir)
	_stage(boot, dir, 61)
	boot._mount(dir) # never confirmed
	_stage(boot, dir, 62)
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(_read(dir, "info.json"), 62)
	assert_eq(_read(dir, "prev.json"), 60)
	boot.free()
	_clear(dir)


## The swap is several steps; the phone can close the game between any two.
func test_a_swap_cut_short_is_finished_by_the_next_start() -> void:
	var dir := "user://test_boot_cut"
	for steps in 4:
		var boot := _test_boot()
		_fake_pack(boot, dir, 60)
		_stage(boot, dir, 61)
		var moves := [["game.pck", "prev.pck"], ["info.json", "prev.json"], ["next.pck", "game.pck"]]
		for m in moves.slice(0, steps):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(dir.path_join(m[0])), ProjectSettings.globalize_path(dir.path_join(m[1])))
		assert_eq(boot._mount(dir), "mounted", "after %d steps" % steps)
		assert_eq(_read(dir, "info.json"), 61)
		assert_eq(_read(dir, "prev.json"), 60)
		boot.free()
		_clear(dir)


## next.json is what makes a download count, so it appears whole or not at all.
func test_a_download_that_cant_be_recorded_leaves_the_packs_alone() -> void:
	var dir := "user://test_boot_full"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(dir + "/game.pck"), ProjectSettings.globalize_path(dir + "/next.pck.part"))
	assert_false(UpdateClient.stage(dir, {}), "(nothing to say which build it is)")
	assert_false(FileAccess.file_exists(dir + "/next.json"))
	assert_false(FileAccess.file_exists(dir + "/next.pck"))
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(_read(dir, "info.json"), 60)
	boot.free()
	_clear(dir)


func test_a_download_that_never_finished_is_ignored() -> void:
	var dir := "user://test_boot_partial"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(dir + "/game.pck"), ProjectSettings.globalize_path(dir + "/next.pck"))
	assert_eq(boot._mount(dir), "mounted")
	assert_eq(_read(dir, "info.json"), 60)
	assert_false(FileAccess.file_exists(dir + "/next.pck"))
	boot.free()
	_clear(dir)


func test_a_pack_is_confirmed_only_once_the_main_screen_is_up() -> void:
	var dir := "user://test_boot_healthy"
	var boot := _test_boot()
	_fake_pack(boot, dir)
	boot._mount(dir)
	boot.confirm(dir)
	assert_eq(Boot.failed_starts(dir + "/booting"), 1, "(a black screen isn't a good start)")
	_confirm(boot, dir)
	assert_eq(Boot.failed_starts(dir + "/booting"), 0)
	boot.free()
	_clear(dir)


func test_a_new_apk_drops_every_pack() -> void:
	var dir := "user://test_boot_apk"
	var boot := _test_boot()
	_fake_pack(boot, dir, 60)
	_stage(boot, dir, 61)
	boot.apk = {"build": 70, "base": 3}
	assert_eq(boot._mount(dir), "discarded")
	for file in DirAccess.get_files_at(dir):
		assert_false(file.ends_with(".pck"), file)
	boot.free()
	_clear(dir)


func test_only_the_file_the_manifest_describes_is_installed() -> void:
	var path := "user://test_download.bin"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("a pack")
	f.close()
	var sum := FileAccess.get_sha256(path)
	assert_true(Updates.is_intact(path, {"pack_size": 6, "pack_sha256": sum}, "pack"))
	assert_true(Updates.is_intact(path, {"pack_size": 6.0}, "pack"), "(older manifests have no checksum)")
	assert_false(Updates.is_intact(path, {"pack_size": 7, "pack_sha256": sum}, "pack"), "cut short")
	assert_false(Updates.is_intact(path, {"pack_size": 6, "pack_sha256": "other"}, "pack"), "another build")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_false(Updates.is_intact(path, {}, "pack"), "missing")


func test_a_waiting_pack_is_known_to_be_downloaded() -> void:
	var dir := "user://test_downloaded_pack"
	var manifest := _manifest(61)
	assert_false(UpdateClient.is_downloaded(manifest, APK, "pack", dir), "(nothing there)")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f := FileAccess.open(dir + "/next.pck.part", FileAccess.WRITE)
	f.store_string("a pack")
	f.close()
	assert_false(UpdateClient.is_downloaded(manifest, APK, "pack", dir), "(not finished)")
	assert_true(UpdateClient.stage(dir, Updates.pack_info(manifest, APK)))
	assert_true(UpdateClient.is_downloaded(manifest, APK, "pack", dir))
	assert_false(UpdateClient.is_downloaded(_manifest(62), APK, "pack", dir), "(a newer build came out)")
	assert_false(UpdateClient.is_downloaded(_manifest(61, 1, "stable"), APK, "pack", dir), "(the other channel's)")
	assert_false(UpdateClient.is_downloaded({}, APK, "none", dir))
	_clear(dir)


func test_a_downloaded_apk_is_known_by_its_checksum() -> void:
	var dir := "user://test_downloaded_apk"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/KnightlyTasks.apk"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("an apk")
	f.close()
	assert_true(UpdateClient.is_downloaded({"apk_size": 6, "apk_sha256": FileAccess.get_sha256(path)}, APK, "apk", dir))
	assert_false(UpdateClient.is_downloaded({"apk_size": 6, "apk_sha256": "other"}, APK, "apk", dir), "(another build)")
	assert_false(UpdateClient.is_downloaded({"apk_size": 6}, APK, "apk", dir), "(can't tell which build)")
	_clear(dir)


func test_settings_offers_the_restart_again_after_closing() -> void:
	var game: Node = Engine.get_main_loop().root.get_node("Game")
	var boot: Node = Engine.get_main_loop().root.get_node("Boot")
	var plan_before: Dictionary = game.update_plan
	var channel_before = game.state.settings.get("update_channel", "stable")
	var manifest := _manifest(61)
	game.state.settings["update_channel"] = "test"
	game.update_plan = {"action": "pack", "text": "Build 61 is ready.", "manifest": manifest, "channel": "test"}
	var d := SettingsDialog.open(Engine.get_main_loop().root)
	assert_eq(d._stage, "download")
	assert_eq(d._update_button.theme_type_variation, &"AccentButton", "(crimson: there's an update to act on)")
	d._set_plan({})
	assert_eq(d._update_button.theme_type_variation, &"", "(plain while there's nothing but a check)")
	d.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Boot.DIR))
	var f := FileAccess.open(Boot.NEXT_PACK + ".part", FileAccess.WRITE)
	f.store_string("a pack")
	f.close()
	assert_true(UpdateClient.stage(Boot.DIR, Updates.pack_info(manifest, boot.apk)))
	d = SettingsDialog.open(Engine.get_main_loop().root)
	assert_eq(d._stage, "restart", "(not downloaded a second time)")
	assert_eq(d._update_button.text, "Restart now")
	assert_false(d._update_button.disabled)
	d.free()
	for path in [Boot.NEXT_PACK, Boot.NEXT_INFO]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.update_plan = plan_before
	game.state.settings["update_channel"] = channel_before


func _toasts(game: Node, into: Array) -> Callable:
	var note := func(text: String, _color: Color) -> void: into.append(text)
	game.toast.connect(note)
	return note


func test_a_download_outlives_the_settings_menu() -> void:
	var root: Node = Engine.get_main_loop().root
	var game: Node = root.get_node("Game")
	var plan_before: Dictionary = game.update_plan
	var client: UpdateClient = game.updater
	var toasts := []
	var note := _toasts(game, toasts)
	client._job = "pack"
	client.fraction = 0.25
	var d := SettingsDialog.open(root)
	assert_eq(d._stage, "busy")
	assert_eq(d._update_button.text, "Downloading… 25%")
	assert_true(d._update_button.disabled and d._channel.disabled)
	d.free()
	assert_true(client.downloading(), "(closing Settings doesn't stop it)")
	d = SettingsDialog.open(root)
	client.progress.emit(0.5)
	assert_eq(d._update_button.text, "Downloading… 50%", "(opened again, it follows along)")
	client._job = ""
	client.done.emit(true, "restart")
	assert_eq(d._stage, "restart")
	assert_false(d._channel.disabled)
	assert_eq(toasts, [], "(Settings shows it itself)")
	d.free()
	client.done.emit(true, "restart")
	assert_eq(toasts.size(), 1, "(closed, a toast tells)")
	game.update_plan = {"action": "pack"}
	client.done.emit(false, "no")
	assert_eq(toasts.size(), 2)
	assert_eq(game.update_plan, {}, "(a failed one is checked again first)")
	game.toast.disconnect(note)
	game.update_plan = plan_before


func test_only_a_silent_download_gives_up() -> void:
	var client := UpdateClient.new()
	Engine.get_main_loop().root.add_child(client)
	var ends := []
	client.done.connect(func(ok: bool, _text: String): ends.append(ok))
	assert_false(client._http.use_threads, "(giving up on a threaded request freezes the game)")
	client._job = "pack"
	client._process(600.0)
	assert_true(client.downloading(), "(the phone slept)")
	for i in int(UpdateClient.STALL_TIMEOUT):
		client._process(1.0)
	assert_false(client.busy())
	assert_eq(ends, [false])
	client.free()


func test_a_downloaded_apk_is_read_whole_only_once() -> void:
	var dir := "user://test_marked_apk"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/KnightlyTasks.apk"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("an apk")
	f.close()
	var manifest := {"apk_size": 6, "apk_sha256": FileAccess.get_sha256(path)}
	assert_false(UpdateClient.is_downloaded({"apk_size": 6, "apk_sha256": "newer"}, APK, "apk", dir))
	assert_true(UpdateClient.is_downloaded(manifest, APK, "apk", dir), "(no mark yet: checked, not fetched again)")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("AN APK")
	f.close()
	assert_true(UpdateClient.is_downloaded(manifest, APK, "apk", dir), "(marked: not read again)")
	assert_false(UpdateClient.is_downloaded({"apk_size": 6, "apk_sha256": "newer"}, APK, "apk", dir), "(a newer build came out)")
	UpdateClient.forget_apk(dir) # a download starts
	assert_false(UpdateClient.is_downloaded(manifest, APK, "apk", dir), "(half-overwritten)")
	UpdateClient.mark_apk(dir, {"apk_sha256": "older"})
	assert_true(UpdateClient.is_downloaded({"apk_size": 6, "apk_sha256": FileAccess.get_sha256(path)}, APK, "apk", dir), "(another build's mark doesn't hide it)")
	UpdateClient.mark_apk(dir, manifest)
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("an")
	f.close()
	assert_false(UpdateClient.is_downloaded(manifest, APK, "apk", dir), "(marked, but cut short by an older build)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_false(UpdateClient.is_downloaded(manifest, APK, "apk", dir), "(marked, but gone)")
	_clear(dir)
