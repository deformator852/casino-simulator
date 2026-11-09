extends TestCase
## The rate watch: which games it lists, its counts on the top bar, its "to normal" button.

const SCENE := "res://scenes/main.tscn"


func _place(main: Main, id: String) -> Placeable:
	for c: Vector2i in main._floor.keys():
		for r in 4:
			if main.can_place(id, c, r):
				return main.place_object(id, c, r, true)
	return null


func test_lists_games_off_their_normal_rate() -> void:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	var fair := _place(main, "slot_classic")
	var generous := _place(main, "slot_classic")
	var rigged := _place(main, "slot_classic")
	generous.rtp = fair.rtp + 0.1
	rigged.rtp = Main.RTP_MIN
	main._refresh_rtp_watch()

	var rows: Array = main._hud._rtp_rows
	check_eq(rows.size(), 2, "only the games off their rate")
	check_eq(main._hud._rtp_up.text, "1", "games above normal on the top bar")
	check_eq(main._hud._rtp_down.text, "1", "games below normal on the top bar")
	var low: Dictionary = rows.filter(func(r: Dictionary) -> bool: return not r.above)[0]
	check(low.illegal, "below the legal rate is flagged")

	main._reset_rtp(low.id)
	check_eq(rigged.rtp, rigged.def.game.rtp, "back to the catalog rate")
	check_eq(main._hud._rtp_rows.size(), 1, "and off the list")

	var high_id: int = main._hud._rtp_rows[0].id
	main._focus_game(high_id)
	check(main._selected == generous, "a click on a row selects the game")
	main.queue_free()


func test_slots_pay_back_their_rate_mostly_in_small_prizes() -> void:
	var slot := Placeable.new()
	slot.def = Catalog.ITEMS.slot_aqua
	var sum := 0
	var big := 0
	var n := 200000
	for i in n:
		var m := slot._roll_pays(Placeable.SLOT_PAYS, slot.def.game.rtp)
		sum += m
		if m >= Placeable.BIG_WIN:
			big += 1
	check_near(float(sum) / n, slot.def.game.rtp, 0.01, "the machine's rate")
	check(big < n * 0.01, "big prizes are rare, got %d" % big)
	slot.free()


func test_games_pay_a_house_edge_within_the_law() -> void:
	for id: String in Catalog.ITEMS:
		var g: Dictionary = Catalog.ITEMS[id].get("game", {})
		if g.has("rtp") and g.type != "sports":
			check(g.rtp >= Main.LEGAL_RTP and g.rtp <= 0.87, "%s pays %.2f" % [id, g.rtp])


func test_old_saves_move_to_the_new_rates() -> void:
	check_near(Main.new_pay_rate("slot_aqua", 0.85), Catalog.ITEMS.slot_aqua.game.rtp, 0.001, "the old default moves")
	check_near(Main.new_pay_rate("slot_aqua", 0.7), 0.7, 0.001, "a rate the player set stays")
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	check_eq(main._save_data().pay_rates, Main.PAY_RATES, "a new save is on the new rates")
	main.queue_free()


func test_high_rollers_bet_near_the_maximum() -> void:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	var v := Visitor.new()
	v.main = main
	v.kind = "high_roller"
	var lo := 1 << 30
	var hi := 0
	for i in 500:
		var b := v._bet(100, 1000)
		lo = mini(lo, b)
		hi = maxi(hi, b)
	check(lo >= roundi(1000 * Visitor.RICH_BET_FROM) and lo < 700 and hi > 950 and hi <= 1000, "from %d to %d" % [lo, hi])
	v.free()
	main.queue_free()
