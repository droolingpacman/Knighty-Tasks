extends SceneTree
## Headless test runner. From the project folder:
##   godot --headless --import            (first time only, builds the class cache)
##   godot --headless --script res://tests/run_tests.gd
## Exits with code 1 if any test fails, so automated builds can catch it.


func _initialize() -> void:
	var passed := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at("res://tests")).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd"
	)
	files.sort()

	for file in files:
		var script: GDScript = load("res://tests/" + file)
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var suite: TestCase = script.new()
			suite.call(method_name)
			if suite.failures.is_empty():
				passed += 1
				print("  PASS  %s :: %s" % [file, method_name])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file, method_name])
				for failure in suite.failures:
					print("          " + failure)

	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
