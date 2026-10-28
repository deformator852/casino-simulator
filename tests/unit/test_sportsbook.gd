extends TestCase
## Sportsbook: chances, odds, the day's plan, bets and the match from kick-off to payout.


func _book(seed_value := 7) -> Sportsbook:
	var sb := Sportsbook.new()
	sb.rng.seed = seed_value
	return sb


func _match(lam: Array[float]) -> Sportsbook.Match:
	var m := Sportsbook.Match.new()
	m.home = "HOME"
	m.away = "AWAY"
	m.start = 12.0
	m.lam = lam
	m.p = Sportsbook.chances(lam)
	return m


func test_chances_add_up_and_favour_the_stronger_side() -> void:
	for pair: Array in [[1.45, 1.15], [3.0, 0.4], [0.3, 2.8], [1.0, 1.0]]:
		var p := Sportsbook.chances([float(pair[0]), float(pair[1])])
		check_near(p[0] + p[1] + p[2], 1.0, 1e-6, "sum for %s" % [pair])
	var strong := Sportsbook.chances([3.0, 0.4])
	check(strong[0] > 0.8, "a much stronger home side wins most of the time (%.2f)" % strong[0])
	var even := Sportsbook.chances([1.0, 1.0])
	check_near(even[0], even[2], 1e-6, "equal sides")


func test_odds_hold_the_margin() -> void:
	var m := _match([1.4, 1.1])
	var o := Sportsbook.odds(m, 0.94)
	for i in 3:
		check_near(o[i], snappedf(0.94 / m.p[i], 0.05), 1e-6, "odds %d" % i)
	# The book over the three outcomes is about 1 / payout rate (rounding aside).
	check_near(1.0 / o[0] + 1.0 / o[1] + 1.0 / o[2], 1.0 / 0.94, 0.03, "overround")
	check(Sportsbook.odds(_match([3.5, 0.25]), 0.5)[0] >= Sportsbook.MIN_ODDS, "never below the minimum")


func test_plan_skips_started_matches() -> void:
	var sb := _book()
	sb.plan(0.0)
	check_eq(sb.matches.size(), Sportsbook.MATCH_HOURS.size(), "a full day")
	var teams := {}
	for m in sb.matches:
		teams[m.home] = true
		teams[m.away] = true
	check_eq(teams.size(), sb.matches.size() * 2, "no team plays twice")
	sb.plan(13.0)
	check_eq(sb.matches.size(), 2, "the noon match is gone")


func test_betting_window() -> void:
	var sb := _book()
	sb.plan(0.0)
	var first := sb.matches[0]
	check(sb.open_match(first.start - Sportsbook.BETTING_OPENS - 0.1) == null, "closed before the window")
	check(sb.open_match(first.start - 1.0) == first, "open in the window")


func test_stake_limits() -> void:
	var sb := _book()
	for i in 50:
		var stake := sb.stake_for(300, false, [10, 1000])
		check(stake >= 10 and stake <= 300, "stake %d within the limits and the wallet" % stake)
	check_eq(sb.stake_for(5, false, [10, 1000]), 0, "can't afford the minimum")
	check(sb.stake_for(20000, true, [10, 1000]) >= 500, "a rich guest bets big")


func test_match_from_kickoff_to_payout() -> void:
	var sb := _book()
	sb.plan(0.0)
	var m := sb.matches[0]
	var home_bet := sb.take_bet(m, null, null, Sportsbook.Outcome.HOME, 100, 0.94)
	var away_bet := sb.take_bet(m, null, null, Sportsbook.Outcome.AWAY, 50, 0.94)
	check_eq(m.total_staked(), 150, "staked")
	check_eq(m.casino_result(Sportsbook.Outcome.HOME), 150 - roundi(100 * home_bet.odds), "risk if home wins")
	var events := {"started": 0, "goals": 0, "finished": 0}
	var paid := []
	sb.match_started.connect(func(_m: Sportsbook.Match) -> void: events.started += 1)
	sb.goal_scored.connect(func(_m: Sportsbook.Match, _side: int) -> void: events.goals += 1)
	sb.match_finished.connect(func(_m: Sportsbook.Match, wins: Array[Sportsbook.Bet]) -> void:
		events.finished += 1
		paid.append_array(wins))
	var h := m.start - 0.5
	while h < m.start + Sportsbook.MATCH_LENGTH + 0.5:
		sb.tick(h, -1)
		h += 0.05
	check_eq(events.started, 1, "kicked off once")
	check_eq(events.finished, 1, "finished once")
	check_eq(events.goals, m.goals[0] + m.goals[1], "a signal per goal")
	check_eq(m.state, "done", "state")
	var winner := home_bet if m.outcome() == Sportsbook.Outcome.HOME else away_bet if m.outcome() == Sportsbook.Outcome.AWAY else null
	check_eq(paid.size(), 0 if winner == null else 1, "winning bets")
	if winner:
		check_eq(winner.payout, roundi(winner.stake * winner.odds), "payout = stake × odds")


func test_fans_come_through_the_window() -> void:
	var sb := _book()
	sb.plan(0.0)
	var m := sb.matches[0]
	var fans := [0]
	sb.fan_due.connect(func(fm: Sportsbook.Match) -> void:
		if fm == m:
			fans[0] += 1)
	var h := 0.0
	while h < m.start:
		sb.tick(h, 2)
		h += 0.02
	check(fans[0] >= Sportsbook.FANS.x + 2 and fans[0] <= mini(Sportsbook.MAX_FANS, Sportsbook.FANS.y + 2),
		"fans for the match: %d" % fans[0])
	var sb2 := _book()
	sb2.plan(0.0)
	var none := [0]
	sb2.fan_due.connect(func(_m: Sportsbook.Match) -> void: none[0] += 1)
	sb2.tick(sb2.matches[0].start - 1.0, -1)
	check_eq(none[0], 0, "no fans without a counter")
