extends TestCase
## The special items of the top licenses: the jackpot's pool, the coins, the evening show.


func test_every_license_opens_games_and_a_special_item() -> void:
	for level in range(4, License.MAX_LEVEL + 1):
		var games := 0
		var special := 0
		for id: String in Catalog.ITEMS:
			var d: Dictionary = Catalog.ITEMS[id]
			if License.item_level(id) == level:
				games += 1 if d.category == "game" else 0
				special += 1 if d.has("special") else 0
		check(games >= 1, "license %d opens a game" % level)
		check_eq(special, 1, "license %d opens a special item" % level)


func test_pool_grows_and_a_win_takes_it_all() -> void:
	var s := Specials.new()
	s.rng.seed = 7
	var bets := 0
	var prize := 0
	while prize == 0:
		var before := s.pool
		prize = s.jackpot_round(1000)
		bets += 1
		if prize == 0:
			check_eq(s.pool, before + 30, "3% of the bet goes to the pool")
		check(bets < 100000, "someone wins eventually")
		if bets >= 100000:
			return
	check(prize > Specials.JACKPOT_SEED, "the prize is what has grown")
	check_eq(s.pool, Specials.JACKPOT_SEED, "the pool starts over")


func test_pool_draws_guests_up_to_a_limit() -> void:
	var s := Specials.new()
	check_eq(s.jackpot_attract(), 1, "the seed")
	s.pool = 1 << 30
	check_eq(s.jackpot_attract(), Specials.JACKPOT_ATTRACT_MAX, "capped")


func test_coins_stay_in_range() -> void:
	var s := Specials.new()
	for i in 200:
		var c := s.wish_coin(false)
		check(c >= Specials.WISH_COIN[0] and c <= Specials.WISH_COIN[1], "an ordinary coin")
		var r := s.wish_coin(true)
		check(r >= Specials.WISH_COIN_RICH[0] and r <= Specials.WISH_COIN_RICH[1], "a rich guest's coin")


func test_one_show_a_day_and_only_with_a_stage() -> void:
	var s := Specials.new()
	check(not s.update_show(21.5, 1, false), "no stage, no show")
	check(not s.show_running, "not running")
	check(not s.update_show(20.0, 1, true), "too early")
	check(s.update_show(21.0, 1, true), "starts at its hour")
	check(s.show_running, "running")
	check(not s.update_show(21.5, 1, true), "starts once")
	check(s.show_running, "still running")
	check(not s.update_show(21.6, 1, false), "the stage was sold")
	check(not s.show_running, "the show is over")
	check(not s.update_show(21.7, 1, true), "a new stage brings no second show that day")
	check(not s.update_show(23.5, 1, true), "over by the end of its hours")
	check(s.update_show(21.0, 2, true), "the next day")


func test_save_keeps_the_pool_and_the_shown_day() -> void:
	var s := Specials.new()
	s.pool = 42000
	s.update_show(21.0, 3, true)
	var t := Specials.new()
	t.from_save(s.to_save())
	check_eq(t.pool, 42000, "pool")
	check(not t.update_show(21.5, 3, true), "no second show after loading")
	var old := Specials.new()
	old.from_save({})
	check_eq(old.pool, Specials.JACKPOT_SEED, "an old save starts from the seed")
