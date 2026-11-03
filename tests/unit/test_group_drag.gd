extends TestCase
## Dragging a box-selected group with the mouse: real mouse events through the viewport.

const SCENE := "res://scenes/main.tscn"


func _place(main: Main, id: String) -> Placeable:
	for c: Vector2i in main._floor.keys():
		for r in 4:
			if main.can_place(id, c, r):
				return main.place_object(id, c, r, true)
	return null


func _press(vp: Viewport, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	vp.push_input(e)


func _move(vp: Viewport, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	vp.push_input(e)


func test_press_and_drag_carries_the_whole_group() -> void:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	# In a viewport of its own the mouse position comes from these events, not the real cursor.
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(main)
	main.money = 500_000
	main._hud.visible = false  # no panel in the way of the clicks
	var a := _place(main, "slot_classic")
	var b := _place(main, "slot_classic")
	var c := _place(main, "slot_classic")
	var group: Array[Placeable] = [a, b, c]
	main._set_group(group)
	main._cam.camera.force_update_transform()
	var at: Vector2 = main._cam.camera.unproject_position(a.bounds.get_center())

	_move(vp, at)
	check(main._object_under_mouse() in group, "the cursor is over a selected game")
	_press(vp, at, true)
	check_eq(main._group.size(), 3, "a press keeps the group")
	_move(vp, at + Vector2(30, 0))
	check_eq(main._group_moving.size(), 3, "the drag carries all of them")
	main._cancel_modes()
	check_eq(main._group.size(), 3, "put back, still selected")
	vp.queue_free()
