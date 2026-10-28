extends SceneTree
## Runs the unit tests in tests/unit (files test_*.gd extending TestCase) and quits
## with code 1 if any check failed. A script error inside a test (which only stops
## that test) counts as a failure too: an engine logger catches it.
##
## godot --headless --path . --script tests/run_tests.gd

const DIR := "res://tests/unit/"


class ErrorCatcher extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		errors.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function])


var _done := false


## On the first frame, not in _initialize: the tree runs by then, so a test can
## add the game's scene and it gets _ready.
func _process(_delta: float) -> bool:
	if not _done:
		_done = true
		_run_all()
	return false


func _run_all() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var total := 0
	var failed: Array[String] = []
	var files := DirAccess.get_files_at(DIR)
	files.sort()
	for f in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var test: TestCase = (load(DIR + f) as GDScript).new()
		catcher.errors.clear()
		var count := test.run()
		for e in catcher.errors:
			test.failures.append("script error: " + e)
		total += count
		print("%-28s %2d tests  %s" % [f, count, "ok" if test.failures.is_empty() else "%d FAILED" % test.failures.size()])
		for msg in test.failures:
			failed.append("%s: %s" % [f, msg])
	print("")
	for msg in failed:
		print("FAIL ", msg)
	print("%d tests, %d failed" % [total, failed.size()])
	quit(1 if not failed.is_empty() else 0)
