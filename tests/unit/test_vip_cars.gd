extends TestCase
## VIP guests come by car; the curb takes one car (or the tour bus) at a time.

const SCENE := "res://scenes/main.tscn"


func test_car_models_and_paints() -> void:
	for id: String in City.VIP_CARS:
		check(ResourceLoader.exists(City.VIP_DIR + id + ".glb"), "%s model" % id)
		check(not (City.VIP_CARS[id].paints as Array).is_empty(), "%s paints" % id)


func test_one_car_at_the_curb_at_a_time() -> void:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	var got := []
	check(main._city.vip_car(6.0, func(at: Vector3) -> void: got.append(at)), "the first car pulls up")
	check(not main._city.vip_car(6.0, func(_at: Vector3) -> void: pass), "a second one doesn't")
	var before := main.visitors.size()
	main._arrive("high_roller")
	check_eq(main.visitors.size(), before + 1, "a VIP walks in when the curb is taken")
	check_eq(main.visitors[-1].kind, "high_roller", "as a high roller")
	main.free()
