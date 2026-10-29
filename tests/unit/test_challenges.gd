extends TestCase
## Challenges: the tasks of the week.


func _stats(values: Dictionary) -> Dictionary:
	var s := Main._empty_stats()
	s.net = 0
	s.merge(values, true)
	return s


func test_plan_picks_what_the_casino_can_do() -> void:
	var c := Challenges.new()
	for i in 50:
		c.rng.seed = i
		c.plan(1, {}, [])
		check_eq(c.tasks.size(), Challenges.PER_WEEK, "tasks a week (%d)" % i)
		var kinds := c.tasks.map(func(t: Dictionary) -> String: return t.kind)
		check(kinds[0] != kinds[1], "two different tasks (%d)" % i)
		for k: String in kinds:
			check(k not in ["bar", "sports", "tournament"], "%s needs something the casino lacks" % k)


func test_targets_grow_with_license_and_last_week() -> void:
	check(Challenges.target("guests", 2, {}) > Challenges.target("guests", 0, {}), "higher license, higher target")
	check_eq(Challenges.target("guests", 0, {"guests": 100}), 115, "15% over last week")
	check_eq(Challenges.target("profit", 0, {"net": 10_000}), 11_500, "rounded to $500")
	check_eq(Challenges.target("profit", 0, {"net": -5000}), Challenges.POOL.profit.target[0], "a bad week keeps the base")


func test_tasks_complete_once_and_pay() -> void:
	var c := Challenges.new()
	c.tasks = [{"kind": "guests", "target": 10, "reward": 100, "done": false},
		{"kind": "caught", "target": 2, "reward": 100, "done": false}]
	var got: Array = []
	c.completed.connect(func(t: Dictionary) -> void: got.append(t.kind))
	c.update(_stats({"guests": 9, "caught": 2}))
	check_eq(got, ["caught"], "only the reached one")
	c.update(_stats({"guests": 12, "caught": 3}))
	check_eq(got, ["caught", "guests"], "each once")
	check_eq(c.done_total, 2, "counted for the last license")
	var rows := c.rows(_stats({"guests": 40, "caught": 3}))
	check_eq(rows[0].value, 10, "progress shown up to the target")


func test_save_round_trip() -> void:
	var c := Challenges.new()
	c.plan(3, {"guests": 50}, ["bar", "sports", "cards"])
	c.tasks[0].done = true
	c.done_total = 7
	var d := Challenges.new()
	d.from_save(JSON.parse_string(JSON.stringify(c.to_save())))
	check_eq(d.tasks, c.tasks, "tasks")
	check_eq(d.done_total, 7, "done total")
	var e := Challenges.new()
	e.from_save({"tasks": [{"kind": "removed_kind", "target": 1, "reward": 1, "done": false}]})
	check_eq(e.tasks.size(), 0, "unknown kinds from old saves are dropped")
