class_name TestCase
extends RefCounted
## Base class for tests. Extend it in a file named tests/test_*.gd and write
## methods named test_*. Run them all with:
##   godot --headless --script res://tests/run_tests.gd

var failures: Array[String] = []


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("expected %s but got %s %s" % [str(expected), str(actual), message])


func assert_true(condition: bool, message := "") -> void:
	if not condition:
		failures.append("expected true %s" % message)


func assert_false(condition: bool, message := "") -> void:
	if condition:
		failures.append("expected false %s" % message)


func assert_near(actual: float, expected: float, tolerance: float, message := "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("expected %s (± %s) but got %s %s" % [str(expected), str(tolerance), str(actual), message])
