extends TestCase
## Buying an item: the ghost follows the mouse and a click puts it there, whatever was
## selected before. Real mouse events through a viewport of its own.

const SCENE := "res://scenes/main.tscn"
const ITEM := "plant"


func _new_game() -> Array:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(main)
	main.money = 500_000
	main._hud.visible = false  # no panel in the way of the clicks
	return [main, vp]


func _move(vp: Viewport, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	vp.push_input(e)


func _click(vp: Viewport, at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		vp.push_input(e)


## A free cell with free floor around it, well inside the view.
func _free_cell(main: Main, away_from := Vector2i(-99, -99)) -> Vector2i:
	for c: Vector2i in main._floor.keys():
		if absi(c.x - away_from.x) + absi(c.y - away_from.y) <= 2 or not main.can_place(ITEM, c, 0):
			continue
		var inner := true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			inner = inner and main._floor.has(c + d) and main.can_place(ITEM, c + d, 0)
		if inner and Rect2(100, 100, 1400, 700).has_point(_on_screen(main, c)):
			return c
	return Vector2i(-1, -1)


## Where the middle of cell `c`, on the floor, is on the screen.
func _on_screen(main: Main, c: Vector2i) -> Vector2:
	return main._cam.camera.unproject_position(Vector3(c.x + 0.5, 0, c.y + 0.5))


## Buys ITEM with the mouse at two spots: the ghost must follow, the click must place.
func _check_buying(main: Main, vp: Viewport) -> void:
	main._cam.camera.force_update_transform()
	main._on_build_requested(ITEM)
	var a := _free_cell(main)
	var b := _free_cell(main, a)
	var pa := _on_screen(main, a)
	var pb := _on_screen(main, b)
	_move(vp, pa)
	main._update_cursor()
	check(main._ghost != null and main._ghost.visible, "the ghost is shown")
	check_eq(main._ghost.anchor, a, "the ghost is under the mouse")
	_move(vp, pb)
	main._update_cursor()
	check_eq(main._ghost.anchor, b, "the ghost follows the mouse")
	var before: int = main.objects.size()
	_click(vp, pb)
	check_eq(main.objects.size(), before + 1, "a click places it")
	check_eq(main.objects[-1].anchor, b, "where the mouse is")


func test_buying_with_nothing_selected() -> void:
	var g := _new_game()
	_check_buying(g[0], g[1])
	(g[1] as Node).queue_free()


func test_buying_with_a_group_selected() -> void:
	var g := _new_game()
	var main: Main = g[0]
	var list: Array[Placeable] = []
	for o in main.objects:
		if o.removable:
			list.append(o)
	check(list.size() >= 2, "there is something to select")
	main._set_group(list)
	_check_buying(main, g[1])
	check(main._group.is_empty(), "buying drops the selection")
	(g[1] as Node).queue_free()


func test_buying_with_one_game_selected() -> void:
	var g := _new_game()
	var main: Main = g[0]
	for o in main.objects:
		if o.removable:
			main._select(o)
			break
	_check_buying(main, g[1])
	(g[1] as Node).queue_free()


## The quick check must agree with real pathfinding, or a seat could be cut off.
func test_reachable_cells_match_pathfinding() -> void:
	var g := _new_game()
	var main: Main = g[0]
	main.license_level = 6
	# A wall of plants across the hall, with a pocket behind it.
	for id in ["slot_classic", "roulette", "card_table", "plant", "plant", "plant", "bar"]:
		var c := _free_cell(main)
		if c.x >= 0 and main.can_place(id, c, 0):
			main.place_object(id, c, 0, false)
	for c: Vector2i in main._floor.keys():
		if c.y == 4 and c.x != 3:
			main._astar.set_point_solid(c, true)
	var reachable := main._reachable_cells()
	var door := main._door_inside()
	for c: Vector2i in main._floor.keys():
		var by_path: bool = not main._astar.is_point_solid(c) and not main._astar.get_id_path(door, c).is_empty()
		check_eq(reachable.has(c), by_path, "cell %s" % c)
	(g[1] as Node).queue_free()


## A group that would cut a seat off from the door can't be put down.
func test_group_that_blocks_a_seat_is_refused() -> void:
	var g := _new_game()
	var main: Main = g[0]
	var slot := main.place_object("slot_classic", _free_cell(main), 0, false)
	var access: Vector2i = slot.seats[0].access
	var list: Array[Placeable] = []
	for o in main.objects:
		if o != slot and o.removable:
			list.append(o)
	if list.size() >= 2:
		main._set_group(list.slice(0, 2))
		main.start_group_move(main._group[0].position)
		# Close the seat in with solid cells all around, then check any layout.
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if main._astar.is_in_boundsv(access + d) and not main._astar.is_point_solid(access + d):
				main._astar.set_point_solid(access + d, true)
		var at := Vector2(main._group_moving[0].m.anchor)
		main._group_layout = []
		main._update_group_ghosts(at + Vector2(0.5, 0.5), [])
		check(not main._group_valid, "refused")
	(g[1] as Node).queue_free()
