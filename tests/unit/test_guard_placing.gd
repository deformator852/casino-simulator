extends TestCase
## A guard doesn't block anybody: he can stand in a one-wide aisle between rows of
## machines and on a seat's standing spot, and guests still get to their seats.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 500_000
	return main


func _slot(main: Main) -> Placeable:
	for c: Vector2i in main._floor.keys():
		if main.can_place("slot_classic", c, 0):
			return main.place_object("slot_classic", c, 0, false)
	return null


func test_on_a_seats_spot_the_seat_still_works() -> void:
	var main := _new_game()
	var slot := _slot(main)
	var spot: Vector2i = slot.seats[0].access
	check(not main.can_place("plant", spot, 0), "other things can't stand there")
	check(main.can_place("security", spot, 0), "a guard can")
	var guard := main.place_object("security", spot, 0, false)
	check(not main._astar.is_point_solid(spot), "people walk through his cell")
	check(main._reachable_cells().has(spot), "the seat can still be reached")
	check(not main.find_path(main.cell_center(main._door_inside()), spot).is_empty(), "there is a way to it")
	check(not main.can_place("plant", spot, 0), "and nothing else goes on top of him")
	check(not main.can_place("security", spot, 0), "not even a second guard")
	main.sell_object(guard)
	check(main.plan.reserved.has(spot), "selling him leaves the seat's spot reserved")
	check(not main._astar.is_point_solid(spot), "and free to walk")
	main.queue_free()


func test_a_guest_walking_to_the_seat_is_not_sent_away() -> void:
	var main := _new_game()
	var slot := _slot(main)
	var spot: Vector2i = slot.seats[0].access
	var v := main._spawn_visitor("tourist")
	v.position = main.cell_center(main._door_inside())
	v._walk_to(spot, Callable())
	main.place_object("security", spot, 0, false)
	check_eq(v._dest_cell, spot, "still going to his seat")
	main.queue_free()


func test_a_machine_can_be_placed_with_its_seat_spot_on_a_guard() -> void:
	var main := _new_game()
	var free := Vector2i(-1, -1)
	for c: Vector2i in main._floor.keys():
		if main.can_place("slot_classic", c, 0):
			free = c
			break
	var spot: Vector2i = Placeable.footprint(Catalog.ITEMS.slot_classic, free, 0).access[0]
	main.place_object("security", spot, 0, false)
	check_eq(main.placement_problem("slot_classic", free, 0), "", "the guest will just pass him")
	main.queue_free()


func test_still_not_on_top_of_a_machine() -> void:
	var main := _new_game()
	var slot := _slot(main)
	check_eq(main.placement_problem("security", slot.cells[0], 0), FloorPlan.TAKEN, "not on the machine")
	main.queue_free()


func test_after_rebuilding_the_halls_he_still_blocks_nobody() -> void:
	var main := _new_game()
	var slot := _slot(main)
	var spot: Vector2i = slot.seats[0].access
	main.place_object("security", spot, 0, false)
	main._build_grid()
	check(not main._astar.is_point_solid(spot), "people still walk through his cell")
	main.queue_free()


func test_placing_a_guard_shows_the_others_sight() -> void:
	var main := _new_game()
	for o in main.objects.duplicate():
		if o.id == "security":
			main.sell_object(o) if o.removable else null
	var starter := main.objects.filter(func(o: Placeable) -> bool: return o.id == "security")
	var other := main.place_object("security", Vector2i(2, 2), 0, false)
	var at := main.cell_center(Vector2i(6, 2))
	var shown := []
	main._add_sights(at, null, shown)
	var colors := {}
	var cells := {}
	for e: Array in shown:
		colors[e[0]] = e[1]
		check(not cells.has(e[0]), "each cell once: %s" % e[0])
		cells[e[0]] = true
	var near_me := Vector2i(10, 2)  # 4 m from him, 8 m from the other
	var near_other := Vector2i(0, 2)  # 2 m from the other, 6 m from him... see below
	check_eq(colors.get(near_me), Main.COLOR_SIGHT, "his own")
	check_eq(colors.get(Vector2i(4, 2)), Main.COLOR_SIGHT_BOTH, "both of them")
	if main._floor.has(near_other) and starter.is_empty():
		check(colors.has(near_other), "the other's")
	# Selecting a guard doesn't count him as another.
	var own := []
	main._add_sights(other.position, other, own)
	for e: Array in own:
		if starter.is_empty():
			check_eq(e[1], Main.COLOR_SIGHT, "alone")
	main.queue_free()


func test_a_guard_out_of_view_is_not_shown() -> void:
	var main := _new_game()
	main._view_rect = Rect2(-1000, -1000, 1, 1)
	var shown := []
	main._add_sights(main.cell_center(Vector2i(6, 2)), null, shown)
	for e: Array in shown:
		check(e[1] != Main.COLOR_SIGHT_OTHER and e[1] != Main.COLOR_SIGHT_BOTH, "no others")
	main.queue_free()


## Two halls side by side: a guard at the wall and a game just behind it.
func _two_halls(main: Main) -> int:
	main.money = 5_000_000
	main.license_level = 6
	main.apply_upgrade("new_hall")
	return main.halls[1].position.x


func test_a_wall_stops_a_guard() -> void:
	var main := _new_game()
	var wall := _two_halls(main)
	var z := 1
	var guard := main.place_object("security", Vector2i(wall - 1, z), 0, false)
	var behind := main.place_object("slot_classic", Vector2i(wall + 1, z), 0, false)
	var beside := main.place_object("slot_classic", Vector2i(wall - 3, z), 0, false)
	check(Security.sees(guard.position, behind.position), "close enough")
	check(not main._guard_sees(guard, behind), "but behind the wall")
	check(main._guard_sees(guard, beside), "in his hall he sees")
	main.queue_free()


func test_his_sight_on_the_floor_stops_at_the_wall() -> void:
	var main := _new_game()
	var wall := _two_halls(main)
	var cells := main._sight_cells(main.cell_center(Vector2i(wall - 1, 1)))
	check(cells.has(Vector2i(wall - 1, 1)), "his own cell")
	check(cells.has(Vector2i(wall - 4, 1)), "along his hall")
	for c: Vector2i in cells:
		check(c.x < wall, "nothing behind the wall: %s" % c)
	main.queue_free()


func test_no_sight_off_the_floor() -> void:
	var main := _new_game()
	check(main._sight_cells(Vector3(-500, 0, -500)).is_empty(), "nowhere to watch")
	main.queue_free()
