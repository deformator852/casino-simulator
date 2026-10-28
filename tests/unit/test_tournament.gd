extends TestCase
## The weekly poker tournament: booking rules, the clock, buy-ins and the pool.


func test_booking_rules() -> void:
	var t := Tournament.new()
	check_eq(t.block_reason(1), "", "free in a new week")
	check(not t.book(1, 10.0), "booked during the day waits for the evening")
	check_eq(t.at, float(Tournament.HOUR), "start hour")
	check_eq(t.block_reason(1), "HUD_TOURNAMENT_BOOKED", "already booked")
	var evening := Tournament.new()
	check(evening.book(1, 21.0), "in the evening it starts at once")
	evening.start(100.0)
	check_eq(evening.block_reason(1), "HUD_TOURNAMENT_RUNNING", "running")
	evening.finish([])
	check_eq(evening.block_reason(1), "HUD_TOURNAMENT_NEXT_WEEK", "one a week")
	check_eq(evening.block_reason(2), "", "next week again")


func test_clock() -> void:
	var t := Tournament.new()
	t.book(1, 10.0)
	check_eq(t.tick(1.0, 19.9), "", "not yet")
	check_eq(t.tick(1.0, 20.0), "start", "due at the hour")
	t.start(5.0)
	check(t.running(), "running")
	check_eq(t.tick(3.0, 20.5), "", "still on")
	check_eq(t.tick(3.0, 21.0), "end", "over")


func test_buyins_and_pool() -> void:
	var t := Tournament.new()
	t.start(10.0)
	var a := RefCounted.new()
	var b := RefCounted.new()
	check(t.can_join(a, Tournament.BUYIN), "can pay")
	check(not t.can_join(a, Tournament.BUYIN - 1), "can't pay")
	t.join(a)
	check(not t.can_join(a, 10000), "pays once")
	t.join(b)
	var r := t.finish([b])
	check_eq(r.players, 2, "players")
	check_eq(r.pool, 2 * Tournament.BUYIN, "pool")
	check_eq(r.prize, roundi(r.pool * (1.0 - Tournament.RAKE)), "prize after the rake")
	check(r.winner == b, "the winner is one still here")
	check_eq(t.held, 1, "counted")
	check(not t.running(), "over")


func test_nobody_left_keeps_the_prize_in_the_casino() -> void:
	var t := Tournament.new()
	t.start(10.0)
	t.join(RefCounted.new())
	var r := t.finish([])
	check_eq(r.prize, 0, "no prize paid to nobody")
	check(r.winner == null, "no winner")
	check(r.reputation >= Tournament.REP, "still good for the reputation")
