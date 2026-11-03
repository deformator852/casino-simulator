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
