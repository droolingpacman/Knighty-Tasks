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
