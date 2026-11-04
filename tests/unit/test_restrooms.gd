extends TestCase
## A restroom goes against any wall of its hall and stays when the halls change around
## it: it follows a wall that moved, makes way for a new doorway and is never just lost.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 5_000_000
	main.license_level = License.HALLS.size()
	return main


func _restrooms(main: Main) -> Array:
	return main.objects.filter(func(o: Placeable) -> bool: return o.id == "restroom" and not o.removed)


func _all_at_walls(main: Main) -> bool:
	return _restrooms(main).all(func(o: Placeable) -> bool: return main.plan.against_wall(o.cells, o.rot))


func test_on_both_sides_of_a_partition() -> void:
	var main := _new_game()
	check(main.apply_upgrade("new_hall"), "the second hall opens")
	var x: int = main.halls[1].position.x
	check(main.can_place("restroom", Vector2i(x - 1, 4), 3), "at the first hall's side")
	check(main.can_place("restroom", Vector2i(x, 4), 1), "at the second hall's side")
	check(not main.can_place("restroom", Vector2i(x - 2, 4), 3), "not a cell away")
	main.queue_free()


func test_stays_when_a_hall_opens_next_to_it() -> void:
	var main := _new_game()
	var end: int = main.halls[0].end.x
	var wc := main.place_object("restroom", Vector2i(end - 1, 4), 3, false)
	check(main.apply_upgrade("new_hall"), "the hall opens")
	check_eq(_restrooms(main).size(), 1, "still there")
	check(not wc.removed, "the same one, not even moved")
	main.queue_free()


func test_makes_way_for_a_new_doorway() -> void:
	var main := _new_game()
	var end: int = main.halls[0].end.x
	var row: int = Main.HALL_DOOR_ROWS[0]
	main.place_object("restroom", Vector2i(end - 1, row), 3, false)
	var money_before := main.money
	check(main.apply_upgrade("new_hall"), "the hall opens")
	check_eq(_restrooms(main).size(), 1, "moved, not lost")
	check(_all_at_walls(main), "against a wall")
	var door := Vector2i(end - 1, row)
	check(not (_restrooms(main)[0] as Placeable).cells.has(door), "out of the doorway")
	check(main.money < money_before, "not refunded: the hall was paid for")
	main.queue_free()


func test_follows_its_wall_when_the_hall_grows() -> void:
	for side: Array in [["back:0", Vector2i(3, 0), 0, Vector2i(0, -3)], ["right:0", Vector2i(11, 2), 3, Vector2i(3, 0)], ["left:0", Vector2i(0, 9), 1, Vector2i(-3, 0)]]:
		var main := _new_game()
		var wc := main.place_object("restroom", side[1], side[2], false)
		wc.rounds = 77
		var visits_at: Vector2i = wc.anchor
		check(main.apply_upgrade(side[0]), side[0])
		var now: Array = _restrooms(main)
		check_eq(now.size(), 1, "still one after " + side[0])
		var moved: Placeable = now[0]
		check_eq(moved.anchor, visits_at + (side[3] as Vector2i), "at the new wall after " + side[0])
		check_eq(moved.rot, side[2], "facing the same way")
		check_eq(moved.rounds, 77, "with its count")
		main.queue_free()


func test_not_on_the_sportsbook_screen() -> void:
	var main := _new_game()
	check(main.apply_upgrade("new_sports"), "the sportsbook opens")
	var r: Rect2i = main.halls[1]
	var mid := r.position.x + r.size.x / 2
	check(not main.can_place("restroom", Vector2i(mid, r.position.y), 0), "not under its screen")
	check(main.can_place("restroom", Vector2i(r.end.x - 1, 1), 3), "its side wall will do")
	# A restroom from before this rule moves off the screen by itself.
	main.place_object("restroom", Vector2i(mid, r.position.y), 0, false)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var back := _new_game()
	back._load_game(saved)
	check_eq(_restrooms(back).size(), 1, "kept when loaded")
	check(_all_at_walls(back), "and off the screen")
	back.queue_free()


func test_stays_after_saving_and_loading() -> void:
	var main := _new_game()
	var end: int = main.halls[0].end.x
	main.place_object("restroom", Vector2i(end - 1, 4), 3, false)
	check(main.apply_upgrade("new_hall"), "the hall opens")
	var money_saved := main.money
	var saved: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var back := _new_game()
	back._load_game(saved)
	check_eq(_restrooms(back).size(), 1, "still there after loading")
	check_eq(back.money, money_saved, "no money back for it")
	back.queue_free()


func test_a_restroom_left_mid_hall_in_an_old_save_goes_to_a_wall() -> void:
	var main := _new_game()
	main.place_object("restroom", Vector2i(3, 0), 0, false)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	for o: Dictionary in saved.objects:
		if o.id == "restroom":
			o.y = 5
	var back := _new_game()
	back._load_game(saved)
	check_eq(_restrooms(back).size(), 1, "kept")
	check(_all_at_walls(back), "and at a wall")
	back.queue_free()


func test_the_ghost_turns_its_back_to_the_wall() -> void:
	var main := _new_game()
	var d: Dictionary = Catalog.ITEMS["restroom"]
	main._build_rot = 0
	# Over the right wall of the hall, facing it the wrong way.
	check(main._turn_ghost_to_wall(d, Vector3(11.5, 0, 3.0)), "it turns")
	check_eq(main._build_rot, 3, "with its back to that wall")
	check(not main._turn_ghost_to_wall(d, Vector3(11.5, 0, 3.0)), "and stays so")
	main._build_rot = 0
	check(not main._turn_ghost_to_wall(d, Vector3(6.0, 0, 6.0)), "in the middle of the hall nothing to turn to")
	check_eq(main._build_rot, 0, "so it doesn't")
	main.queue_free()
