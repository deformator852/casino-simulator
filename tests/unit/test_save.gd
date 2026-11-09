extends TestCase
## Saving and loading the whole game: a casino with halls of each kind, staff rooms,
## objects with earnings and dealers goes through JSON (as on disk) into a fresh
## game and comes back the same.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _summary(main: Main) -> Dictionary:
	var objs := []
	for o in main.objects:
		objs.append([o.id, o.anchor, o.rot, o.removable, o.profit, o.rounds, snappedf(o.rtp, 0.001), o.dealer, o.level])
	objs.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return {"money": main.money, "halls": main.halls.duplicate(), "themes": main.hall_themes.duplicate(),
		"kinds": main.hall_kinds.duplicate(), "expansions": main.expansions, "staff": main.staff_rooms.duplicate(),
		"objects": objs, "day": main.day, "license": main.license_level, "held": main.tournament.held,
		"tasks": main.challenges.tasks.duplicate(true), "tasks_done": main.challenges.done_total, "ads": main.marketing, "pool": main.specials.pool,
		"best_stars": main.best_stars, "millionaire_week": main.millionaire_week}


func test_round_trip() -> void:
	var a := _new_game()
	a.money = 500_000
	a.license_level = 3
	a.apply_upgrade("new_hall")
	a.apply_upgrade("new_sports")
	a.apply_upgrade("back:1")
	a.apply_upgrade("left:0")
	a.apply_upgrade("theme:1:vip")
	a.buy_staff_room("security")
	var table := a.place_object("card_table", Vector2i(a.halls[1].position.x + 2, 3), 0, true)
	a.hire_dealer(table, 2)
	table.profit = 1234
	table.rounds = 56
	table.rtp = 0.9
	a.upgrade_object(table)
	a.upgrade_object(table)
	check_eq(table.level, 2, "upgraded twice")
	a.challenges.done_total = 4
	a.challenges.tasks[0].done = true
	a.marketing = "radio"
	a.specials.pool = 43210
	a.best_stars = 4
	a.millionaire_week = 3
	a.tournament.held = 2
	var before := _summary(a)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(a._save_data()))
	a.free()
	var b := _new_game()
	b._load_game(saved)
	var after := _summary(b)
	for key: String in before:
		check_eq(after[key], before[key], key)
	b.free()


func test_old_save_gets_the_vault_and_defaults() -> void:
	var a := _new_game()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(a._save_data()))
	a.free()
	# What a save from before staff rooms, hall kinds and dealers looked like.
	saved.erase("staff_rooms")
	saved.erase("hall_kinds")
	for o: Dictionary in saved.objects:
		o.erase("dealer")
	var b := _new_game()
	b._load_game(saved)
	check(b.has_staff("vault"), "the vault comes with it")
	check_eq(b.hall_kinds, [""] as Array[String], "a plain hall")
	check_eq(b.objects.size(), saved.objects.size(), "every object back")
	b.free()


## Plays through the real files, in a folder of its own: never the player's saves.
func test_every_day_is_saved_to_the_games_slot() -> void:
	SaveGame.enabled = true
	SaveGame.dir = "user://test_saves/"
	SaveGame.next_start = -3
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	check_eq(SaveGame.active_slot, 3, "the game plays in the slot it was started in")
	main.money = 123_456

	var day_before := main.day
	main._end_day()
	var saved := SaveGame.read(3)
	check_eq(int(saved.get("day", 0)), day_before + 1, "the new day is in the slot")
	check_eq(int(saved.get("money", 0)), main.money, "with the money as it is now")
	check(not FileAccess.file_exists(SaveGame.path(3) + ".tmp"), "no side file left behind")
	check(not SaveGame.exists(1) and not SaveGame.exists(2), "other slots stay untouched")

	# Up to the end of the week, where the game waits for the player.
	while main.day % Main.WEEK_DAYS != 0:
		main._end_day()
	var last_day := main.day
	main._end_day()
	check_eq(int(SaveGame.read(3).get("day", 0)), last_day + 1, "the last day of a week is saved too")
	main._start_next_day()

	main.get_parent().remove_child(main)
	main.free()
	for f in DirAccess.get_files_at(SaveGame.dir):
		DirAccess.remove_absolute(SaveGame.dir + f)
	DirAccess.remove_absolute(SaveGame.dir)
	SaveGame.dir = SaveGame.SAVES_DIR
	SaveGame.enabled = false
	SaveGame.active_slot = 1
	Engine.time_scale = 1.0


func test_guests_stay_after_a_load() -> void:
	var a := _new_game()
	a._spawn_visitor("high_roller")
	a._spawn_visitor("tourist")
	var gone := a._spawn_visitor("regular")
	gone.leaving = true
	var v: Visitor = a.visitors[0]
	v.position = Vector3(2.0, 0.0, 3.0)
	v.wallet = 1234
	v.spent_total = 500
	v.won_total = 100
	v.rounds_left = 7
	v.mood = 77.0
	v.needs.drink = 42.0
	var data: Variant = JSON.parse_string(JSON.stringify(a._save_data()))
	a.queue_free()
	var b := _new_game()
	b._load_game(data)
	check_eq(b.visitors.size(), 2, "both guests back, the one on his way out not")
	var r: Visitor = b.visitors[0]
	check_eq(r.kind, "high_roller", "his kind")
	check_near(r.position.x, 2.0, 0.01, "where he stood")
	check_eq([r.wallet, r.spent_total, r.won_total, r.rounds_left], [1234, 500, 100, 7], "how his visit has gone")
	check_near(r.mood, 77.0, 0.01, "his mood")
	check_near(r.needs.drink, 42.0, 0.01, "his thirst")
	for i in 60:
		r.tick(0.1)
	check(r.state != Visitor.State.IDLE or r.get_target() != null, "and he carries on")
	check_eq(b.today.high_rollers, 1, "not counted as a new high roller")
	b.queue_free()


func test_a_save_from_before_has_no_guests() -> void:
	var a := _new_game()
	var data: Dictionary = JSON.parse_string(JSON.stringify(a._save_data()))
	data.erase("guests")
	a.queue_free()
	var b := _new_game()
	b._load_game(data)
	check_eq(b.visitors.size(), 0, "loads with an empty casino")
	b.queue_free()


func test_play_time_is_kept_and_shown() -> void:
	var main := _new_game()
	main.play_time = 3725.0
	var d: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var other := _new_game()
	other._load_game(d)
	check_near(other.play_time, 3725.0, 0.1, "back from the save")
	d.erase("play_time")
	other._load_game(d)
	check_eq(other.play_time, 0.0, "an old save starts from nothing")
	other.queue_free()
	TranslationServer.set_locale("en")
	check_eq(Hud.play_time_str(3725.0), "1 h 2 min", "hours and minutes")
	check_eq(Hud.play_time_str(10.0), "1 min", "under a minute")
