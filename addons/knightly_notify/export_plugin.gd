@tool
extends EditorPlugin
## Adds the KnightlyNotify Android library to Android (Gradle) exports. The .aar
## files in bin/ are built from native/android-notify by CI and are not committed.

var _export: AndroidExport


func _enter_tree() -> void:
	_export = AndroidExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class AndroidExport extends EditorExportPlugin:
	const NAME := "KnightlyNotify"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var kind := "debug" if debug else "release"
		return PackedStringArray(["knightly_notify/bin/%s/knightly_notify-%s.aar" % [kind, kind]])

	func _get_name() -> String:
		return NAME
