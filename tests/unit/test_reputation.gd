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


func test_service_alone_stops_at_the_ceiling() -> void:
	var main := _new_game()
	main.reputation = 89.5
	for i in 2000:
		main._count_mood(100.0, true)
	check_near(main.reputation, Marketing.REP_CAP, 0.001, "happy guests alone stop at the ceiling")
	main.change_reputation(5.0)
	check_near(main.reputation, Marketing.REP_CAP, 0.001, "and so does good news")
	main.change_reputation(-5.0)
	check_near(main.reputation, Marketing.REP_CAP - 5.0, 0.001, "bad news still counts")
	main.queue_free()


func test_expensive_campaigns_lift_the_ceiling() -> void:
	check_near(Marketing.rep_cap(""), Marketing.REP_CAP, 0.001, "no ads")
	for id: String in ["flyers", "radio", "loyalty"]:
		check_near(Marketing.rep_cap(id), Marketing.REP_CAP, 0.001, "%s lifts nothing" % id)
	check_near(Marketing.rep_cap("tv"), 95.0, 0.001, "TV")
	check_near(Marketing.rep_cap("global"), 100.0, 0.001, "only the global campaign reaches the top")
	var main := _new_game()
	main.marketing = "global"
	main.reputation = 89.5
	for i in 3000:
		main._count_mood(100.0, true)
	check(main.reputation > 99.0, "with it guests' mood takes it to the top, got %.1f" % main.reputation)
	main.queue_free()


func test_it_fades_once_the_campaign_ends() -> void:
	var main := _new_game()
	main.reputation = 99.0
	main.marketing = ""
	main._count_mood(100.0, true)
	check(main.reputation < 99.0, "falls even with a delighted guest")
	main.change_reputation(0.5)
	check(main.reputation < 99.0, "good news doesn't lift it back above the ceiling")
	for i in 5000:
		main._count_mood(100.0, true)
	check_near(main.reputation, Marketing.REP_CAP, 0.01, "until it reaches the ceiling")
	main.queue_free()


func test_ceiling_is_told_once_and_saved() -> void:
	var main := _new_game()
	main.reputation = 89.9
	main.change_reputation(1.0)
	check(main._rep_cap_told, "told when it gets there")
	check(main._save_data().rep_cap_told, "and remembers it in the save")
	main.queue_free()


func test_low_cash_warning() -> void:
	check(Main.low_on_cash(1000, Main.LOW_CASH_FROM), "less than a day's upkeep")
	check(not Main.low_on_cash(Main.LOW_CASH_FROM, Main.LOW_CASH_FROM), "enough for the day")
	check(not Main.low_on_cash(10, Main.LOW_CASH_FROM - 1), "a small casino isn't nagged")
	var main := _new_game()
	var sum := main.rent()
	for o in main.objects:
		sum += main.object_upkeep(o)
	check_eq(main.day_upkeep(), sum, "the day's bill")
	main.queue_free()


func test_a_famous_name_brings_high_rollers_and_celebrities() -> void:
	check_eq(Rating.fame_rollers(94.9), 0.0, "not yet at 94.9")
	check_eq(Rating.fame_rollers(95.0), Rating.FAME_ROLLERS, "from 95")
	check_near(Rating.celebrity_chance(5, 94.9), Rating.CELEBRITY_CHANCE[4], 0.001, "the stars' chance below 95")
	check_near(Rating.celebrity_chance(5, 95.0), Rating.CELEBRITY_CHANCE[4] + Rating.FAME_CELEBRITY, 0.001, "more from 95")
	check_eq(Rating.celebrity_chance(3, 100.0), 0.0, "celebrities still start at 4 stars")


func test_fame_is_told_once_and_only_with_a_campaign() -> void:
	var main := _new_game()
	main.reputation = 99.0
	main.change_reputation(0.5)
	check(not main._fame_told, "a name fading without a campaign isn't news")
	main.marketing = "tv"
	main.reputation = 94.9
	main.change_reputation(0.5)
	check(main._fame_told, "told on reaching it")
	check(main._save_data().fame_told, "and remembered")
	main.queue_free()


func test_expensive_campaigns_lift_it_above_the_guests_mood() -> void:
	var main := _new_game()
	main.marketing = "global"
	main.reputation = 90.0
	for i in 5000:
		main._count_mood(90.0, true)
	check_near(main.reputation, 90.0 + Marketing.rep_lift("global"), 100.0 - 90.0, "towards mood plus the lift")
	check(main.reputation > 99.0, "at the top with guests at 90, got %.1f" % main.reputation)
	main.marketing = "radio"
	main.reputation = 80.0
	for i in 5000:
		main._count_mood(85.0, true)
	check_near(main.reputation, 85.0, 0.1, "a cheap one lifts nothing")
	main.queue_free()


func test_ads_are_paid_a_day_at_a_time() -> void:
	check_eq(Marketing.day_price("tv"), ceili(Marketing.price("tv") / 7.0), "a seventh of the week")
	check_eq(Marketing.day_price(""), 0, "no ads, nothing")
	var main := _new_game()
	main.marketing = "tv"
	main.money = 100000
	main._pay_ads()
	check_eq(main.money, 100000 - Marketing.day_price("tv"), "a day's worth at midnight")
	check_eq(main.today.ads, Marketing.day_price("tv"), "counted as advertising")
	main.money = Marketing.day_price("tv") - 1
	main._pay_ads()
	check_eq(main.marketing, "", "stopped when there is no money for it")
	check_eq(main.money, Marketing.day_price("tv") - 1, "and nothing taken")
	main.queue_free()
