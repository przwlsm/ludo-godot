class_name TestSuite
extends RefCounted
## Base for test files. Every method starting with "test_" is run by TestRunner,
## each on a fresh instance.

var failures: Array[String] = []


func expect_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("expected %s, got %s. %s" % [str(expected), str(actual), message])


func expect_true(condition: bool, message := "") -> void:
	if not condition:
		failures.append("expected true. %s" % message)


func expect_false(condition: bool, message := "") -> void:
	if condition:
		failures.append("expected false. %s" % message)


func expect_null(value: Variant, message := "") -> void:
	if value != null:
		failures.append("expected null, got %s. %s" % [str(value), message])
