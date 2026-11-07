class_name TestRunner
## Runs every "test_" method of the given TestSuite scripts and prints each
## failure. A game's tests/run_tests.gd passes its own suites plus
## GodotKitTests.SUITES and quits with 1 when anything failed. Each test is
## awaited, so a test may wait on a signal or a coroutine before it checks.


## Runs the suites (script paths) and returns the number of failed tests.
## Await it: tests may take more than a frame.
static func run(suites: Array) -> int:
	var passed := 0
	var failed := 0
	for path: String in suites:
		var script: GDScript = load(path)
		for method in script.get_script_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			var suite: TestSuite = script.new()
			await suite.call(test_name)
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				for failure in suite.failures:
					printerr("FAIL %s :: %s  %s" % [path.get_file(), test_name, failure])
	print("%d passed, %d failed" % [passed, failed])
	return failed
