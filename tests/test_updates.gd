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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join("booting"))) # Game.confirm_pack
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
