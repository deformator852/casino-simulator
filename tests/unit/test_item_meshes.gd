extends TestCase
## Items with their still parts merged: fewer meshes, the same size and look, and what
## moves still there and still moving.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _built(main: Main, id: String, ghost: bool) -> Placeable:
	var o := Placeable.new()
	o.main = main
	main.add_child(o)
	o.build(id, ghost)
	return o


func _box(o: Placeable) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _triangles(o: Placeable) -> int:
	var n := 0
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			n += mi.mesh.get_faces().size() / 3
	return n


func test_every_item_keeps_its_size_and_shape() -> void:
	var main := _new_game()
	for id: String in Catalog.ITEMS:
		var whole := _built(main, id, true)
		var merged := _built(main, id, false)
		var a := _box(whole)
		var b := _box(merged)
		check(a.size.distance_to(b.size) < 0.02 and a.position.distance_to(b.position) < 0.02, "%s: same box: %s, %s" % [id, a, b])
		check_eq(_triangles(merged), _triangles(whole), "%s: all triangles there" % id)
		var parts_before := whole.find_children("*", "MeshInstance3D", true, false).size()
		var parts_after := merged.find_children("*", "MeshInstance3D", true, false).size()
		check(parts_after <= parts_before, "%s: not more meshes (%d, %d)" % [id, parts_before, parts_after])
		whole.free()
		merged.free()
	main.queue_free()


func test_big_items_get_far_fewer_meshes() -> void:
	var main := _new_game()
	var o := _built(main, "roulette", false)
	check(o.find_children("*", "MeshInstance3D", true, false).size() < 20, "a roulette is few meshes now")
	o.free()
	main.queue_free()


func test_what_moves_still_moves() -> void:
	var main := _new_game()
	var roulette := _built(main, "roulette", false)
	check(roulette._wheel != null and is_instance_valid(roulette._wheel), "the wheel stays")
	check(roulette._ball != null and is_instance_valid(roulette._ball), "the ball stays")
	check(not roulette._wheel.find_children("*", "MeshInstance3D", true, false).is_empty(), "with its model")
	var slot := _built(main, "slot_classic", false)
	check(not slot._reels.is_empty(), "the slot has its reels")
	var reel := slot._reels[0]
	var used := false
	for mi: MeshInstance3D in slot.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh and mi.get_surface_override_material(0) == reel:
			used = true
	check(used, "and they are shown")
	var other := _built(main, "slot_classic", false)
	check(other._reels[0] != reel, "each slot spins its own")
	var aquarium := _built(main, "slot_aqua", false)
	check(aquarium._fish != null and is_instance_valid(aquarium._fish), "the fish stays")
	roulette.free()
	slot.free()
	other.free()
	aquarium.free()
	main.queue_free()


func test_the_guard_at_his_post_stays_animated() -> void:
	var main := _new_game()
	var post := _built(main, "security", false)
	check(not post._npcs.is_empty(), "the guard is there")
	check(CharUtil.get_player(post._npcs[0]) != null, "with his animations")
	post.free()
	main.queue_free()


func test_objects_and_lights_out_of_view_are_not_drawn() -> void:
	var main := _new_game()
	main._view_rect = Rect2(0, 0, 10, 10)
	var near: Placeable = null
	for o in main.objects:
		near = o
		break
	near.position = Vector3(5, 0, 5)
	main._cull_out_of_view()
	check(near.visible, "in view")
	near.position = Vector3(500, 0, 500)
	main._cull_out_of_view()
	check(not near.visible, "out of view")
	main.queue_free()
