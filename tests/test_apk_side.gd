extends TestCase
## Guards what an update can deliver (see ApkSide and docs/DESIGN.md, Updates).


func test_a_change_only_an_apk_delivers_raises_the_base() -> void:
	var record := ApkSide.read_json(ApkSide.RECORD)
	assert_eq(ApkSide.fingerprint(), record.get(str(ApkSide.base()), ""),
		"boot.gd, project.godot, export_presets.cfg, native/ or addons/ changed, and phones only get that with a new APK."
		+ " Run: godot --headless --script res://tools/raise_base.gd (never edit an entry already pushed)")


func test_the_base_is_the_newest_recorded() -> void:
	for recorded in ApkSide.read_json(ApkSide.RECORD):
		assert_true(int(recorded) <= ApkSide.base(), "base %s was used before" % recorded)
