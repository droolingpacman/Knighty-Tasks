extends SceneTree
## Headless test runner. From the project folder:
##   godot --headless --import            (first time only, builds the class cache)
##   godot --headless --script res://tests/run_tests.gd
##   godot --headless --script res://tests/run_tests.gd -- ui forms      (only test_ui.gd and test_forms.gd)
## Exits with code 1 if any test fails, so automated builds can catch it.
##
## GDScript has no try/catch, so a crashing test would otherwise look like a
## pass. ErrorCatcher listens to the engine's error log: any script or engine
## error raised while a test runs fails that test.


class ErrorCatcher extends Logger:
	var errors: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		var text := rationale if rationale != "" else code
		errors.append("%s (%s:%d in %s)" % [text, file.get_file(), line, function])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func take() -> Array[String]:
		_lock.lock()
		var out := errors.duplicate()
		errors.clear()
		_lock.unlock()
		return out


var _started := false


## Tests start on the first frame rather than in _initialize(), so autoloads
## (Game) have run _ready() and UI smoke tests can build real panels.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at("res://tests")).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd"
	)
	var only := OS.get_cmdline_user_args()
	if not only.is_empty():
		files = files.filter(func(f: String) -> bool: return f.trim_prefix("test_").trim_suffix(".gd") in only)
	files.sort()

	for file in files:
		catcher.take()
		var script: GDScript = load("res://tests/" + file)
		var load_errors := catcher.take()
		if script == null or not script.can_instantiate() or not load_errors.is_empty():
			failed += 1
			print("  FAIL  %s :: could not load" % file)
			for e in load_errors:
				print("          " + e)
			continue
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var suite: TestCase = script.new()
			suite.call(method_name)
			var problems: Array[String] = suite.failures.duplicate()
			for e in catcher.take():
				problems.append("error: " + e)
			if problems.is_empty():
				passed += 1
				print("  PASS  %s :: %s" % [file, method_name])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file, method_name])
				for p in problems:
					print("          " + p)

	OS.remove_logger(catcher)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
