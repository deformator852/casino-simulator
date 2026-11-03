extends TestCase
## Placing something where people stand: they end up on a free cell that leads to the
## door. Run paused, where the move is instant.

const SCENE := "res://scenes/main.tscn"


func _setup() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 500_000
	Engine.time_scale = 0.0
	return main


func _guest_at(main: Main, c: Vector2i) -> Visitor:
	var v := main._spawn_visitor("tourist")
	v.position = main.cell_center(c)
	v.state = Visitor.State.IDLE
	v._timer = INF
	return v


func _free_spot(main: Main, id: String) -> Vector2i:
	for c: Vector2i in main._floor.keys():
		if main.can_place(id, c, 0):
			return c
	return Vector2i(-1, -1)


func _finish(main: Main) -> void:
	Engine.time_scale = 1.0
	main.queue_free()


func test_placing_on_a_guest_moves_him_off() -> void:
	var main := _setup()
	var a := _free_spot(main, "plant")
	var v := _guest_at(main, a)
	check(main.can_place("plant", a, 0), "a guest doesn't stop the placing")
	var o := main.place_object("plant", a, 0)
	var at := main.world_to_cell(v.position)
	check(at not in o.cells, "he is off the plant")
	check(not main._astar.is_point_solid(at), "on a free cell")
	check(not main._astar.get_id_path(at, main._door_inside()).is_empty(), "with a way out")
	_finish(main)


func test_getting_up_onto_the_new_item() -> void:
	var main := _setup()
	var a := _free_spot(main, "plant")
	var v := _guest_at(main, a + Vector2i(0, 1))
	v.state = Visitor.State.SIT_OUT
	v._sit_out_to = main.cell_center(a)
	var o := main.place_object("plant", a, 0)
	check(main.world_to_cell(v.position) not in o.cells, "he doesn't finish getting up inside it")
	check(v.state != Visitor.State.SIT_OUT, "and carries on")
	_finish(main)


func test_walk_to_a_cell_built_over() -> void:
	var main := _setup()
	var a := _free_spot(main, "plant")
	var v := _guest_at(main, a + Vector2i(0, 2))
	v._walk_to(a, Callable())
	var o := main.place_object("plant", a, 0)
	check(v._dest_cell not in o.cells, "he heads somewhere free instead")
	_finish(main)


func test_walk_to_a_cut_off_cell_goes_around() -> void:
	var main := _setup()
	var a := _free_spot(main, "plant")
	var v := _guest_at(main, a)
	var o := main.place_object("plant", a, 0)
	v.state = Visitor.State.IDLE
	v._walk_to(a, Callable())
	check(v._dest_cell not in o.cells, "not into the plant")
	check(not main._astar.is_point_solid(v._dest_cell), "to a free cell")
	_finish(main)


func test_walking_when_the_destination_gets_built_over_mid_walk() -> void:
	var main := _setup()
	var a := _free_spot(main, "plant")
	var v := _guest_at(main, a + Vector2i(0, 2))
	v._walk_to(a, Callable())
	main._astar.set_point_solid(a, true)  # as if something closed it after he set off
	v.repath()
	check(v._dest_cell != a, "he picks a free cell")
	check(not main._astar.is_point_solid(v._dest_cell), "that is really free")
	main._astar.set_point_solid(a, false)
	_finish(main)
