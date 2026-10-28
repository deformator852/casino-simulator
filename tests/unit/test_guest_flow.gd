extends TestCase
## GuestFlow: how often guests come, which kinds, how many fit.

func _no_event(_kind: String) -> float:
	return 1.0


func test_more_attraction_more_guests() -> void:
	var dull := GuestFlow.interval(GuestFlow.RUSH_HOUR, 2, 1.0, 0, 10)
	var bright := GuestFlow.interval(GuestFlow.RUSH_HOUR, 40, 1.0, 0, 10)
	check(bright < dull, "an attractive casino gets guests faster (%.1f < %.1f s)" % [bright, dull])


func test_evening_rush() -> void:
	var evening := GuestFlow.interval(GuestFlow.RUSH_HOUR, 10, 1.0, 0, 10)
	var morning := GuestFlow.interval(GuestFlow.RUSH_HOUR - 12.0, 10, 1.0, 0, 10)
	check(evening < morning, "busier in the evening")


func test_packed_casino_slows_down() -> void:
	var empty := GuestFlow.interval(GuestFlow.RUSH_HOUR, 10, 1.0, 0, 10)
	var packed := GuestFlow.interval(GuestFlow.RUSH_HOUR, 10, 1.0, 30, 10)
	check(packed > empty, "fewer newcomers when packed")


func test_events_bring_more() -> void:
	var plain := GuestFlow.interval(15.0, 10, 1.0, 0, 10)
	var busy := GuestFlow.interval(15.0, 10, 2.0, 0, 10)
	check(busy < plain, "a bigger flow is faster")
	check(busy >= 1.37 / 2.0, "but never below the minimum")


func test_capacity() -> void:
	check_eq(GuestFlow.capacity(0, 0), 1, "an empty casino")
	check_eq(GuestFlow.capacity(8, 0), 11, "seats at games")
	check_eq(GuestFlow.capacity(8, 6), 17, "plus fans")
	check(GuestFlow.room_for_one_more(11, 10), "a little over capacity")
	check(not GuestFlow.room_for_one_more(12, 10), "but not more")


func test_attraction() -> void:
	check_eq(GuestFlow.attraction(50.0, 0, 0, false, false, 4), 5, "a new casino")
	check_eq(GuestFlow.attraction(50.0, 0, 10, false, false, 4), 15, "items add")
	check_eq(GuestFlow.attraction(50.0, 0, 0, true, false, 4), 9, "a match on")
	check_eq(GuestFlow.attraction(50.0, 0, 0, false, true, 4), 7, "bets open")
	check_eq(GuestFlow.attraction(0.0, 0, 0, false, false, 4), 1, "never below 1")


func test_kinds_by_day() -> void:
	var day1 := GuestFlow.kind_weights(50.0, 0, 0.0, 1, _no_event)
	check_eq(day1.cheater, 0.0, "no cheaters on day 1")
	check_eq(day1.counter, 0.0, "no counters on day 1")
	var day5 := GuestFlow.kind_weights(50.0, 0, 0.0, 5, _no_event)
	check(day5.cheater > 0.0 and day5.counter > 0.0, "later they come")
	var vip := GuestFlow.kind_weights(50.0, 2, 0.0, 5, _no_event)
	check(vip.high_roller > day5.high_roller, "VIP halls bring high rollers")
	var none := GuestFlow.kind_weights(50.0, 0, 0.0, 5, func(k: String) -> float: return 0.0 if k == "cheater" else 1.0)
	check_eq(none.cheater, 0.0, "an event can keep a kind away")


func test_pick_kind_follows_weights() -> void:
	var f := GuestFlow.new()
	f.rng.seed = 3
	var counts := {}
	for i in 5000:
		var k := f.pick_kind({"tourist": 3.0, "student": 1.0, "cheater": 0.0})
		counts[k] = counts.get(k, 0) + 1
	check(not counts.has("cheater"), "a kind with no weight never comes")
	check_near(counts.get("tourist", 0) / 5000.0, 0.75, 0.03, "by weight")
