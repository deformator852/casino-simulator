extends TestCase
## A group is carried as the same objects, only tinted: everything about them survives.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 500_000
	main.license_level = 6
	return main


func _place(main: Main, id: String) -> Placeable:
	for c: Vector2i in main._floor.keys():
		if main.can_place(id, c, 0):
			return main.place_object(id, c, 0)
	return null


func _materials(o: Placeable) -> Array:
	var out := []
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.material_override)
	return out


func _group_of(main: Main) -> Array[Placeable]:
	var slot := _place(main, "slot_classic")
	var table := _place(main, "roulette")
	slot.rtp = 0.7
	slot.profit = 1234
	slot.rounds = 56
	table.set_dealer(2)
	table.set_level(1)
	var list: Array[Placeable] = [slot, table]
	main._set_group(list.duplicate())
	return list


func _check_intact(main: Main, list: Array[Placeable], before: Array) -> void:
	check_eq(main._group_moving.size(), 0, "nothing carried any more")
	check_eq(main._group.size(), 2, "still selected")
	var slot := list[0]
	var table := list[1]
	check(slot in main.objects and table in main.objects, "the same objects are back")
	check(not slot.removed and not table.removed, "not marked as removed")
	check_near(slot.rtp, 0.7, 0.001, "payout rate kept")
	check_eq(slot.profit, 1234, "profit kept")
	check_eq(slot.rounds, 56, "rounds kept")
	check_eq(table.dealer, 2, "dealer kept")
	check_eq(table.level, 1, "level kept")
	check_eq(_materials(slot), before[0], "own materials back on the slot")
	check_eq(_materials(table), before[1], "own materials back on the table")
	for o in list:
		for c: Vector2i in o.cells:
			check(main._astar.is_point_solid(c), "its cells are taken")


func test_put_back() -> void:
	var main := _new_game()
	var list := _group_of(main)
	var before := [_materials(list[0]), _materials(list[1])]
	var cells := list[0].cells.duplicate()
	main.start_group_move()
	check(list[0] not in main.objects, "off the floor while carried")
	check(list[0].removed, "guests see it gone")
	for c: Vector2i in cells:
		check(not main._astar.is_point_solid(c), "its cells are free while carried")
	main._cancel_modes()
	check_eq(list[0].cells, cells, "back where it was")
	_check_intact(main, list, before)
	main.queue_free()


func test_carry_and_drop() -> void:
	var main := _new_game()
	var list := _group_of(main)
	var before := [_materials(list[0]), _materials(list[1])]
	var old_anchor := list[0].anchor
	main.start_group_move()
	var moved := false
	for c: Vector2i in main._floor.keys():
		main._update_group_ghosts(Vector2(c) + Vector2(0.5, 0.5), [])
		if main._group_valid and main._group_layout[0][0] != old_anchor:
			moved = main._drop_group()
			break
	check(moved, "found a place and dropped it")
	check(list[0].anchor != old_anchor, "it moved")
	_check_intact(main, list, before)
	main.queue_free()


func test_guests_get_up_and_seats_are_free_after() -> void:
	var main := _new_game()
	var list := _group_of(main)
	var v := main._spawn_visitor("tourist")
	v.wallet = 100000
	list[0].seats[0].occupant = v
	v._target = list[0]
	v._seat = 0
	v.state = Visitor.State.PLAY
	main.start_group_move()
	check(v.state != Visitor.State.PLAY, "he got up")
	check(v._target == null, "and is not at it")
	main._cancel_modes()
	check(list[0].seats[0].occupant == null, "the seat is free again")
	main.queue_free()


func test_guard_post_works_after_a_carry() -> void:
	var main := _new_game()
	var post := _place(main, "security")
	var guest := main._spawn_visitor("tourist")
	post.set_npc_visible(false)  # his guard is out
	var guard := Visitor.new()
	main.add_child(guard)
	guard.setup(main, post.position, "guard")
	main._guards.append(guard)
	guard.escort(guest, post)
	var other := _place(main, "plant")
	var list: Array[Placeable] = [post, other]
	main._set_group(list)
	main.start_group_move()
	main._cancel_modes()
	check(not post.has_meta("guard_out"), "the post can send a guard again")
	check(guard._post == null, "the one who was out goes off duty")
	main.queue_free()
