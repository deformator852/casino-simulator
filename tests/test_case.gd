class_name TestCase
extends RefCounted
## Base of the unit tests in tests/unit: every method named test_* is a test.
## The checks record failures instead of stopping, so one run shows them all.

var failures: Array[String] = []
var _test := ""


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append("%s: %s" % [_test, what])


func check_eq(got: Variant, want: Variant, what := "") -> void:
	check(got == want, "%s expected %s, got %s" % [what, str(want), str(got)])


func check_near(got: float, want: float, eps: float, what := "") -> void:
	check(absf(got - want) <= eps, "%s expected %.4f ± %.4f, got %.4f" % [what, want, eps, got])


## Runs every test_* method; returns how many ran.
func run() -> int:
	var count := 0
	for m in get_method_list():
		var name: String = m.name
		if name.begins_with("test_"):
			_test = name
			call(name)
			count += 1
	return count
