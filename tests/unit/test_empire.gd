extends TestCase
## Empire: several casinos, one played, the others earning by themselves.


func test_income_of_a_casino_left_alone() -> void:
	check_eq(Empire.income_of([]), 0, "no history, no income")
	var h := []
	for net in [100, 1000, 2000, 3000, 4000]:
		h.append({"net": net})
	check_eq(Empire.income_of(h), roundi(2500 * Empire.PASSIVE_SHARE), "share of the last 4 weeks' average")
	check_eq(Empire.income_of([{"net": -5000}]), 0, "a losing casino costs nothing while away")


func test_opening_needs_the_license_and_money() -> void:
	var e := Empire.new()
	check_eq(e.open_problem(Empire.LICENSE - 1, 10_000_000), "license", "license")
	check_eq(e.open_problem(Empire.LICENSE, Empire.OPEN_PRICE - 1), "money", "money")
	check_eq(e.open_problem(Empire.LICENSE, Empire.OPEN_PRICE), "", "can open")
	e.add()
	check_eq(e.open_problem(Empire.LICENSE, 10_000_000), "max", "at most MAX")


func test_switching_keeps_each_casino() -> void:
	var e := Empire.new()
	var second := e.add()
	var next := e.switch({"objects": ["a"], "empire": {}}, [{"net": 1000}], second)
	check(next.is_empty(), "a casino not built yet starts empty")
	check_eq(e.active, second, "now in the second")
	check_eq(e.casinos[0].save.objects, ["a"], "the first is kept whole")
	check(not e.casinos[0].save.has("empire"), "without the empire inside it")
	check_eq(e.weekly_income(), roundi(1000 * Empire.PASSIVE_SHARE), "the first earns while away")
	var back := e.switch({"objects": ["b", "c"]}, [], 0)
	check_eq(back.objects, ["a"], "back to the first as it was")
	check(e.casinos[0].save.is_empty(), "the played one isn't kept twice")
	check_eq(e.casinos[1].save.objects, ["b", "c"], "the second is kept")


func test_save_round_trip_and_old_saves() -> void:
	var e := Empire.new()
	e.add()
	e.active = 1
	var f := Empire.new()
	f.from_save(JSON.parse_string(JSON.stringify(e.to_save())))
	check_eq(f.casinos.size(), 2, "two casinos")
	check_eq(f.active, 1, "the second played")
	var old := Empire.new()
	old.from_save({})
	check_eq(old.casinos.size(), 1, "a save from before is one casino")
	check_eq(old.active, 0, "played")
