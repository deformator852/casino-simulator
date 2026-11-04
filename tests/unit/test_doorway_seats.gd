extends TestCase
## A game may stand right up to a partition with its seats reached from the doorway:
## the row along the wall has no gap at the partition, in a real game with real paths.

const SCENE := "res://scenes/main.tscn"
const FLUSH_ROW := Main.H - 2  # a bar turned away from the street stands on the last two rows


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 5_000_000
	main.license_level = License.HALLS.size()
	return main


func _spot_is_in_a_doorway(main: Main, o: Placeable) -> bool:
	return o.seats.any(func(st: Dictionary) -> bool: return main.plan.doorways.has(st.access))


func test_a_bar_stands_up_to_the_partition() -> void:
	var main := _new_game()
	check(main.apply_upgrade("new_hall"), "the second hall opens")
	var x: int = main.halls[1].position.x
	for a: Vector2i in [Vector2i(x, FLUSH_ROW), Vector2i(x - 3, FLUSH_ROW)]:
		check(main.can_place("bar", a, 2), "on either side of it at %s" % a)
		var bar := main.place_object("bar", a, 2, false)
		check(_spot_is_in_a_doorway(main, bar), "a stool is reached from the doorway")
		for st: Dictionary in bar.seats:
			check(not main.find_path(Vector3(main.door_x[0] + 0.5, 0, Main.H + 1.5), st.access).is_empty(), "every stool can be walked to")
	main.queue_free()


func test_nothing_stands_in_the_doorway_itself() -> void:
	var main := _new_game()
	check(main.apply_upgrade("new_hall"), "the second hall opens")
	var x: int = main.halls[1].position.x
	for z: int in Main.HALL_DOOR_ROWS:
		check_eq(main.placement_problem("plant", Vector2i(x, z), 0), FloorPlan.NO_FLOOR, "no plant in it, row %d" % z)
	main.queue_free()


func test_stays_when_a_doorway_opens_at_its_standing_spot() -> void:
	var main := _new_game()
	var end: int = main.halls[0].end.x
	var bar := main.place_object("bar", Vector2i(end - 3, FLUSH_ROW), 2, false)
	var cells := bar.cells.duplicate()
	check(main.apply_upgrade("new_hall"), "the hall opens")
	check(not bar.removed, "not moved away")
	check_eq(bar.cells, cells, "right where it was")
	check(_spot_is_in_a_doorway(main, bar), "a stool is now reached from the doorway")
	main.queue_free()


func test_stays_after_saving_and_loading() -> void:
	var main := _new_game()
	check(main.apply_upgrade("new_hall"), "the second hall opens")
	var a := Vector2i(main.halls[1].position.x, FLUSH_ROW)
	var cells := main.place_object("bar", a, 2, false).cells.duplicate()
	var money_saved := main.money
	var saved: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var back := _new_game()
	back._load_game(saved)
	var bars := back.objects.filter(func(o: Placeable) -> bool: return o.id == "bar" and not o.removed)
	check_eq(bars.size(), 1, "still there after loading")
	check_eq((bars[0] as Placeable).cells, cells, "in the same place")
	check_eq(back.money, money_saved, "no money back for it")
	back.queue_free()
