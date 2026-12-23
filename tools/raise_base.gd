extends SceneTree
## Raises "base" in build.json and records what the APK side looks like at it. Run it after changing anything a
## game pack can't deliver (boot.gd, project.godot, export_presets.cfg, native/, addons/, assets/app_icon/), once
## per push that does:
##   godot --headless --script res://tools/raise_base.gd
## Always a new number, even for a second change on one branch: a phone may already have the first one's APK.


func _init() -> void:
	_raise(load("res://tests/apk_side.gd"))
	quit()


func _raise(side: GDScript) -> void:
	# Everything is worked out before anything is written, so an error changes nothing.
	var now: int = side.base()
	var record: Dictionary = side.read_json(side.RECORD)
	record[str(now + 1)] = side.fingerprint()
	# Only the number changes, so the rest of the file keeps its layout.
	var text := FileAccess.get_file_as_string("res://build.json").replace('"base": %d' % now, '"base": %d' % (now + 1))
	_write(side.RECORD, JSON.stringify(record, "\t") + "\n")
	_write("res://build.json", text)
	print("Base is now %d." % (now + 1))


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
