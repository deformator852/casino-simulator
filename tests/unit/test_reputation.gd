extends TestCase
## Ways to hold reputation: it falls slower than it rises; decor and the loyalty
## program bring guests in a better mood; an old save's removed item is paid back.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_falls_slower_than_it_rises() -> void:
	var main := _new_game()
	main.reputation = 50.0
	main._count_mood(90.0, true)
	var rise := main.reputation - 50.0
	main.reputation = 50.0
	main._count_mood(10.0, true)
	check_near(50.0 - main.reputation, rise * 0.5, 0.001, "half as fast")
	main.queue_free()


func test_comfort() -> void:
	check_near(GuestFlow.comfort(0, 10), 0.0, 0.001, "no decor")
	check_near(GuestFlow.comfort(5, 10), 5.0, 0.001, "by appeal per seat")
	check_near(GuestFlow.comfort(100, 10), GuestFlow.COMFORT_MAX, 0.001, "capped")
	check_near(GuestFlow.comfort(5, 0), GuestFlow.COMFORT_MAX, 0.001, "no seats yet")


func test_guests_come_happier() -> void:
	var main := _new_game()
	var before := main._guest_mood_bonus()
	main.marketing = "loyalty"
	check_near(main._guest_mood_bonus() - before, Marketing.mood("loyalty"), 0.001, "the loyalty program")
	main.queue_free()


func test_removed_item_is_refunded() -> void:
	check(not Catalog.ITEMS.has("gold_safe"), "not sold any more")
	check_eq(Catalog.REMOVED_ITEMS.get("gold_safe", 0), 1500, "paid back on load")


func test_a_top_name_moves_slowly_and_evenly() -> void:
	var main := _new_game()
	main.reputation = 50.0
	main._count_mood(90.0, true)
	var low_gain := main.reputation - 50.0
	main.reputation = 70.0
	main._count_mood(90.0, true)
	var up := main.reputation - 70.0
	check(up < low_gain / 2.0, "slower near the top")
	main.reputation = 70.0
	main._count_mood(50.0, true)
	check_eq(snappedf(70.0 - main.reputation, 0.001), snappedf(up, 0.001), "and the same both ways")
	main.queue_free()


func test_it_settles_at_the_average_mood_near_the_top() -> void:
	var main := _new_game()
	main.reputation = 75.0
	for i in 3000:
		main._count_mood(100.0 if i % 2 == 0 else 30.0, true)
	check(absf(main.reputation - 65.0) < 2.0, "half at 100, half at 30: about 65, got %.1f" % main.reputation)
	main.queue_free()
