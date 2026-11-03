extends TestCase
## Security: who sees what, the odds of catching a cheater, when the player is asked.


func _rate(guards: int, pro: bool, cameras: bool, kind: String) -> float:
	var s := Security.new()
	s.rng.seed = 99
	var hits := 0
	for i in 20000:
		if s.catch_roll(guards, pro, cameras) == kind:
			hits += 1
	return hits / 20000.0


func test_sight() -> void:
	check(Security.sees(Vector3.ZERO, Vector3(Security.GUARD_SIGHT - 0.1, 0, 0)), "close enough")
	check(not Security.sees(Vector3.ZERO, Vector3(Security.GUARD_SIGHT + 0.1, 0, 0)), "too far")


func test_catch_odds() -> void:
	check_eq(_rate(0, false, false, "spot") + _rate(0, false, false, "camera"), 0.0, "nobody watching")
	check_near(_rate(1, false, false, "spot"), Security.GUARD_CATCH, 0.01, "one guard")
	check_near(_rate(20, false, false, "spot"), Security.GUARD_CATCH_MAX, 0.01, "many guards, capped")
	check_near(_rate(0, true, false, "spot"), Security.DEALER_CATCH, 0.01, "a pro dealer")
	check_near(_rate(0, false, true, "camera"), Security.CAMERA_CATCH, 0.01, "cameras")
	# Cameras only count when nobody on the spot caught him.
	var both := _rate(1, false, true, "camera")
	check_near(both, (1.0 - Security.GUARD_CATCH) * Security.CAMERA_CATCH, 0.01, "cameras after a guard")


func test_counters_noticed_by_dealer_level() -> void:
	var s := Security.new()
	s.rng.seed = 5
	var none := 0
	for i in 1000:
		if s.counter_noticed(0):
			none += 1
	check_eq(none, 0, "no dealer notices nothing")


func test_when_to_ask() -> void:
	check_eq(Security.ask_at(false, 0, false), Security.WINNER_ASK, "a guest the first time")
	check_eq(Security.ask_at(true, 0, false), Security.WINNER_ASK_RICH, "a rich guest the first time")
	check_eq(Security.ask_at(false, 1500, false), 1500 + Security.WINNER_ASK, "again after as much more")
	check_eq(Security.ask_at(false, 1500, true), 1500 + Security.COUNTER_REASK, "a known counter sooner")
	check_eq(Security.ask_at(false, 0, false, 1000.0), roundi(1000.0 * Security.WINNER_BETS), "high stakes need a bigger win")
	check_eq(Security.ask_at(false, 0, false, 30.0), Security.WINNER_ASK, "cheap games keep the floor")


func test_winner_cards_are_spaced() -> void:
	var gap := Security.WINNER_CARD_GAP
	check(Security.winner_card_allowed(0, 1000.0, 1000.0 - gap), "long enough ago")
	check(not Security.winner_card_allowed(0, 1000.0, 1000.0 - gap + 1.0), "too soon")
	check(not Security.winner_card_allowed(1, 1000.0, 0.0), "one is still waiting")
	check(Security.winner_card_allowed(0, 100.0, 1000.0), "an earlier save was loaded")
